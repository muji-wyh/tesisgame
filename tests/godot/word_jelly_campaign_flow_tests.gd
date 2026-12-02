extends SceneTree

const Fixture = preload("res://tests/godot/player_flow_fixture.gd")
const Store = preload("res://scripts/word_jelly_campaign_store.gd")
const Banner = preload("res://scripts/word_jelly_stage_banner.gd")
var checks: int = 0
var failures: int = 0
var stage_presentations: Array[Dictionary] = []


class TreasureHost extends RefCounted:
	var text: String
	var writable: bool = true

	func jellyRewardState() -> String:
		return text

	func saveJellyRewardState(value: String) -> bool:
		if not writable:
			return false
		text = value
		return true


func _initialize() -> void:
	_run.call_deferred()


func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + message)


func settle() -> void:
	for frame in range(5):
		await process_frame


func advance_app(app, delta: float) -> void:
	app._word_jelly._process(delta)
	app._advance_ui(delta)
	if app._round_celebration_active():
		Fixture.finish_celebration(app)
	var room = app._jelly_rewards
	room.advance_hold(delta)
	for card: Dictionary in room._cards:
		if card.art.mode == "opening":
			card.art._advance_animation(delta)


func finish_entry(app) -> void:
	for frame in range(40):
		advance_app(app, 0.05)


func finish_live_stage(app) -> void:
	finish_entry(app)
	var game = app._word_jelly.game
	game.cells.clear()
	game.upcoming.clear()
	game._supply.clear()
	game._supply_pending.clear()
	for index in range(game.stage_run.words.size()):
		var word: Dictionary = game.stage_run.words[index]
		var tile: Dictionary = game._new_word_root(word)
		game._set_merged_word(tile, word, 1, true)
		tile.column = index
		tile.row = 7
		tile.age = 100.0
		tile.settling = false
		game.cells.append(tile)
	for tile: Dictionary in game.cells.duplicate(true):
		check(game.collect(int(tile.id)), "The real campaign collects each live stage goal")
		game.step(game.COLLECT_SECONDS)
	for frame in range(400):
		advance_app(app, 0.05)
		var room = app._jelly_rewards
		var feedback: Dictionary = room.snapshot().get("stage_feedback", {})
		if not feedback.is_empty():
			feedback["formula_readable"] = room._result_score.is_visible_in_tree() \
				and room._result_score.text.contains("×") and room._result_score.get_line_count() == 1 \
				and room._result_score.get_visible_line_count() == 1
			feedback["bonus_readable"] = room._stage_bonus_label.is_visible_in_tree() \
				and room._stage_bonus_label.get_line_count() == 2 \
				and room._stage_bonus_label.get_visible_line_count() == 2
			if room.is_visible_in_tree() and feedback.get("phase") == "bonus":
				check(feedback.formula_readable and feedback.bonus_readable,
					"Every clear keeps its multiplier and both coin-caption lines readable, including real chest results")
			stage_presentations.append(feedback)
		if app._campaign.map.visible:
			break
	Fixture.dismiss_jelly_upgrade_intro(app)


func test_frontier_pressure_refresh(app) -> void:
	var coordinator = app._campaign
	var original: Dictionary = coordinator.store.recipe("growth", 1)
	var definitions: Array = app._word_jelly.game.stage_run.words
	var legacy: Dictionary = coordinator.Catalog.make_plan(2, definitions, app.growth.learning_age(), 71)
	legacy.seconds = 180.0
	legacy.spawn_interval = 20.0
	legacy.fall_speed_scale = 1.0
	check(coordinator.store.reserve_plan("growth", legacy), "The application retains an actual old frontier recipe")
	coordinator.starting = true
	coordinator.challenge = false
	coordinator.selected_stage = 2
	var prepared: Dictionary = coordinator.prepare_plan(definitions, 999)
	check(prepared.get("ok", false) and prepared.seconds == 65.0
		and prepared.word_ids == legacy.word_ids and prepared.seed == legacy.seed and prepared.goals == legacy.goals
		and prepared.spawn_interval < legacy.spawn_interval and prepared.fall_speed_scale > legacy.fall_speed_scale,
		"Real campaign preparation tightens a cached frontier without changing its saved seed, words or goals")
	check(coordinator.store.recipe("growth", 2).seconds == prepared.seconds
		and coordinator.store.recipe("growth", 1) == original
		and coordinator.store.best_stars("growth", 1) == 3 and app.coin_wallet.balance == 165,
		"The returned harder plan is already durable and preserves the completed rating and exact wallet balance")
	coordinator.starting = false
	coordinator.selected_stage = 1
	coordinator.pending_plan.clear()


func test_map_chest_retry(app) -> void:
	var room = app._jelly_rewards
	room.set_result_context({})
	var id: String = app._round_id + ":map-recovery"
	var themes: Array[String] = ["spring"]
	var tiers: Array[int] = [1]
	check(room.rewards.create_batch(id, themes, tiers) and room.configure_saved(app.data.chests, true),
		"Map recovery starts with a genuinely saved unopened chest and reserved wallet quote")
	var reward_id: String = room.rewards._reward_id(id, 0)
	var amount: int = int(app.coin_wallet.chest_reward(reward_id).total)
	var result: Dictionary = app._campaign._result_draft.duplicate(true)
	result.chest_count = 1
	result.chest_tier = 1
	result.chest_coins = amount
	result.bonus = 0
	check(app._campaign.store.queue_result("growth", id, result), "Journal the exact unpaid map-recovery result")
	var before: int = app.coin_wallet.balance
	var host := TreasureHost.new()
	host.text = FileAccess.get_file_as_string(room.rewards._path)
	host.writable = false
	room.rewards._host = host
	app._campaign.open_map()
	check(not app._campaign.error.is_empty() and room._save_failed
		and not app._campaign.store.pending("growth").is_empty(),
		"A failed mark-opened write retains both the chest operation and campaign journal on the map")
	host.writable = true
	app._campaign.retry()
	check(app._campaign.error.is_empty() and not room._save_failed and not room.has_pending()
		and app._campaign.store.pending("growth").is_empty() and app.coin_wallet.balance == before + amount,
		"Map Retry repairs the retained chest operation and completes its journal without crediting twice")


func test_retained_treasure_does_not_block_empty_clear(app) -> void:
	app._campaign.request_stage(1)
	await settle()
	app._word_jelly.set_process(false)
	var room = app._jelly_rewards
	var id: String = app._round_id + ":older-treasure"
	var themes: Array[String] = ["spring"]
	var tiers: Array[int] = [1]
	check(room.rewards.create_batch(id, themes, tiers), "Retain a real earlier treasure batch alongside the live attempt")
	var reward_id: String = room.rewards._reward_id(id, 0)
	check(app._reserve_chest_reward(reward_id, 1).ok, "The retained chest keeps its own immutable wallet quote")
	var amount: int = int(app.coin_wallet.chest_reward(reward_id).total)
	var before: int = app.coin_wallet.balance
	finish_live_stage(app)
	check(app._campaign.map.visible and not room.has_pending()
		and app.coin_wallet.balance == before + amount + 76,
		"A no-new-chest replay clear settles retained treasure separately and returns to its map without weighting it again")


func test_home_confirmation_and_feedback(app) -> void:
	app._campaign.request_stage(1)
	await settle()
	var view = app._word_jelly
	view.set_process(false)
	finish_entry(app)
	var game = view.game
	game.cells.clear()
	game.upcoming.clear()
	game._supply.clear()
	game._supply_pending.clear()
	for index in range(4):
		var word: Dictionary = game.stage_run.words[index % game.stage_run.words.size()]
		var tile: Dictionary = game._new_word_root(word)
		game._set_merged_word(tile, word, 4 if index == 0 else 1, true)
		tile.fragments = 1
		tile.column = index
		tile.row = 7
		tile.age = 100.0
		tile.settling = false
		game.cells.append(tile)
	view._sync_tiles()
	var round_id: String = app._round_id
	var before: Dictionary = game.snapshot()
	app._mode_heading_button.pressed.emit()
	check(app._finish_confirmation_open() and not app._mode_menu_open() and game.paused,
		"The actual Home action asks for confirmation before abandoning the live stage")
	if not app._finish_confirmation_open():
		app._hide_mode_menu()
		game.finish_round()
		for frame in range(240):
			advance_app(app, 0.05)
			if app._campaign.map.visible:
				return
		return
	var dialog = app._finish_confirmation
	var original_size: Vector2 = dialog.size
	for dimensions in [Vector2(393, 852), Vector2(320, 480)]:
		dialog.size = dimensions
		await settle()
		check(dialog._caption.get_global_rect().end.y + 4.0 <= dialog.keep_playing_button.get_global_rect().position.y,
			"The complete Home-exit explanation fits above the phone's confirmation buttons at %s" % dimensions)
	dialog.size = original_size
	await settle()
	view._process(2.0)
	check(game.stage_run.remaining == before.campaign.seconds_remaining and game.cleared_pairs == 0,
		"Waiting for the exit decision neither consumes stage time nor collects rewards")
	app._finish_confirmation.keep_playing_button.pressed.emit()
	check(not app._finish_confirmation_open() and not game.paused and app._round_id == round_id,
		"Canceling Home exit resumes the exact same attempt")
	app._mode_heading_button.pressed.emit()
	app._finish_confirmation.finish_button.pressed.emit()
	check(game.stage_ending() and not game.paused and not app._mode_menu_open(),
		"Confirming Home starts the normal forced collection sweep rather than opening the library early")
	var saw_feedback: bool = false
	var unearned_confetti: bool = false
	for frame in range(400):
		advance_app(app, 0.05)
		unearned_confetti = unearned_confetti or app._reward_confetti.snapshot().keys.has(round_id + ":round-clear")
		var effects: Dictionary = view.snapshot().collection_effects
		var reveal: Dictionary = view.snapshot().word_reveal
		if effects.active_count > 0 or reveal.active_count > 0:
			saw_feedback = true
			check(not app._round_end_active() and not app._settlement_dialog_open(),
				"Round complete and settlement wait while any last pickup effect is still running")
		if app._mode_menu_open():
			break
	check(saw_feedback and game.cleared_pairs == 4 and game.phase == "finished"
		and game.stage_run.outcome == "exit" and app._mode_menu_open()
		and not app._campaign.map.visible and app._campaign.store.pending("growth").is_empty(),
		"A confirmed Home exit drains all four merged words and their effects, settles and only then opens Home: %s"
		% JSON.stringify({"phase": game.phase, "ending": game.stage_ending(), "home": app._mode_menu_open(),
			"cleared": game.cleared_pairs, "settling": app._campaign.settling,
			"room_opening": app._jelly_rewards._opening, "error": app._campaign.error}))
	check(not unearned_confetti, "A voluntary stage exit cannot launch an unearned clear celebration")
	app.choose_mode("word_jelly")
	await settle()
	check(app._campaign.map.visible and not app._mode_menu_open() and game.phase == "finished",
		"Entering Jelly World again opens the stage map instead of resuming the abandoned board")


func test_rating_segments() -> void:
	var banner := Banner.new()
	root.add_child(banner)
	banner.configure_layout(Rect2(0, 0, 360, 44), Rect2(0, 60, 360, 500), 1.0)
	var state: Dictionary = {"kind": "main", "number": 1, "total": 3, "mastered": 0,
		"seconds_total": 90.0, "seconds_remaining": 90.0, "time_elapsed": 0.0, "stars_now": 3}
	banner.set_stage(state, true)
	var slots: Array = banner.snapshot().get("rating_segments", [])
	check(slots.size() == 3, "The stage timer keeps three distinct rating stars beside its countdown")
	check(banner._label.get_line_count() == 1,
		"The timed-stage countdown stays on one row beside the rating stars")
	for slot: Dictionary in slots:
		var star: Rect2 = Rect2(slot.star[0], slot.star[1], slot.star[2], slot.star[3])
		var bar: Rect2 = Rect2(slot.bar[0], slot.bar[1], slot.bar[2], slot.bar[3])
		check(star.get_center().x >= bar.position.x and star.get_center().x <= bar.end.x,
			"Each rating star stays horizontally inside its allotted slot")
		check(not banner._label.get_rect().intersects(star),
			"The countdown digits and rating artwork occupy separate space")
	state.time_elapsed = 31.0
	state.seconds_remaining = 59.0
	state.stars_now = 2
	banner.set_stage(state)
	check(banner.snapshot().get("star_loss_active", false),
		"Crossing an original-budget rating boundary starts a bounded star-loss effect")
	banner.advance(0.2)
	var elapsed: Variant = banner.snapshot().get("star_loss_elapsed", [])
	banner.set_stage(state)
	check(banner.snapshot().get("star_loss_elapsed", []) == elapsed,
		"Refreshing the same timer state cannot replay its star-loss animation")
	banner.advance(0.6)
	check(not banner.snapshot().get("star_loss_active", false),
		"The lost star settles to its muted state after the short animation")
	banner.reduced_motion = true
	state.time_elapsed = 61.0
	state.seconds_remaining = 29.0
	state.stars_now = 1
	banner.set_stage(state)
	check(not banner.snapshot().get("star_loss_active", false),
		"Reduced motion updates the earned star slots without flying or flashing")
	for layout: Dictionary in [
		{"name": "1366 desktop", "viewport": Vector2(1366, 768), "width": 900.0, "height": 44.0, "scale": 1.0},
		{"name": "393 portrait", "viewport": Vector2(393, 852), "width": 240.0, "height": 44.0, "scale": 0.8125},
		{"name": "844 short-landscape rail", "viewport": Vector2(844, 390), "width": 184.0, "height": 46.0, "scale": 1.0},
		{"name": "4K scaled desktop", "viewport": Vector2(3840, 2160), "width": 900.0, "height": 44.0, "scale": 2.0}]:
		var ui_scale: float = float(layout.scale)
		var badge := Rect2(Vector2(16, 8) / ui_scale,
			Vector2(float(layout.width), float(layout.height)) / ui_scale)
		banner.size = layout.viewport / ui_scale
		banner.configure_layout(badge, Rect2(Vector2(16, 70) / ui_scale,
			Vector2(float(layout.width), 250.0) / ui_scale), ui_scale)
		for rating: Dictionary in [
			{"stars": 3, "remaining": 90.0}, {"stars": 2, "remaining": 59.0},
			{"stars": 1, "remaining": 18.0}, {"stars": 0, "remaining": 0.0}]:
			state.stars_now = int(rating.stars)
			state.seconds_remaining = float(rating.remaining)
			state.time_elapsed = 90.0 - float(rating.remaining)
			banner.set_stage(state)
			_check_timer_geometry(banner, badge, ui_scale, int(rating.stars),
				float(rating.remaining) / 90.0, "%s with %d stars" % [layout.name, int(rating.stars)])
		state.kind = "challenge"
		state.seconds_remaining = 120.0
		banner.set_stage(state)
		check(is_equal_approx(float(banner.snapshot().timer_ratio), 1.0) and banner._label.text == "2:00",
			"%s: committed bonus time remains readable while the single ribbon clamps to its full width" % layout.name)
		state.kind = "main"
	banner.free()


func _timer_rect(state: Dictionary, key: String, context: String) -> Rect2:
	var values: Array = state.get(key, [])
	check(values.size() == 4, context + ": the timer exposes its actual " + key + " geometry")
	if values.size() != 4:
		return Rect2()
	return Rect2(values[0], values[1], values[2], values[3])


func _check_timer_geometry(banner, badge: Rect2, ui_scale: float, stars: int, ratio: float, context: String) -> void:
	var state: Dictionary = banner.snapshot()
	var surface: Rect2 = _timer_rect(state, "surface_rect", context)
	var track: Rect2 = _timer_rect(state, "timer_track", context)
	var fill: Rect2 = _timer_rect(state, "timer_fill", context)
	var clock: Rect2 = _timer_rect(state, "clock_rect", context)
	check(surface.has_area() and badge.grow(0.1).encloses(surface)
		and surface.size.x * ui_scale <= 280.1
		and is_equal_approx(surface.get_center().x, badge.get_center().x),
		context + ": the compact timer surface stays centered inside its reserved responsive area")
	check(track.has_area() and surface.grow(0.1).encloses(track)
		and fill.position.is_equal_approx(track.position)
		and is_equal_approx(fill.size.y, track.size.y)
		and is_equal_approx(fill.size.x, track.size.x * ratio)
		and is_equal_approx(float(state.timer_ratio), ratio),
		context + ": one continuous ribbon shows the actual remaining-time proportion")
	var caption: Rect2 = banner._label.get_rect()
	var narrow_main: bool = state.get("kind") == "main" and surface.size.x * ui_scale < 208.0
	var clock_fits: bool = not clock.has_area() if narrow_main else clock.has_area() and surface.grow(0.1).encloses(clock)
	check(clock_fits
		and surface.grow(0.1).encloses(caption) and not clock.intersects(caption)
		and not track.intersects(caption),
		context + ": the timer preserves readable digits and ribbon, omitting the clock artwork only on the narrow rail")
	var font: Font = banner._label.get_theme_font("font")
	var font_size: int = banner._label.get_theme_font_size("font_size")
	check(banner._label.get_line_count() == 1
		and font.get_string_size(banner._label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= caption.size.x + 0.1
		and font.get_height(font_size) <= caption.size.y + 0.1,
		context + ": the countdown fits its real font metrics without wrapping or clipping")
	var slots: Array = state.get("rating_segments", [])
	check(slots.size() == 3, context + ": all three rating slots remain available")
	var previous := Rect2()
	for index in range(slots.size()):
		var slot: Dictionary = slots[index]
		var star := Rect2(slot.star[0], slot.star[1], slot.star[2], slot.star[3])
		check(star.has_area() and surface.grow(0.1).encloses(star)
			and not star.intersects(clock) and not star.intersects(caption)
			and not star.intersects(track) and (index == 0 or not star.intersects(previous))
			and bool(slot.active) == (index < stars),
			context + ": rating star %d keeps the real active state and clear artwork bounds" % (index + 1))
		previous = star


func test_settlement_caption_scaling(room) -> void:
	for ui_scale in [0.8125, 1.0, 1.6, 2.0]:
		room._layout_result_dialog(ui_scale, 448.0 / ui_scale, 268.0 / ui_scale)
		check(room._result_score.get_line_count() == 1 and room._result_score.get_visible_line_count() == 1
			and room._stage_bonus_label.get_line_count() == 2 and room._stage_bonus_label.get_visible_line_count() == 2,
			"The real multiplier and clear-coins text remain unclipped at UI scale %s" % ui_scale)
		check(Rect2(Vector2.ZERO, room._stage_rating.size).grow(0.1).encloses(room._stage_bonus_label.get_rect()),
			"The complete two-line coin count fits its star presentation at UI scale %s: %s" % [
				ui_scale, JSON.stringify({"group": room._stage_rating.size,
					"caption": room._stage_bonus_label.get_rect(), "font": room._stage_bonus_label.get_theme_font_size("font_size"),
					"minimum": room._stage_bonus_label.get_minimum_size()})])
	room._layout()


func test_stage_deadline_border(app) -> void:
	app._campaign.request_stage(1)
	await settle()
	var view = app._word_jelly
	view.set_process(false)
	finish_entry(app)
	var game = view.game
	var attempt = game.stage_run
	attempt.advance(attempt.remaining - 10.001)
	view._refresh_danger()
	check(not view._danger_frame.is_visible_in_tree() and not view.snapshot().danger.active,
		"The stage deadline does not flash the border before its final ten seconds")
	attempt.advance(0.002)
	view._refresh_danger()
	check(view._danger_frame.is_visible_in_tree() and view.snapshot().danger.active
		and view.snapshot().danger.get("source") == "stage" and game.full_elapsed < 0.0,
		"The real frame starts its final-ten-second warning even on a non-full board")
	var early: float = float(view._danger_frame.state.get("urgency", 0.0))
	attempt.advance(5.0)
	view._refresh_danger()
	check(float(view._danger_frame.state.get("urgency", 0.0)) > early,
		"The existing sourced rim light grows more urgent as the stage deadline approaches")
	var reduced: bool = view.reduced_motion
	view.reduced_motion = true
	view._refresh_danger()
	check(not view._danger_frame.state.get("moving", true)
		and is_equal_approx(float(view._danger_frame.state.get("pulse", 0.0)), 0.65),
		"Reduced motion keeps a still deadline rim instead of flashing or orbiting glints")
	view.reduced_motion = reduced
	game.full_elapsed = 8.0
	view._refresh_danger()
	check(view.snapshot().danger.get("source") == "stage",
		"In Jelly World, only the stage timer deadline drives the danger border (never full-board)")
	game.full_elapsed = -1.0
	view.pause(true)
	var before: float = attempt.remaining
	game.step(8.0)
	view._refresh_danger()
	check(attempt.remaining == before and not view._danger_frame.is_visible_in_tree(),
		"Pausing freezes the stage deadline and suppresses its flashing frame")
	view.pause(false)
	var balance: int = app.coin_wallet.balance
	check(not game.activate_powerup("extra_time"), "The removed time item cannot purchase a rescue")
	view._refresh_danger()
	check(attempt.remaining == before and view._danger_frame.is_visible_in_tree()
		and view.snapshot().danger.active and attempt.stars_now() == 1 and app.coin_wallet.balance == balance,
		"Rejecting a retired item preserves the real deadline warning, star tier and saved coins")


func _run() -> void:
	test_rating_segments()
	var intro := Banner.new()
	root.add_child(intro)
	intro.set_stage({"kind": "main", "number": 1, "total": 3, "mastered": 0,
		"seconds_total": 180.0, "seconds_remaining": 180.0, "time_elapsed": 0.0, "stars_now": 3}, true)
	intro.configure_layout(Rect2(0, 0, 264, 24), Rect2(0, 35, 264, 422), 0.8125)
	await settle()
	check(Rect2(Vector2.ZERO, intro._card.size).grow(0.1).encloses(intro._title.get_rect())
		and not intro._title.get_rect().intersects(intro._detail.get_rect()),
		"An initially zero-width phone intro reflows its title inside its card, above the goal caption")
	intro.free()
	check(ResourceLoader.exists("res://scripts/word_jelly_campaign.gd"),
		"The application has an independently testable campaign coordinator")
	if failures:
		print("Jelly campaign flow: %d checks, %d failures" % [checks, failures])
		quit(1)
		return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1366, 768)
	AudioServer.set_bus_mute(0, true)
	var directory: String = "user://campaign-flow-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	check(DirAccess.make_dir_recursive_absolute(directory) == OK, "Campaign flow uses isolated saves")
	var app = load("res://scenes/main.tscn").instantiate()
	Fixture.install(app, directory)
	if app.get("jelly_campaign_save_path") != null:
		app.jelly_campaign_save_path = directory + "/campaign.cfg"
	app._presentation.path = directory + "/presentation.cfg"
	root.add_child(app)
	await settle()
	app.audio.set_muted(true)
	app.set_process(false)
	check(app.get("_campaign") != null, "The real application owns the campaign map and settlement coordinator")
	if app.get("_campaign") == null:
		app.free()
		print("Jelly campaign flow: %d checks, %d failures" % [checks, failures])
		quit(1)
		return
	app._show_mode_menu()
	app.choose_mode("word_jelly")
	await settle()
	check(app._campaign.map.is_visible_in_tree() and not app._mode_menu_open()
		and app._campaign.map.snapshot().stage_nodes.size() == 99,
		"Choosing Jelly Words enters its real 99-stage map, not an unbound endless board")
	var first_state: Dictionary = app._campaign.map.snapshot()
	check(first_state.stage_nodes[0].unlocked and not first_state.stage_nodes[1].unlocked,
		"A new campaign exposes only its first frontier")
	check(first_state.guide.visible and first_state.guide.stage == 1
		and first_state.guide.age == app.growth.age and first_state.guide.course_id.is_empty(),
		"The real map binds its Pip guide to saved growth and the requested learning scope")
	var saved_request: Dictionary = app._campaign.request_context.duplicate(true)
	app._campaign.request_context = {"track": "professional", "course_id": "retail", "module_id": "module01"}
	check(app._campaign._map_state().pip_profile.course_id == "retail",
		"Map wardrobe follows the pending career request, not the previously active round")
	app._campaign.request_context = saved_request
	var saved_motion: bool = app.reduced_motion
	check(app._campaign.map.show_chapter(2), "Browse a future chapter before changing the real app setting")
	await settle()
	app.set_reduced_motion(not saved_motion)
	check(app._campaign.map.snapshot().presentation.reduced_motion == (not saved_motion)
		and app._campaign.map.snapshot().chapter.index == 2,
		"The global live motion setting reaches the open map without changing its browsed chapter")
	app.set_reduced_motion(saved_motion)
	check(app._campaign.map.snapshot().presentation.reduced_motion == saved_motion
		and app._campaign.map.snapshot().chapter.index == 2,
		"Restoring the global motion setting also preserves the existing map segment")
	check(app._campaign.map.show_chapter(1), "Return to the first frontier without changing progress")
	await settle()
	app._campaign.request_stage(2)
	check(app._campaign.map.visible and not app._campaign.starting,
		"A stale locked-stage callback cannot skip the persistent frontier")
	app.audio.set_muted(false)
	app._campaign.request_stage(1)
	await settle()
	check(app.audio.active and app.audio.music.playing,
		"A synchronous map start restores gameplay audio after the old round's halt")
	app.audio.set_muted(true)
	app.set_reduced_motion(false)
	var view = app._word_jelly
	view.set_process(false)
	check(not app._campaign.map.visible and view.game.stage_run != null
		and view.game.stage_run.number == 1 and view.game.stage_run.goals.size() == 3,
		"Starting the first unlocked stage binds its three fixed per-attempt word goals")
	finish_live_stage(app)
	await settle()
	check(app._campaign.map.visible and app._campaign.store.highest_cleared("growth") == 1
		and app._campaign.store.best_stars("growth", 1) == 3,
		"An automatic completed settlement returns to the map and persists the best three-star clear")
	check(app.coin_wallet.balance == 165 and app._coin_counter.target == 165
		and app._campaign.store.pending("growth").is_empty(),
		"Three-star Pure Clear pays one exact 165-coin first-stage bonus before unlocking")
	check(stage_presentations.any(func(state: Dictionary) -> bool: return state.get("phase") == "stars")
		and stage_presentations.any(func(state: Dictionary) -> bool: return state.get("phase") == "bonus"),
		"Settlement presents the earned stars sequentially and then animates their coin multiplier before wallet arrival")
	check(stage_presentations.any(func(state: Dictionary) -> bool:
		return state.get("phase") == "bonus" and state.get("formula_readable", false) \
			and state.get("bonus_readable", false)),
		"The real settlement displays its full star-multiplier formula and unclipped clear-coin caption")
	test_frontier_pressure_refresh(app)
	test_settlement_caption_scaling(app._jelly_rewards)
	var restored := Store.new(directory + "/campaign.cfg")
	check(restored.load_state() and restored.best_stars("growth", 1) == 3 and restored.available("growth", 2),
		"Reloading actual campaign storage preserves stars and the next unlocked stage")
	app._campaign.request_stage(1)
	await settle()
	view.set_process(false)
	view.game.stage_run.advance(view.game.stage_run.initial_seconds * 0.70)
	finish_live_stage(app)
	check(app._campaign.store.best_stars("growth", 1) == 3 and app.coin_wallet.balance == 203,
		"A one-star replay pays its own 50%-base reward (38) without downgrading the saved three stars")
	app._campaign.request_stage(1)
	await settle()
	view.set_process(false)
	var wallet_path: String = app.coin_wallet._path
	app.coin_wallet._path = directory + "/missing/coins.cfg"
	finish_live_stage(app)
	check(app._campaign.settling and not app._campaign.error.is_empty()
		and not app._campaign.store.pending("growth").is_empty() and app.coin_wallet.balance == 203,
		"A failed star-bonus save retains the immutable settlement journal without claiming payment")
	check(app._jelly_rewards._retry.is_visible_in_tree() and not app._jelly_rewards._retry.disabled
		and app._valid_focus(app._jelly_rewards._retry)
		and app._jelly_rewards.snapshot().error == app._campaign.error,
		"Campaign payment failure exposes its actual error and an actionable retry inside the blocking result dialog")
	var recovered := Store.new(directory + "/campaign.cfg")
	check(recovered.load_state() and not recovered.pending("growth").is_empty(),
		"The unpaid settlement is genuinely present on disk before recovery")
	app.coin_wallet._path = wallet_path
	check(app.coin_wallet.load_state(), "Recovery reloads the authoritative wallet without a partial bonus")
	app._jelly_rewards._retry.pressed.emit()
	check(app._campaign.error.is_empty(),
		"The visible result-dialog retry clears and retries coordinator storage, not only chest storage")
	app._campaign.store = recovered
	app._campaign.settling = false
	app._campaign.error = ""
	app._campaign._result_draft.clear()
	app._campaign.open_map()
	check(app._campaign.map.visible and app.coin_wallet.balance == 279
		and app._campaign.store.pending("growth").is_empty(),
		"Opening the map after a lost coordinator recovers and pays the original pending replay result once")
	app._campaign.open_map()
	check(app.coin_wallet.balance == 279,
		"Opening a recovered map again cannot repeat its star bonus")
	check(app.growth.record_attempt("challenge-current-targets", ["cat", "dog", "duck"], false).save_ok,
		"Leave the three visible learning targets outstanding independently of earlier clears")
	var review_ids: Array = app.data.words.filter(func(word: Dictionary) -> bool:
		return int(word.min_age) == 3 and str(word.id) not in ["cat", "dog", "duck"]).map(
		func(word: Dictionary) -> String: return str(word.id))
	for attempt in range(3):
		check(app.growth.record_attempt("challenge-review-%d" % attempt, review_ids, true).save_ok,
			"Seed real saved review words while leaving three current learning targets")
	app._campaign.request_challenge()
	await settle()
	view.set_process(false)
	check(view.game.stage_run.kind == "challenge" and view.game.stage_run.initial_seconds == 75.0
		and view._stage_banner.snapshot().label.contains("1:15"),
		"The Challenge entrance starts its real seventy-five-second Stage 1 rather than a numbered campaign stage")
	check(view._stage_banner._title.text == "Ready?" and view._stage_banner._detail.text == "Stage 1"
		and app._mode_heading.text == "Challenge · 1",
		"The challenge introduction names its real Stage without the removed Goals +10s help")
	check(view.snapshot().practice.words.size() == 4,
		"Challenge shows its first batch of four explicit timed collection goals")
	var active_ids: Array = view.game._words.map(func(word: Dictionary) -> String: return str(word.id))
	check(active_ids.size() == 4 and active_ids.has("cat") and active_ids.has("dog") and active_ids.has("duck"),
		"A challenge starts with all outstanding learning targets before filling remaining slots with mastered review words")
	view.game.finish_round()
	for frame in range(180):
		view._process(0.05)
		app._advance_ui(0.05)
		if app._jelly_rewards._challenge_return_ready:
			break
	check(not app._campaign.map.visible and app._jelly_rewards._challenge_return_ready,
		"Challenge results wait for an explicit return instead of leaving their summary automatically")
	app._jelly_rewards._back.pressed.emit()
	app._advance_ui(0.05)
	check(app._campaign.map.visible and app._campaign.store.highest_cleared("growth") == 1,
		"A confirmed Challenge return reaches its map without unlocking a numbered stage")
	app._campaign.request_stage(1)
	await settle()
	view.set_process(false)
	for attempt in range(3):
		app._record_growth("campaign-grow-%d" % attempt, ["cat", "dog", "duck"], true)
	check(app.growth.learning_age() == 4 and app._matches_current_learning_context("word_jelly"),
		"A live bound campaign keeps its frozen round when Pip advances to the next learning age")
	view.game.stage_run.advance(view.game.stage_run.initial_seconds * 0.4)
	app._refresh_jelly_stage_targets()
	var before_extension: float = float(view._stage_banner.snapshot().get("timer_ratio", -1.0))
	view.game.stage_run.add_time("rating-view-extension")
	app._refresh_jelly_stage_targets()
	check(is_equal_approx(float(view._stage_banner.snapshot().get("timer_ratio", -1.0)),
		minf(1.0, view.game.stage_run.remaining / view.game.stage_run.initial_seconds))
		and float(view._stage_banner.snapshot().get("timer_ratio", -1.0)) > before_extension
		and view._stage_banner.snapshot().stars_now == 2,
		"Extra time refills the remaining-time bar without restoring an expired original-budget star")
	app._pause_jelly()
	check(app._jelly_pause_open() and view.game.paused, "A bound campaign stage supports inline pause")
	app._campaign.context_key = "professional:retail:module03"
	view.finish_button.finish_committed.emit()
	check(not app._jelly_pause_open() and not view.game.paused and view.game.stage_ending(),
		"A deliberate paused pull resumes the forced end sweep instead of deadlocking it behind pause")
	for frame in range(200):
		view._process(0.05)
		if view.game.phase == "finished":
			break
	check(not app._campaign.store.pending("growth").is_empty()
		and app._campaign.store.pending("professional:retail:module03").is_empty(),
		"A departing round journals against its bound context, not a newly browsed campaign")
	app._campaign.context_key = "growth"
	for frame in range(180):
		view._process(0.05)
		app._advance_ui(0.05)
		if app._campaign.map.visible:
			break
	check(app._campaign.map.visible and app._campaign.store.best_stars("growth", 1) == 3
		and app.coin_wallet.balance == 279,
		"A paused pull settles the abandoned stage once without a clear bonus or lost best rating")
	test_map_chest_retry(app)
	await test_retained_treasure_does_not_block_empty_clear(app)
	await test_home_confirmation_and_feedback(app)
	await test_stage_deadline_border(app)
	app.audio.halt()
	app.free()
	await settle()
	for file: String in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(file))
	DirAccess.remove_absolute(directory)
	print("Jelly campaign flow: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
