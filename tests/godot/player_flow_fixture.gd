extends RefCounted

const State = preload("res://scripts/growth_state.gd")


static func install(app, directory: String, filename: String = "growth.cfg") -> void:
	app.coin_wallet = preload("res://scripts/coin_wallet.gd").new(directory + "/coins.cfg")
	app.jelly_reward_save_path = directory + "/jelly-rewards.cfg"
	app.jelly_campaign_save_path = directory + "/campaign.cfg"
	app.growth = State.new(directory + "/" + filename)


static func enter_mode(app, id: String) -> void:
	# Gameplay fixtures use the same guarded Home route as a player.
	app._show_mode_menu()
	if id == "word_jelly" and not (app._mode_id == id and app._home_can_continue()):
		# Core board suites deliberately exercise an unbound round. Campaign
		# suites drive the real map and its independently persisted quotas.
		app._has_entered_game = true
		app.new_round(-1, false, "", id)
	else:
		app.choose_mode(id)


static func unlock_auto_collect(app) -> void:
	# Batch-focused cases explicitly earn a durable Lv3; fresh-player setup stays Lv0.
	# Keep active board words unmastered so the helper cannot retire its test supply.
	assert(app.growth.ready, "Load the isolated learner before earning the Auto Collect unlock.")
	var protected: Dictionary = {}
	for word: Dictionary in app._word_jelly.game._words:
		protected[str(word.id)] = true
	for id: String in app.growth._word_ages:
		if app.growth.level >= 3:
			break
		if protected.has(id) or app.growth.is_mastered(id) or int(app.growth._word_ages[id]) > app.growth.learning_age():
			continue
		for attempt in range(State.MASTERY_STREAK):
			var result: Dictionary = app.growth.record_attempt("fixture:auto-collect-unlock:%s:%d" % [id, attempt], [id], true)
			assert(bool(result.save_ok), "The explicit Auto Collect fixture mastery must persist.")
	assert(app.growth.level >= 3, "Five independent mastered words must unlock Auto Collect.")
	app._refresh_growth()
	app._sync_jelly()


static func reserve_pair_chest(app) -> void:
	app.model.chest_earned = true


static func earn_pair_chest(app) -> void:
	reserve_pair_chest(app)


static func finish_celebration(app) -> void:
	# Chest/result-focused suites explicitly cross the shared presentation gate.
	var round_end = app.get("_round_end")
	if round_end != null and round_end.is_active():
		round_end.advance(float(round_end.snapshot().duration) + 0.01)
	app._refresh()


static func dismiss_jelly_upgrade_intro(app) -> void:
		if app._campaign.upgrades.visible and app._campaign.upgrades.is_offer():
			app._campaign.upgrades._offer_later.pressed.emit()
