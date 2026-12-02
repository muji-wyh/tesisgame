extends RefCounted
## Scene transitions and saved settlement ownership, separate from board physics.

const Map = preload("res://scripts/word_jelly_map.gd")
const Store = preload("res://scripts/word_jelly_campaign_store.gd")
const Catalog = preload("res://scripts/word_jelly_stage_catalog.gd")
const Context = preload("res://scripts/learning_context.gd")
const Feel = preload("res://scripts/chest_feel.gd")
const BossCatalog = preload("res://scripts/word_jelly_boss_catalog.gd")
const Upgrades = preload("res://scripts/word_jelly_upgrades.gd")
const Economy = preload("res://scripts/coin_economy.gd")
const Wallet = preload("res://scripts/coin_wallet.gd")
const RpgCatalog = preload("res://scripts/word_jelly_rpg_catalog.gd")
const RpgStore = preload("res://scripts/word_jelly_rpg_store.gd")
const RpgOverlay = preload("res://scripts/word_jelly_rpg_overlay.gd")
var map: Map
var upgrades: Upgrades
var store: Store
var rpg_store: RpgStore
var rpg_overlay: RpgOverlay
var selected_ascensions: Dictionary = {}
var _rpg_notice: String = ""
var _last_round_new_relics: Array[String] = []
var _last_round_tokens: int = 0
var starting: bool = false
var settling: bool = false
var return_home_after_settlement: bool = false
var error: String = ""
var pending_plan: Dictionary = {}
var request_context: Dictionary = {}
var context_key: String = ""
var active_context_key: String = ""
var selected_stage: int = 0
var challenge: bool = false
var _app
var _result_draft: Dictionary = {}
var _result_round: String = ""
var _settlement_elapsed: float = 0.0
var _bonus_presented: bool = false
var _buying_upgrade: bool = false
var _upgrade_error: String = ""
var _last_unlocked: int = 0
var _last_unlocked_kind: String = "jelly"
var _pending_challenge_record: int = 0
var _challenge_previous_best: int = 0
var _result_committed: bool = false
var _result_summary_presented: bool = false
var _result_returned: bool = false
var _result_retry: bool = false
var _result_upgrades: bool = false
var _result_context_key: String = ""
# Leaving the old session can synchronously publish its failure before the new request exists.
var requesting_preparation: bool = false


func configure(app, path: String, host: Object = null) -> void:
	_app = app
	store = Store.new(path, host)
	if not store.load_state():
		error = store.error
	var rpg_path: String = "user://jelly-rpg-v1.cfg"
	if not path.is_empty():
		var dir: String = path.get_base_dir()
		var base: String = path.get_file().get_basename()
		rpg_path = "%s/%s-rpg.cfg" % [dir, base] if not dir.is_empty() else "%s-rpg.cfg" % base
	rpg_store = RpgStore.new(rpg_path, host)
	rpg_store.load_state()
	map = Map.new()
	app.add_child(map)
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map.stage_selected.connect(request_stage)
	map.challenge_selected.connect(request_challenge)
	map.home_requested.connect(_home)
	map.retry_requested.connect(retry)
	map.upgrades_requested.connect(open_upgrades)
	map.rpg_requested.connect(open_rpg)
	map.chapter_milestone_requested.connect(claim_chapter_milestone)
	map.changed.connect(_publish)
	if app.audio.has_signal("status_changed"):
		app.audio.connect("status_changed", func(_message: String) -> void: _sync_map_audio())
	upgrades = Upgrades.new()
	app.add_child(upgrades)
	upgrades.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	upgrades.back_requested.connect(close_upgrades)
	upgrades.purchase_requested.connect(purchase_upgrade)
	upgrades.contribution_requested.connect(contribute_upgrade)
	upgrades.prestige_requested.connect(purchase_prestige_rank)
	upgrades.audio_requested.connect(_upgrade_audio)
	upgrades.charging_changed.connect(_upgrade_charging_changed)
	upgrades.retry_requested.connect(retry)
	upgrades.intro_accepted.connect(_accept_upgrade_intro)
	upgrades.intro_dismissed.connect(_dismiss_upgrade_intro)
	upgrades.changed.connect(_publish)
	rpg_overlay = RpgOverlay.new()
	app.add_child(rpg_overlay)
	rpg_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rpg_overlay.closed.connect(close_rpg)
	rpg_overlay.stance_selected.connect(select_rpg_stance)
	rpg_overlay.relic_toggled.connect(toggle_rpg_relic)
	rpg_overlay.relic_upgrade_requested.connect(upgrade_rpg_relic)
	rpg_overlay.bounty_claimed.connect(claim_rpg_bounty)
	rpg_overlay.deed_claimed.connect(claim_rpg_deed)
	rpg_overlay.ascension_selected.connect(select_boss_ascension)


func is_open() -> bool:
	return is_instance_valid(map) and map.visible or is_instance_valid(upgrades) and upgrades.visible \
		or is_instance_valid(rpg_overlay) and rpg_overlay.visible


func _publish() -> void:
	if _app._host != null and not _app._releasing_professional_views and is_instance_valid(_app._active_jelly()):
		_app._publish_active_jelly()


func set_active(active: bool) -> void:
	var rpg_open: bool = is_instance_valid(rpg_overlay) and rpg_overlay.visible
	map.set_active(active and not upgrades.visible and not rpg_open)
	_sync_map_audio()
	upgrades.set_active(active and not rpg_open)


func _sync_map_audio() -> void:
	if is_instance_valid(map):
		map.set_audio_enabled(_app.audio.get("available") == true \
			and _app.audio.get("muted") != true and not _app._page_hidden)


func set_reduced_motion(value: bool) -> void:
	map.set_reduced_motion(value)
	upgrades.set_reduced_motion(value)
	if is_instance_valid(rpg_overlay) and rpg_overlay.visible:
		rpg_overlay.configure(_rpg_overlay_payload(), value)


func allows_focus(control: Control) -> bool:
	if is_instance_valid(rpg_overlay) and rpg_overlay.visible:
		return rpg_overlay.is_ancestor_of(control)
	return upgrades.is_ancestor_of(control) if upgrades.visible else map.is_ancestor_of(control)


func default_focus() -> Control:
	if is_instance_valid(rpg_overlay) and rpg_overlay.visible:
		return rpg_overlay._close_button
	if upgrades.visible:
		return upgrades.default_focus()
	var controls: Array[Control] = map.navigation_controls()
	return controls.back() if not controls.is_empty() else map


func _total_chapter_stars() -> int:
	if not store.ready:
		return 0
	var total: int = 0
	for ch in range(1, Catalog.CHAPTERS.size() + 1):
		total += store.chapter_stars(context_key, ch)
	return total


func _mastered_word_lookup() -> Dictionary:
	if _app == null or _app.growth == null:
		return {}
	return _app.growth._mastered_words.duplicate()


func rpg_profile_snapshot() -> Dictionary:
	var ctx: String = active_context_key if not active_context_key.is_empty() else context_key
	var victories: Array = store.boss_victories(ctx) if store.ready and not ctx.is_empty() else []
	var pip_lv: int = _app.growth.level if _app != null and _app.growth != null else 0
	var pip_age: int = _app.growth.age if _app != null and _app.growth != null else 0
	var upg: Dictionary = store.upgrade_state() if store.ready else {}
	var rstate: Dictionary = rpg_store.state() if rpg_store != null and rpg_store.ready else {}
	if rpg_store != null and rpg_store.ready and not victories.is_empty():
		var slots: int = RpgCatalog.relic_slot_capacity(victories.size(), pip_lv)
		rpg_store.sync_boss_victories(victories, slots)
		rstate = rpg_store.state()
	return RpgCatalog.compute_profile(pip_lv, pip_age, upg, rstate,
		_mastered_word_lookup(), victories.size(), _total_chapter_stars())


func _rpg_overlay_payload() -> Dictionary:
	var profile: Dictionary = rpg_profile_snapshot()
	var rstate: Dictionary = rpg_store.state() if rpg_store != null and rpg_store.ready else {}
	var deeds_prog: Dictionary = {}
	if rpg_store != null and rpg_store.ready:
		for deed: Dictionary in RpgStore.DEEDS:
			deeds_prog[str(deed.id)] = rpg_store.deed_progress(deed)
	return {
		"profile": profile,
		"rpg_state": rstate,
		"relic_levels": rstate.get("relic_levels", {}),
		"boss_tokens": rpg_store.boss_tokens() if rpg_store != null and rpg_store.ready else 0,
		"boss_victories": store.boss_victories(context_key) if store.ready and not context_key.is_empty() else [],
		"boss_ascensions": rstate.get("boss_ascensions", {}),
		"selected_ascensions": selected_ascensions.duplicate(),
		"coins": _app.coin_wallet.balance,
		"pip_level": _app.growth.level if _app != null and _app.growth != null else 0,
		"claimable_count": rpg_store.claimable_count() if rpg_store != null and rpg_store.ready else 0,
		"deed_progress": deeds_prog,
		"notice": _rpg_notice
	}


func open_rpg(tab: String = "build") -> void:
	if _app._page_hidden or starting or settling or not map.visible or upgrades.visible:
		return
	if rpg_store == null or not rpg_store.ready:
		return
	_rpg_notice = ""
	rpg_overlay.open(_rpg_overlay_payload(), tab, _app.reduced_motion)
	_app._sync_jelly()
	_app._refresh()


func close_rpg() -> void:
	if is_instance_valid(rpg_overlay) and rpg_overlay.visible:
		rpg_overlay.hide()
	_rpg_notice = ""
	if map.visible:
		map.configure(_map_state(), _app.reduced_motion)
	_app._sync_jelly()
	_app._refresh()


func select_rpg_stance(stance_id: String) -> void:
	if rpg_store == null or not rpg_store.ready:
		return
	if not rpg_store.set_stance(stance_id):
		_rpg_notice = rpg_store.error
	else:
		_rpg_notice = ""
		if _app.has_method("trigger_haptic"):
			_app.trigger_haptic("tap")
	if is_instance_valid(rpg_overlay) and rpg_overlay.visible:
		rpg_overlay.configure(_rpg_overlay_payload(), _app.reduced_motion)
	if map.visible:
		map.configure(_map_state(), _app.reduced_motion)


func toggle_rpg_relic(relic_id: String) -> void:
	if rpg_store == null or not rpg_store.ready:
		return
	var profile: Dictionary = rpg_profile_snapshot()
	if not rpg_store.toggle_equip_relic(relic_id, int(profile.slot_capacity)):
		_rpg_notice = rpg_store.error
	else:
		_rpg_notice = ""
	if is_instance_valid(rpg_overlay) and rpg_overlay.visible:
		rpg_overlay.configure(_rpg_overlay_payload(), _app.reduced_motion)


func upgrade_rpg_relic(relic_id: String) -> void:
	if rpg_store == null or not rpg_store.ready:
		return
	var result: Dictionary = rpg_store.upgrade_relic(relic_id, _app.coin_wallet)
	if not bool(result.get("ok", false)):
		_rpg_notice = str(result.get("error", "Could not upgrade relic."))
	else:
		_rpg_notice = ""
		_app._coin_flight.sync(_app.coin_wallet.balance)
		_app.audio.play_upgrade_milestone()
		if _app.has_method("trigger_haptic"):
			_app.trigger_haptic("impact")
	if is_instance_valid(rpg_overlay) and rpg_overlay.visible:
		rpg_overlay.configure(_rpg_overlay_payload(), _app.reduced_motion)
	if map.visible:
		map.configure(_map_state(), _app.reduced_motion)
	_app._refresh()


func claim_rpg_bounty(uid: String) -> void:
	if rpg_store == null or not rpg_store.ready:
		return
	var result: Dictionary = rpg_store.claim_bounty(uid, _app.coin_wallet)
	if not bool(result.get("ok", false)):
		_rpg_notice = str(result.get("error", "Could not claim bounty."))
	else:
		_rpg_notice = ""
		_app._coin_flight.sync(_app.coin_wallet.balance)
		_app.audio.play_upgrade_milestone()
	if is_instance_valid(rpg_overlay) and rpg_overlay.visible:
		rpg_overlay.configure(_rpg_overlay_payload(), _app.reduced_motion)
	if map.visible:
		map.configure(_map_state(), _app.reduced_motion)
	_app._refresh()


func claim_rpg_deed(deed_id: String) -> void:
	if rpg_store == null or not rpg_store.ready:
		return
	var result: Dictionary = rpg_store.claim_deed(deed_id, _app.coin_wallet)
	if not bool(result.get("ok", false)):
		_rpg_notice = str(result.get("error", "Could not claim deed."))
	else:
		_rpg_notice = ""
		_app._coin_flight.sync(_app.coin_wallet.balance)
		_app.audio.play_upgrade_milestone()
	if is_instance_valid(rpg_overlay) and rpg_overlay.visible:
		rpg_overlay.configure(_rpg_overlay_payload(), _app.reduced_motion)
	if map.visible:
		map.configure(_map_state(), _app.reduced_motion)
	_app._refresh()


func select_boss_ascension(boss_id: int, tier: int) -> void:
	selected_ascensions[str(boss_id)] = clampi(tier, 0, 2)
	_rpg_notice = ""
	if is_instance_valid(rpg_overlay) and rpg_overlay.visible:
		rpg_overlay.configure(_rpg_overlay_payload(), _app.reduced_motion)


func _preview_word() -> Dictionary:
	return {"id": "cat", "text": "cat", "image": "res://assets/images/ui/modes/cat.webp"}


func _upgrade_state() -> Dictionary:
	var state: Dictionary = store.upgrade_state() if store.ready else \
		upgrades._state.duplicate(true) if not upgrades._state.is_empty() else \
			{"level": 1, "auto_merge_level": 1, "star_charm_level": 1, "prestige_rank": 0,
				"funded": {"jelly": 0, "auto_merge": 0, "star_charm": 0},
				"pending": {}, "intro": "unseen"}
	var pending: Dictionary = state.pending
	var storage_error: String = error
	if not _app.coin_wallet.ready or not _app.coin_wallet.error.is_empty():
		storage_error = _app.coin_wallet.error if not _app.coin_wallet.error.is_empty() \
			else "Load your saved coins before buying a Jelly upgrade."
	state["balance"] = _app.coin_wallet.balance
	state["paid"] = not pending.is_empty() and _app.coin_wallet.has_purchase(str(pending.id), _pending_upgrade_amount(pending))
	state["busy"] = _buying_upgrade
	state["error"] = _upgrade_error if not _upgrade_error.is_empty() else storage_error
	state["retry"] = not storage_error.is_empty() or not pending.is_empty()
	state["just_unlocked"] = _last_unlocked
	state["just_unlocked_kind"] = _last_unlocked_kind
	state["all_tracks_maxed"] = store.all_tracks_maxed() if store.ready else false
	return state


func open_upgrades() -> void:
	if _app._page_hidden or starting or settling or _buying_upgrade or not map.visible \
		or upgrades.visible or not store.ready or not error.is_empty():
		return
	_upgrade_error = ""
	_last_unlocked = 0
	_show_upgrades()


func _show_upgrades() -> void:
	map.close()
	_app._on_input_canceled()
	_app.audio.stop_jelly_sounds()
	if not upgrades.present(_upgrade_state(), _preview_word(), _app.reduced_motion):
		_upgrade_failed("The Jelly ability preview could not load its existing artwork.")
		return
	if _app.has_method("pulse_screen_veil"):
		_app.pulse_screen_veil()
	_app._sync_jelly()
	_app._refresh()
	_publish()


func close_upgrades() -> void:
	if _buying_upgrade or _app._page_hidden or not upgrades.visible:
		return
	if upgrades.is_offer():
		_dismiss_upgrade_intro()
		return
	upgrades.close()
	map.configure(_map_state(), _app.reduced_motion)
	map.show()
	if _app.has_method("pulse_screen_veil"):
		_app.pulse_screen_veil()
	_app._sync_jelly()
	_app._refresh()
	map._upgrades.grab_focus.call_deferred()
	_publish()


func _maybe_offer_upgrade() -> void:
	if not store.ready or not error.is_empty() or not map.visible \
		or store.upgrade_state().intro != "offer" or store.merged_level() != 1:
		return
	if not upgrades.present(_upgrade_state(), _preview_word(), _app.reduced_motion, 2, true):
		_upgrade_failed("The first Jelly upgrade introduction could not load.")
		return
	_app._sync_jelly()


func _accept_upgrade_intro() -> void:
	if _buying_upgrade or _app._page_hidden or not upgrades.visible or not upgrades.is_offer():
		return
	if not error.is_empty():
		if not store.load_state() or not _app.coin_wallet.load_state():
			_upgrade_failed(store.error if not store.ready else _app.coin_wallet.error)
			return
		error = ""
	if not store.begin_upgrade_guide():
		_upgrade_failed(store.error)
		return
	_show_upgrades()


func _dismiss_upgrade_intro() -> void:
	if _buying_upgrade or _app._page_hidden or not upgrades.visible or not upgrades.is_offer():
		return
	if not store.begin_upgrade_guide():
		_upgrade_failed(store.error)
		return
	error = ""
	_upgrade_error = ""
	upgrades.close()
	_app._sync_jelly()
	_app._refresh()
	map._upgrades.grab_focus.call_deferred()
	_publish()


func _upgrade_failed(message: String) -> void:
	_buying_upgrade = false
	error = message if not message.is_empty() else "The Jelly upgrade could not be saved. Please retry."
	upgrades.configure(_upgrade_state())
	_app._announce_status(error)
	_app._refresh()
	_publish()


func _recover_upgrade() -> bool:
	var pending: Dictionary = store.upgrade_state().pending
	if pending.is_empty() or not _app.coin_wallet.has_purchase(str(pending.id), _pending_upgrade_amount(pending)):
		return true
	var completed: bool = store.complete_upgrade_contribution(_app.coin_wallet) \
		if pending.get("mode", "") == "contribution" \
		else store.complete_upgrade(int(pending.level), _app.coin_wallet, str(pending.kind))
	if not completed:
		error = store.error
		return false
	return true


func _pending_upgrade_amount(pending: Dictionary) -> int:
	return int(pending.get("amount", pending.get("price", 0)))


func _upgrade_charging_changed(charging: bool) -> void:
	if charging:
		_app.audio.interact(_app.model.theme_id, true)
	_app.audio.set_upgrade_charging(charging)


func _upgrade_audio(cue: String) -> void:
	if cue == "upgrade_coin":
		_app.audio.play_upgrade_coin_spend()
		if _app.has_method("trigger_haptic"):
			_app.trigger_haptic("tap")
	elif cue == "goal_complete":
		_app.audio.play_upgrade_milestone()
		if _app.has_method("trigger_haptic"):
			_app.trigger_haptic("impact")
	else:
		_app.audio.play_jelly_cue(cue)


func contribute_upgrade(kind: String, amount: int = 25, resume_pending: bool = false) -> void:
	if _buying_upgrade or _app._page_hidden or starting or settling or not upgrades.visible \
		or not upgrades._active or upgrades.is_offer() or not store.ready or not error.is_empty() \
		or kind not in Store.UPGRADE_LEVEL_KEYS or amount < Wallet.PURCHASE_UNIT \
		or amount % Wallet.PURCHASE_UNIT != 0 \
		or store.upgrade_level(kind) >= Economy.MAX_UPGRADE_LEVEL:
		return
	var current: Dictionary = store.upgrade_state()
	var remaining: int = Economy.permanent_upgrade_price(kind, store.upgrade_level(kind) + 1) - int(current.funded.get(kind, 0))
	if amount > remaining:
		return
	if not resume_pending and (str(upgrades.snapshot().get("kind", "")) != kind \
		or int(upgrades._state.get("level", 0)) != int(current.level) \
		or int(upgrades._state.get("auto_merge_level", 0)) != int(current.auto_merge_level) \
		or int(upgrades._state.get("star_charm_level", 0)) != int(current.star_charm_level) \
		or upgrades._state.get("funded", {}) != current.funded):
		return
	var pending: Dictionary = current.pending
	if not pending.is_empty() and (pending.get("mode", "") != "contribution" \
		or str(pending.kind) != kind or int(pending.amount) != amount):
		return
	if not _app.coin_wallet.ready or not _app.coin_wallet.error.is_empty():
		_upgrade_failed(_app.coin_wallet.error)
		return
	var paid: bool = not pending.is_empty() \
		and _app.coin_wallet.has_purchase(str(pending.id), _pending_upgrade_amount(pending))
	if _app.coin_wallet.balance < amount and not paid:
		upgrades.configure(_upgrade_state())
		_publish()
		return
	_buying_upgrade = true
	_upgrade_error = ""
	var previous_level: int = store.upgrade_level(kind)
	# Keep the held control enabled while this synchronous journal commits.
	if not store.begin_upgrade_contribution(kind, amount):
		_upgrade_failed(store.error)
		return
	pending = store.upgrade_state().pending
	var spent: Dictionary = _app.coin_wallet.spend(str(pending.id), int(pending.amount))
	if not spent.ok:
		if spent.get("reason") == "insufficient":
			_buying_upgrade = false
			upgrades.configure(_upgrade_state())
			_publish()
		else:
			_upgrade_failed(_app.coin_wallet.error)
		return
	if not store.complete_upgrade_contribution(_app.coin_wallet):
		_upgrade_failed(store.error)
		return
	_buying_upgrade = false
	error = ""
	_upgrade_error = ""
	_last_unlocked = store.upgrade_level(kind) if store.upgrade_level(kind) > previous_level else 0
	_last_unlocked_kind = kind
	_app._coin_flight.sync(_app.coin_wallet.balance, false)
	upgrades.configure(_upgrade_state())
	# The upgrade page owns this receipt; hidden game controls refresh on exit.
	_publish()


func purchase_upgrade(level: int, kind: String = "jelly") -> void:
	if _buying_upgrade or _app._page_hidden or starting or settling or not upgrades.visible \
		or not upgrades._active or upgrades.is_offer() or not store.ready \
		or kind not in Store.UPGRADE_LEVEL_KEYS or level != store.upgrade_level(kind) + 1 \
		or level > Economy.MAX_UPGRADE_LEVEL:
		return
	var pending: Dictionary = store.upgrade_state().pending
	if pending.get("mode", "") == "contribution":
		return
	if not pending.is_empty() and pending.kind != kind:
		_upgrade_failed("Finish the saved upgrade before buying another.")
		return
	var price: int = int(pending.price) if not pending.is_empty() else Economy.permanent_upgrade_price(kind, level)
	var paid: bool = not pending.is_empty() and _app.coin_wallet.has_purchase(str(pending.id), price)
	if not _app.coin_wallet.ready:
		_upgrade_failed(_app.coin_wallet.error)
		return
	if _app.coin_wallet.balance < price and not paid:
		_upgrade_error = "Need %d more coins. Earn them by playing stages." % (price - _app.coin_wallet.balance)
		upgrades.configure(_upgrade_state())
		_publish()
		return
	_buying_upgrade = true
	_upgrade_error = ""
	upgrades.configure(_upgrade_state())
	if not store.begin_upgrade(level, kind):
		_upgrade_failed(store.error)
		return
	pending = store.upgrade_state().pending
	var spent: Dictionary = _app.coin_wallet.spend(str(pending.id), int(pending.price))
	if not spent.ok:
		if spent.get("reason") == "insufficient":
			_buying_upgrade = false
			_upgrade_error = "Need %d more coins." % (int(pending.price) - _app.coin_wallet.balance)
			upgrades.configure(_upgrade_state())
			_publish()
		else:
			_upgrade_failed(_app.coin_wallet.error)
		return
	_app._coin_flight.sync(_app.coin_wallet.balance)
	if not store.complete_upgrade(level, _app.coin_wallet, kind):
		_upgrade_failed(store.error)
		return
	_buying_upgrade = false
	error = ""
	_upgrade_error = ""
	_last_unlocked = level
	_last_unlocked_kind = kind
	upgrades.configure(_upgrade_state())
	_app._sync_jelly()
	_app._refresh()
	_publish()


func purchase_prestige_rank() -> void:
	if _buying_upgrade or _app._page_hidden or starting or settling or not upgrades.visible \
		or not upgrades._active or upgrades.is_offer() or not store.ready or not error.is_empty() \
		or not store.all_tracks_maxed():
		return
	var current: int = store.prestige_rank()
	if current >= Economy.MAX_PRESTIGE_RANK:
		return
	if not _app.coin_wallet.ready or not _app.coin_wallet.error.is_empty():
		_upgrade_failed(_app.coin_wallet.error)
		return
	var next_rank: int = current + 1
	var price: int = Economy.prestige_price(next_rank)
	var receipt: String = "jelly-prestige-v1:%d" % next_rank
	var paid: bool = _app.coin_wallet.has_purchase(receipt, price)
	if _app.coin_wallet.balance < price and not paid:
		_upgrade_error = "Need %d more coins. Earn them by playing stages." % (price - _app.coin_wallet.balance)
		upgrades.configure(_upgrade_state())
		_publish()
		return
	_buying_upgrade = true
	_upgrade_error = ""
	if not paid:
		var spent: Dictionary = _app.coin_wallet.spend(receipt, price)
		if not spent.ok:
			if spent.get("reason") == "insufficient":
				_buying_upgrade = false
				_upgrade_error = "Need %d more coins." % (price - _app.coin_wallet.balance)
				upgrades.configure(_upgrade_state())
				_publish()
			else:
				_upgrade_failed(_app.coin_wallet.error)
			return
	if not store.purchase_prestige_rank(_app.coin_wallet):
		_upgrade_failed(store.error)
		return
	_buying_upgrade = false
	error = ""
	_upgrade_error = ""
	_app._coin_flight.sync(_app.coin_wallet.balance, false)
	_app.audio.play_upgrade_milestone()
	upgrades.configure(_upgrade_state())
	_app._sync_jelly()
	_app._refresh()
	_publish()


func _key(context: Dictionary) -> String:
	return "professional:%s:%s" % [context.get("course_id", ""), context.get("module_id", "")] \
		if context.get("track") == "professional" else "growth"


func open_map() -> void:
	if _app._page_hidden or settling or _app._jelly_pause_open():
		return
	request_context = Context.freeze(_app._desired_learning_context("word_jelly"))
	context_key = _key(request_context)
	if not store.ready and not store.load_state():
		error = store.error
	if store.ready and not store.pending(context_key).is_empty():
		if not _recover_result():
			_show_map()
			return
	if store.ready and not _recover_upgrade():
		_show_map()
		return
	_app._hide_mode_menu(false, false)
	_app._on_input_canceled()
	_app.audio.stop_jelly_sounds()
	_show_map()


func _show_map() -> void:
	upgrades.close()
	_sync_map_audio()
	map.open(_map_state(), _app.reduced_motion)
	if _app.has_method("pulse_screen_veil"):
		_app.pulse_screen_veil()
	_app._sync_jelly()
	_app._refresh()
	_maybe_offer_upgrade()


func _upgrade_affordable() -> bool:
	if not store.ready or not _app.coin_wallet.ready:
		return false
	var balance: int = _app.coin_wallet.balance
	if balance < Wallet.PURCHASE_UNIT:
		return false
	var state: Dictionary = store.upgrade_state()
	for kind: String in Store.UPGRADE_LEVEL_KEYS:
		var owned: int = int(state.get(Store.UPGRADE_LEVEL_KEYS[kind], 1))
		if owned < Economy.MAX_UPGRADE_LEVEL:
			var remaining: int = Economy.permanent_upgrade_price(kind, owned + 1) - int(state.funded.get(kind, 0))
			if remaining > 0 and balance >= remaining:
				return true
	if store.all_tracks_maxed() and store.prestige_rank() < Economy.MAX_PRESTIGE_RANK:
		return balance >= Economy.prestige_price(store.prestige_rank() + 1)
	return false


func claim_chapter_milestone(chapter: int, threshold: int) -> bool:
	if starting or settling or not map.visible or upgrades.visible or not store.ready \
		or not error.is_empty() or _app._page_hidden:
		return false
	var reward: int = Economy.chapter_milestone_reward(threshold)
	if reward <= 0 or store.chapter_stars(context_key, chapter) < threshold:
		return false
	var key: String = Store.chapter_milestone_key(chapter, threshold)
	if key in store.chapter_milestones(context_key):
		return true
	if not _app.coin_wallet.ready or not _app.coin_wallet.error.is_empty():
		error = _app.coin_wallet.error if not _app.coin_wallet.error.is_empty() \
			else "Load your saved coins before claiming a chapter reward."
		map.configure(_map_state(), _app.reduced_motion)
		return false
	var receipt: String = "jelly-chapter-milestone:%s:%d:%d" % [context_key, chapter, threshold]
	var credited: Dictionary = _app.coin_wallet.credit_amount(receipt, reward)
	if not credited.ok:
		error = _app.coin_wallet.error
		map.configure(_map_state(), _app.reduced_motion)
		return false
	if not store.claim_chapter_milestone(context_key, chapter, threshold):
		error = store.error
		map.configure(_map_state(), _app.reduced_motion)
		return false
	_app._coin_flight.sync(_app.coin_wallet.balance)
	_app.audio.play_upgrade_milestone()
	map.configure(_map_state(), _app.reduced_motion)
	_app._refresh()
	_publish()
	return true


func _map_state() -> Dictionary:
	var highest: int = store.highest_cleared(context_key) if store.ready else 0
	var ratings: Dictionary = {}
	for number in range(1, highest + 1):
		ratings[str(number)] = store.best_stars(context_key, number)
	var chapter_stars_map: Dictionary = {}
	for chapter in range(1, Catalog.CHAPTERS.size() + 1):
		chapter_stars_map[chapter] = store.chapter_stars(context_key, chapter) if store.ready else 0
	return {"highest_cleared": highest, "best_stars": ratings, "frontier": mini(highest + 1, 99),
		"context_key": context_key,
		"pip_age": _app.growth.age, "pip_profile": _app._professional_profile_for(request_context),
		"coins": _app.coin_wallet.balance, "error": error,
		"loading": starting, "pending_stage": selected_stage,
		"boss_markers": BossCatalog.map_markers(mini(highest + 1, 99)),
		"boss_victories": store.boss_victories(context_key) if store.ready else [],
		"merged_level": store.merged_level() if store.ready else 1,
		"auto_merge_level": store.auto_merge_level() if store.ready else 1,
		"star_charm_level": store.star_charm_level() if store.ready else 1,
		"prestige_rank": store.prestige_rank() if store.ready else 0,
		"upgrade_affordable": _upgrade_affordable(),
		"chapter_stars": chapter_stars_map,
		"chapter_milestones": store.chapter_milestones(context_key) if store.ready else [],
		"rpg_claimable": rpg_store.claimable_count() if rpg_store != null and rpg_store.ready else 0,
		"rpg_stance_badge": str(RpgCatalog.stance_by_id(rpg_store.stance()).badge) if rpg_store != null and rpg_store.ready else "SPARK"}


func request_stage(number: int) -> void:
	if starting or settling or not map.visible or upgrades.visible or not store.ready or not error.is_empty() \
		or not store.available(context_key, number):
		return
	selected_stage = number
	challenge = false
	_start_request()


func request_challenge() -> void:
	if starting or settling or not map.visible or upgrades.visible or not store.ready or not error.is_empty():
		return
	selected_stage = 0
	challenge = true
	_start_request()


func _start_request() -> void:
	starting = true
	pending_plan.clear()
	error = ""
	map.configure(_map_state(), _app.reduced_motion)
	requesting_preparation = true
	var started: bool = _app.new_round(-1, false, "", "word_jelly", "", false)
	requesting_preparation = false
	if started:
		_app._default_focus().grab_focus()
		_app._restore_mode_music()
	elif not _app._pending_professional_round.is_empty() and _app.professional.phase == "failed":
		start_failed(_app.professional.error)
	else:
		if _app._pending_vocabulary_round.is_empty() and _app._pending_professional_round.is_empty():
			starting = false
			if error.is_empty():
				error = "This stage could not start. Please retry."
			map.configure(_map_state(), _app.reduced_motion)


func prepare_plan(words: Array, seed: int) -> Dictionary:
	if not starting:
		return {"ok": false, "error": "Choose a stage before preparing its words."}
	var recipe: Dictionary = store.recipe(context_key, selected_stage) if not challenge else {}
	var result: Dictionary
	if not pending_plan.is_empty():
		result = Catalog.rebuild_plan(Catalog.to_recipe(pending_plan), words)
	elif not recipe.is_empty():
		result = Catalog.rebuild_plan(recipe, words)
	else:
		var eligible: Array = words.filter(func(word: Dictionary) -> bool:
			return word.get("track") == "professional" or int(word.get("min_age", 3)) == _app.growth.learning_age())
		var weak: Array = eligible.filter(func(word: Dictionary) -> bool: return not _app._jelly_word_mastered(word))
		var limit: int = 16 if challenge else mini(3 + selected_stage - 1, 8)
		if weak.size() < limit:
			for word: Dictionary in eligible:
				if weak.size() >= limit:
					break
				if not weak.any(func(item: Dictionary) -> bool: return item.id == word.id):
					weak.append(word)
		result = Catalog.make_plan(selected_stage, weak, _app.growth.learning_age(), seed, challenge)
	if not result.get("ok", false):
		error = str(result.get("error", "This stage vocabulary is unavailable."))
		return result
	var refresh_pressure: bool = not challenge and selected_stage > store.highest_cleared(context_key) \
		and store.pending(context_key).is_empty()
	if refresh_pressure:
		result = Catalog.tighten_plan_pressure(result)
		if not result.get("ok", false):
			error = str(result.error)
			return result
	if challenge:
		var current: Array = result.words.filter(func(word: Dictionary) -> bool: return not _app._jelly_word_mastered(word))
		var review: Array = result.words.filter(func(word: Dictionary) -> bool: return _app._jelly_word_mastered(word))
		result.words = current + review
		result.word_ids = result.words.map(func(word: Dictionary) -> String: return str(word.id))
	if not challenge and not store.reserve_plan(context_key, result, refresh_pressure):
		error = store.error
		return {"ok": false, "error": error}
	result["merged_level_limit"] = store.merged_level()
	result["auto_merge_level"] = store.auto_merge_level()
	result["star_charm_level"] = store.star_charm_level()
	result["auto_collect_campaign_unlocked"] = store.highest_cleared(context_key) >= 1
	result["rpg_profile"] = rpg_profile_snapshot()
	result["mastered_word_ids"] = _mastered_word_lookup()
	var boss_index: int = BossCatalog.STAGES.find(selected_stage)
	var boss_id: int = boss_index + 1 if boss_index >= 0 else 0
	var defeated_already: bool = boss_id > 0 and boss_id in store.boss_victories(context_key)
	var asc_tier: int = int(selected_ascensions.get(str(boss_id), 0)) if defeated_already else 0
	result["boss"] = BossCatalog.encounter(selected_stage, not challenge and selected_stage == 1 \
		and store.highest_cleared(context_key) == 0, asc_tier)
	pending_plan = result.duplicate(true)
	return result


func round_started() -> void:
	starting = false
	active_context_key = context_key
	_result_draft.clear()
	_result_round = ""
	_bonus_presented = false
	_result_committed = false
	_result_summary_presented = false
	_result_returned = false
	_result_retry = false
	_result_upgrades = false
	return_home_after_settlement = false
	error = ""
	map.close()
	upgrades.close()
	if _app.has_method("pulse_screen_veil"):
		_app.pulse_screen_veil()
	pending_plan.clear()
	_challenge_previous_best = store.challenge_best_stage(active_context_key)
	if _app._word_jelly.game.stage_run.kind == "challenge":
		record_challenge_stage(_app._word_jelly.game.stage_run.challenge_stage)


func record_challenge_stage(stage: int) -> void:
	if store.record_challenge_stage(active_context_key, stage):
		_pending_challenge_record = 0
		return
	_pending_challenge_record = stage
	error = store.error
	_app._word_jelly.game.error = error
	_app._announce_status(error)


func is_bound_round() -> bool:
	return _app._mode_id == "word_jelly" and _app._word_jelly.game.stage_run != null


func capture_result(result: Dictionary) -> bool:
	if not result.has("campaign"):
		return true
	var stage: Dictionary = result.campaign
	var chest_coins: int = 0
	var reward_id: String = "jelly:" + _app._round_id + ":0"
	if int(result.get("chest_count", 0)) > 0:
		if not _app._save_jelly_round_reward():
			error = _app._jelly_rewards.rewards.error
			return false
		chest_coins = int(_app.coin_wallet.chest_reward(reward_id).get("total", 0))
	var number: int = int(stage.number)
	var previous_stars: int = store.best_stars(active_context_key, number) if stage.kind == "main" and number > 0 else 0
	var paid_powerups: int = int(result.get("paid_powerups_used", 0))
	var fragments: int = int(result.get("fragment_count", 0))
	var profile: Dictionary = rpg_profile_snapshot()
	var rpg_clear_ratio: float = float(profile.get("clear_coin_bonus", 0.0))
	var double_leftover: bool = str(profile.get("stance", "")) == "seeker"
	var quote: Dictionary = Catalog.clear_reward(number, int(stage.stars), chest_coins,
		previous_stars, paid_powerups, fragments, rpg_clear_ratio, double_leftover)
	if not quote.ok:
		error = str(quote.error)
		return false
	_result_round = _app._round_id
	_result_context_key = active_context_key
	_result_draft = {"kind": stage.kind, "number": stage.number, "outcome": stage.outcome,
		"stars": stage.stars, "time_elapsed": stage.time_elapsed,
		"seconds_remaining": stage.seconds_remaining, "seconds_total": stage.seconds_total,
		"seconds_added": stage.seconds_added, "score": result.score,
		"collection_count": stage.collection_count, "chest_count": result.chest_count,
		"chest_tier": result.chest_tier, "chest_coins": chest_coins,
		"bonus": quote.bonus, "completed_word_ids": []}
	if int(quote.get("pure_clear_bonus", 0)) > 0:
		_result_draft["pure_clear"] = true
	if int(quote.get("fragment_rebate", 0)) > 0:
		_result_draft["fragment_rebate"] = int(quote.fragment_rebate)
	if stage.kind == "challenge":
		var reached: int = int(stage.get("challenge_stage", 1))
		var milestone_bonus: int = Economy.challenge_milestone_bonus(reached)
		var new_record_bonus: int = Economy.CHALLENGE_NEW_RECORD_BONUS if reached > _challenge_previous_best and reached >= 3 else 0
		var challenge_bonus: int = milestone_bonus + new_record_bonus
		if challenge_bonus > 0:
			_result_draft["bonus"] = int(_result_draft.bonus) + challenge_bonus
			quote["bonus"] = int(quote.bonus) + challenge_bonus
			quote["total"] = int(quote.total) + challenge_bonus
		_result_draft["challenge_stage"] = reached
		_result_draft["challenge_previous_best"] = _challenge_previous_best
		_result_draft["best_combo"] = int(result.get("best_combo", 0))
		_result_draft["max_merge_level"] = int(result.get("max_merge_level", 1))
		_app._round_result["challenge_result"] = {
			"stage": reached,
			"previous_best": _challenge_previous_best,
			"best": maxi(reached, store.challenge_best_stage(active_context_key)),
			"collection_count": int(stage.collection_count),
			"best_combo": int(result.get("best_combo", 0)),
			"max_merge_level": int(result.get("max_merge_level", 1)),
			"bonus_coins": int(_result_draft.bonus),
			"new_best": false, "confirmed": false}
	var boss: Dictionary = result.get("boss", {})
	if bool(boss.get("active", false)):
		var boss_id: int = int(boss.definition.get("id", 0))
		if boss_id > 0:
			_result_draft["boss_roster_version"] = 2
			_result_draft["boss_id"] = boss_id
			var victory: bool = boss.get("outcome") == "defeated" and stage.outcome == "cleared"
			_result_draft["boss_victory"] = victory
			_result_draft["boss_outcome"] = str(boss.get("outcome", ""))
			var asc_tier: int = clampi(int(boss.definition.get("ascension", 0)), 0, 2)
			if asc_tier > 0:
				_result_draft["boss_ascension"] = asc_tier
			if victory and boss_id not in store.boss_victories(active_context_key):
				var bounty: int = Economy.boss_first_victory_bounty(boss_id)
				if bounty > 0:
					_result_draft["boss_first_bounty"] = bounty
					_result_draft["bonus"] = int(_result_draft.bonus) + bounty
					quote["bonus"] = int(quote.bonus) + bounty
					quote["total"] = int(quote.total) + bounty
			elif victory and asc_tier > 0 and rpg_store != null and rpg_store.ready \
				and asc_tier > rpg_store.highest_boss_ascension(boss_id):
				var asc_bounty: int = int(RpgCatalog.ascension_by_tier(asc_tier).coin_bounty)
				if asc_bounty > 0:
					_result_draft["bonus"] = int(_result_draft.bonus) + asc_bounty
					quote["bonus"] = int(quote.bonus) + asc_bounty
					quote["total"] = int(quote.total) + asc_bounty
		elif bool(boss.definition.get("mini", false)) and boss.get("outcome") == "defeated" and stage.outcome == "cleared":
			_result_draft["mini_raid_victory"] = true
			_result_draft["bonus"] = int(_result_draft.bonus) + Economy.MINI_RAID_VICTORY_BONUS
			quote["bonus"] = int(quote.bonus) + Economy.MINI_RAID_VICTORY_BONUS
			quote["total"] = int(quote.total) + Economy.MINI_RAID_VICTORY_BONUS
	for word: Dictionary in result.get("words", []):
		_result_draft.completed_word_ids.append(str(word.id))
	_app._round_result["stage_bonus"] = quote.duplicate(true)
	if not store.queue_result(_result_context_key, _result_round, _result_draft):
		error = store.error
		return false
	return true


func begin_settlement() -> void:
	settling = true
	_settlement_elapsed = 0.0
	_bonus_presented = false
	_app._show_jelly_rewards()
	_app._jelly_rewards.set_settlement_error(error)


func advance(delta: float) -> void:
	if upgrades.visible and not _app._page_hidden:
		upgrades.advance(delta)
	if not settling or _app._page_hidden or _app.collection_page.visible or _app._mode_menu_open() \
		or _app._round_end_active() or _app._round_celebration_active() or not is_finite(delta) or delta <= 0.0:
		return
	var room = _app._jelly_rewards
	room.advance_stage_feedback(delta)
	if not error.is_empty():
		room.set_settlement_error(error)
		return
	if _app._growth_save_failed:
		room.set_settlement_error(_app.growth.error)
		return
	_settlement_elapsed += delta
	if room._save_failed:
		error = room.rewards.error
		room.set_settlement_error(error)
		return
	if _result_draft.is_empty():
		if not capture_result(_app._round_result):
			room.set_settlement_error(error)
			return
		room.set_result_context(_app._round_result, _result_round)
	if room.has_pending():
		if _settlement_elapsed < 0.35 or room._holding or room._opening or room._paused:
			return
		var next: Button = null
		for card: Dictionary in room._cards:
			if not card.opened and not card.button.disabled:
				next = card.button
				break
		if next != null:
			room.begin_hold(next)
			room.advance_hold(Feel.HOLD_SECONDS)
		elif not _app._coin_flight.snapshot().active \
			and absf(_app._coin_counter.displayed - float(_app._coin_counter.target)) <= 0.001:
			if not room.collect_all_coins():
				error = room.rewards.error
				room.set_settlement_error(error)
		return
	if room._opening or room._holding or (room.stage_feedback_active() and not _result_returned) or _app._coin_flight.snapshot().active \
		or absf(_app._coin_counter.displayed - float(_app._coin_counter.target)) > 0.001:
		return
	if not _bonus_presented:
		if not _credit_bonus(_result_draft, _result_round, true):
			room.set_settlement_error(error)
			return
		_bonus_presented = true
		return
	if _settlement_elapsed < 2.2:
		return
	if not _result_committed:
		if not store.complete_result(_result_context_key, _result_round):
			error = store.error
			room.set_settlement_error(error)
			return
		_result_committed = true
		if rpg_store != null and rpg_store.ready:
			var profile: Dictionary = rpg_profile_snapshot()
			var rpg_summary: Dictionary = {
				"collections": int(_result_draft.get("collection_count", 0)),
				"high_collects": int(_app._round_result.get("high_collects", 0)),
				"best_combo": int(_app._round_result.get("best_combo", 0)),
				"skills_used": int(_app._round_result.get("skills_used", 0)),
				"cleared": str(_result_draft.get("outcome", "")) == "cleared",
				"stars": int(_result_draft.get("stars", 0)),
				"pure_clear": bool(_result_draft.get("pure_clear", false)),
				"boss_dodges": int(_app._round_result.get("boss_dodges", 0)),
				"boss_victory": bool(_result_draft.get("boss_victory", false)),
				"boss_id": int(_result_draft.get("boss_id", 0)),
				"boss_ascension": int(_result_draft.get("boss_ascension", 0)),
				"mini_raid_victory": bool(_result_draft.get("mini_raid_victory", false)),
				"challenge_stage": int(_result_draft.get("challenge_stage", 0))
			}
			var rpg_res: Dictionary = rpg_store.record_round_progress(_result_round, rpg_summary, int(profile.slot_capacity))
			_last_round_new_relics = rpg_res.get("new_relics", [])
			_last_round_tokens = int(rpg_res.get("tokens_earned", 0))
			if not _last_round_new_relics.is_empty():
				var first_relic: Dictionary = RpgCatalog.relic_by_id(_last_round_new_relics[0])
				if not first_relic.is_empty():
					_app._announce_status("New Pirate Relic unlocked: %s! (+%d Boss token%s)" % [
						str(first_relic.name), _last_round_tokens, "" if _last_round_tokens == 1 else "s"])
			elif _last_round_tokens > 0:
				_app._announce_status("Earned +%d Boss token%s!" % [_last_round_tokens, "" if _last_round_tokens == 1 else "s"])
	if _needs_result_choice() and not _result_returned:
		if not _result_summary_presented:
			_result_summary_presented = true
			if _result_draft.kind == "challenge":
				var best: int = store.challenge_best_stage(_result_context_key)
				var reached: int = int(_result_draft.challenge_stage)
				var summary := {"stage": reached, "previous_best": _challenge_previous_best, "best": best,
					"collection_count": int(_result_draft.collection_count),
					"best_combo": int(_result_draft.get("best_combo", 0)),
					"max_merge_level": int(_result_draft.get("max_merge_level", 1)),
					"bonus_coins": int(_result_draft.get("bonus", 0)),
					"confirmed": true,
					"new_best": reached > _challenge_previous_best and reached >= best}
				_app._round_result["challenge_result"] = summary.duplicate(true)
				room.present_challenge_result(summary)
			else:
				room.present_stage_failure()
		return
	settling = false
	_app._jelly_rewards_shown = false
	room.pause()
	_app._settlement_dialog.close()
	_app._coin_flight.sync(_app.coin_wallet.balance)
	_app.audio.stop_coin_sounds()
	if return_home_after_settlement:
		return_home_after_settlement = false
		_app._show_mode_menu()
	elif _result_upgrades:
		_result_upgrades = false
		open_map()
		open_upgrades()
	elif _result_retry:
		_result_retry = false
		var kind: String = str(_result_draft.kind)
		var number: int = int(_result_draft.number)
		open_map()
		if kind == "challenge":
			request_challenge()
		else:
			request_stage(number)
	else:
		_show_map()


func _needs_result_choice() -> bool:
	return _result_draft.get("kind") == "challenge" or _result_draft.get("kind") == "main" \
		and _result_draft.get("outcome") in ["timeout", "blocked"]


func accept_result(action: String = "map") -> void:
	if action not in ["map", "retry", "upgrades"] or not settling or not _result_committed \
		or not _result_summary_presented or not error.is_empty() or _result_returned \
		or _app._page_hidden or not _needs_result_choice():
		return
	_result_returned = true
	_result_retry = action == "retry"
	_result_upgrades = action == "upgrades"
	return_home_after_settlement = false


func _credit_bonus(result: Dictionary, round_id: String, animate: bool) -> bool:
	if int(result.bonus) <= 0:
		return true
	var receipt: String = round_id + ":stage-clear"
	var credited: Dictionary = _app.coin_wallet.credit_amount(receipt, int(result.bonus))
	if not credited.ok:
		error = _app.coin_wallet.error
		return false
	if animate and not credited.duplicate:
		_app._jelly_rewards.present_stage_bonus(receipt, credited)
	else:
		_app._coin_flight.sync(_app.coin_wallet.balance)
	return true


func _recover_result() -> bool:
	var pending: Dictionary = store.pending(context_key)
	if pending.is_empty():
		return true
	var room = _app._jelly_rewards
	if not room.configure_saved(_app.data.chests, _app.reduced_motion) and room.has_pending():
		error = room.rewards.error
		return false
	if not room.collect_all_coins():
		error = room.rewards.error
		return false
	if not _credit_bonus(pending.result, str(pending.round_id), false) \
		or not store.complete_result(context_key, str(pending.round_id)):
		if error.is_empty():
			error = store.error
		return false
	return true


func retry() -> void:
	if _app._page_hidden:
		return
	if not _app.coin_wallet.ready or not _app.coin_wallet.error.is_empty():
		_app.coin_wallet.load_state()
	if not store.load_state():
		error = store.error
		if upgrades.visible:
			upgrades.configure(_upgrade_state())
			_app._refresh()
			_publish()
			return
		if settling:
			_app._jelly_rewards.set_settlement_error(error)
		map.configure(_map_state(), _app.reduced_motion)
		return
	error = ""
	if upgrades.visible:
		_upgrade_error = ""
		if upgrades.is_offer():
			upgrades.configure(_upgrade_state())
		else:
			var pending_upgrade: Dictionary = store.upgrade_state().pending
			if not pending_upgrade.is_empty():
				if pending_upgrade.get("mode", "") == "contribution":
					contribute_upgrade(str(pending_upgrade.kind), int(pending_upgrade.amount), true)
				else:
					purchase_upgrade(int(pending_upgrade.level), str(pending_upgrade.kind))
			else:
				upgrades.configure(_upgrade_state())
		_app._refresh()
		return
	if _pending_challenge_record > 0:
		record_challenge_stage(_pending_challenge_record)
		if _pending_challenge_record > 0:
			return
		_app._word_jelly.game.error = ""
	var room = _app._jelly_rewards
	room.set_settlement_error("")
	if room._save_failed or room._collect_pending or room._unsaved_index >= 0:
		room.retry_save()
		if room._save_failed:
			error = room.rewards.error
			if settling:
				room.set_settlement_error(error)
			else:
				map.configure(_map_state(), _app.reduced_motion)
			return
	if settling:
		if not _result_committed and not _result_draft.is_empty() \
			and not store.queue_result(_result_context_key, _result_round, _result_draft):
			error = store.error
			room.set_settlement_error(error)
		return
	if is_open():
		if not _app._pending_professional_round.is_empty():
			starting = true
			map.configure(_map_state(), _app.reduced_motion)
			requesting_preparation = true
			_app.professional.retry()
			requesting_preparation = false
			if _app.professional.phase == "failed":
				start_failed(_app.professional.error)
			return
		if _recover_result() and _recover_upgrade():
			map.configure(_map_state(), _app.reduced_motion)
	else:
		_app._word_jelly.game.retry_stage_finish()


func cancel_start() -> void:
	starting = false
	pending_plan.clear()
	error = ""
	if is_open():
		map.configure(_map_state(), _app.reduced_motion)


func start_failed(message: String) -> void:
	starting = false
	error = message
	if is_open():
		map.configure(_map_state(), _app.reduced_motion)


func _home() -> void:
	if _buying_upgrade:
		return
	if is_instance_valid(rpg_overlay) and rpg_overlay.visible:
		close_rpg()
		return
	if upgrades.visible:
		close_upgrades()
		return
	if starting:
		_app._cancel_vocabulary_round()
		_app.professional.cancel()
		_app._pending_professional_round.clear()
	cancel_start()
	map.close()
	_app._show_mode_menu()


func snapshot() -> Dictionary:
	var state: Dictionary = map.snapshot() if map.visible else {"visible": false}
	state["upgrades"] = upgrades.snapshot()
	state["rpg_overlay"] = rpg_overlay.snapshot() if is_instance_valid(rpg_overlay) else {"visible": false}
	state["settling"] = settling
	state["context"] = context_key
	state["error"] = error
	return state
