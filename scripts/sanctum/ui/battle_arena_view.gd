extends Control
## Upper-Half Slay-the-Spire-2 × Hades II High-Impact Tactical Battle Stage.
## Causal Impact Lock Architecture (Director Review Iter 4):
## - Presentation Shadow State (`_vis_enemy_hp`, `_vis_enemy_ward`, `_vis_hero_hp`, `_vis_hero_ward`,
##   `_wave_snapshot_enemies`): HP bars, Ward halos, Intent pills, and Enemy Death NEVER spoil early at t=0!
##   Every single stat snaps on the EXACT frame the strike connects, followed by a 110ms Street-Fighter /
##   Hades II damage-chunk hold before the golden ghost bar drains!
## - 2-Phase Anticipation -> Contact Choreography:
##   * Hero pulls back (-8px) when channeling a volley, then snaps aggressively forward (+22..28px + tilt)
##     on impact contact.
##   * Enemy Counter-Attacks telegraph with a true 120ms wind-up pullback (+13px right + crimson danger glint)
##     before snapping -28px left into the hero (who gets full knockback tilt + crimson/azure impact!).
## - Priority Local Hit-Stop: heavy/ward-break/finisher/boss-phase2 tiers bypass cooldown so a medium poke
##   can NEVER swallow a killing-blow freeze; hit-stop freezes combat impacts, slashes, stars, rings, and
##   recoil together while the Match-3 board below stays 100% live in real time!
## - Crisp Hades II Hit-Flash: localized radial backlight burst behind struck unit + bright silhouette pop
##   (dark obsidian monsters genuinely flash white-hot instead of muddy grey!).
## - Wave 1 -> Wave 2 transitions play the Wave 1 finisher & death burst cleanly before deploying Wave 2.

signal enemy_targeted(index: int)
signal impact_landed(tier: String, is_enemy_attack: bool, blocked_only: bool, hit_index: int)
signal combat_fx_settled
signal tooltip_requested(title: String, body: String, screen_pos: Vector2)
signal tooltip_cleared

const Catalog = preload("res://scripts/sanctum/core/sanctum_catalog.gd")
const RunState = preload("res://scripts/sanctum/core/run_state.gd")
const Hades = preload("res://scripts/sanctum/ui/hades_theme.gd")

const ICON_SHIELD := preload("res://assets/sanctum/art/icons/icon_shield.webp")
const ICON_SKULL := preload("res://assets/sanctum/art/icons/icon_skull.webp")
const ICON_BOLT := preload("res://assets/sanctum/art/icons/icon_bolt.webp")
const ICON_SWORD := preload("res://assets/sanctum/art/icons/icon_sword.webp")
const ICON_FLAME := preload("res://assets/sanctum/art/icons/icon_flame.webp")
const ICON_ORACLE := preload("res://assets/sanctum/art/icons/icon_oracle.webp")

# Real Production VFX Particle Textures (Toon FX 1.52 + Kenney Smoke Particles — replaces flat circles!)
const VFX_GLOW := preload("res://assets/sanctum/art/vfx/vfx_glow.webp")
const VFX_STAR := preload("res://assets/sanctum/art/vfx/vfx_star.webp")
const VFX_IMPACT := preload("res://assets/sanctum/art/vfx/vfx_impact.webp")
const VFX_BURST := preload("res://assets/sanctum/art/vfx/vfx_burst.webp")
const VFX_FLAME := preload("res://assets/sanctum/art/vfx/vfx_flame.webp")
const VFX_SLASH := preload("res://assets/sanctum/art/vfx/vfx_slash_burst.webp")
const VFX_SMOKE := preload("res://assets/sanctum/art/vfx/vfx_smoke.webp")

const SQUASH_DURATION := 0.24
const DEATH_DISSOLVE_DURATION := 0.32
const WARD_RING_DURATION := 0.40
const VOLLEY_TRAVEL_TIME := 0.20
const HP_CHUNK_HOLD_DURATION := 0.115
const ENEMY_WINDUP_DURATION := 0.125

const TIER_PRIORITY := {
	"light": 1,
	"medium": 2,
	"heavy": 3,
	"ward_break": 4,
	"charge_break": 5,
	"boss_phase2": 4,
	"finisher": 5
}

var run_ref: RunState
var reduced_motion: bool = false
var _board_rect: Rect2 = Rect2()
var _portrait_cache: Dictionary = {}
var _enemy_rects: Array[Rect2] = []
var _hovered_enemy_idx: int = -1
var _floaters: Array[Dictionary] = []        # {pos, vel, text, color, scale, life, max_life, heavy}
var _slash_arcs: Array[Dictionary] = []      # {center, radius, angle, sweep, thickness, color, life, max_life}
var _lightning_bolts: Array[Dictionary] = [] # {points, color, life, max_life, width}
var _meteors: Array[Dictionary] = []         # {p0, p1, color, t, dur, radius}
var _hit_stars: Array[Dictionary] = []       # {pos, max_r, color, life, max_life, rot}
var _impact_rings: Array[Dictionary] = []    # {pos, max_r, color, life, max_life, width}
var _backlights: Array[Dictionary] = []      # {pos, max_r, color, life, max_life}
var _volleys: Array[Dictionary] = []         # {p0, p1, p2, color, t, dur, radius, to_hero, enemy_uid, color_idx}
var _sparks: Array[Dictionary] = []          # {pos, vel, color, length, width, life, max_life, kind}
var _ambient_motes: Array[Dictionary] = []   # Drifting StS2 dungeon embers & sanctuary dust motes
var _pending_impacts: Array[Dictionary] = [] # {delay, kind, payload, idx}
var _banner_text: String = ""
var _banner_life: float = 0.0
var _elapsed: float = 0.0
var _was_busy: bool = false

# Presentation Shadow State (committed on exact impact frame -> ZERO premature spoilers!)
var _vis_hero_hp: int = 80
var _vis_hero_ward: int = 0
var _hero_hp_lag: float = 80.0
var _hero_hp_hold_t: float = 0.0
var _hero_bar_flash_t: float = 0.0

var _vis_enemy_hp: Dictionary = {}           # uid -> int
var _vis_enemy_ward: Dictionary = {}         # uid -> int
var _vis_enemy_steps: Dictionary = {}        # uid -> int (holds countdown until enemy strikes!)
var _vis_enemy_intent_idx: Dictionary = {}   # uid -> int (holds intent label until enemy strikes!)
var _vis_enemy_break_left: Dictionary = {}   # uid -> int (Interruptible Charge Break-Stun bar!)
var _vis_enemy_break_max: Dictionary = {}    # uid -> int (Causal shadow of break_max!)
var _vis_enemy_stunned: Dictionary = {}      # uid -> bool
var _enemy_hp_lag: Dictionary = {}           # uid -> float
var _enemy_hp_hold_t: Dictionary = {}        # uid -> float (115ms Hades II damage-chunk hold!)
var _enemy_bar_flash_t: Dictionary = {}      # uid -> float
var _wave_snapshot_enemies: Array[Dictionary] = [] # Holds Wave 1 enemies while their finisher plays!

# Trial Mode causal damage meter (updates on exact hit contact frame!)
var _vis_trial_total_dmg: int = 0
var _vis_trial_hit_log: Array[Dictionary] = [] # [{amount, source, color, crit}]
var _vis_trial_flash_t: float = 0.0

# Tactile Unit Feel State (every single value decays cleanly back to exact 0.0 rest!)
var _hero_flash: float = 0.0
var _hero_lunge: float = 0.0
var _hero_lunge_vel: float = 0.0
var _hero_squash_t: float = 0.0
var _hero_squash_amp: float = 1.0
var _ward_ring_t: float = 0.0
var _heal_ring_t: float = 0.0
var _hurt_vignette_t: float = 0.0

var _enemy_flash: Dictionary = {}            # uid -> float
var _enemy_windup_glow: Dictionary = {}      # uid -> float (crimson danger glint during wind-up!)
var _enemy_recoil: Dictionary = {}           # uid -> float (+right knockback/pullback, -left lunge)
var _enemy_recoil_vel: Dictionary = {}       # uid -> float
var _enemy_squash_t: Dictionary = {}         # uid -> float
var _enemy_squash_amp: Dictionary = {}       # uid -> float
var _dying_enemies: Dictionary = {}          # uid -> float (remaining death shatter life)

# Priority Local Hit-Stop & Critically-Damped Vertical Micro-Dip (<=2.8px, zero nausea!)
var _arena_hitstop_t: float = 0.0
var _arena_hitstop_cooldown: float = 0.0
var _arena_hitstop_priority: int = 0
var _stage_dip_y: float = 0.0


func _ready() -> void:
	mouse_exited.connect(func() -> void:
		if _hovered_enemy_idx >= 0:
			_hovered_enemy_idx = -1
			tooltip_cleared.emit())


func bind(r: RunState) -> void:
	run_ref = r
	_reset_feel_state()
	_sync_visuals_to_truth()
	queue_redraw()


func _exit_tree() -> void:
	_reset_feel_state()


func _reset_feel_state() -> void:
	_floaters.clear()
	_slash_arcs.clear()
	_lightning_bolts.clear()
	_meteors.clear()
	_hit_stars.clear()
	_impact_rings.clear()
	_backlights.clear()
	_volleys.clear()
	_sparks.clear()
	_pending_impacts.clear()
	_wave_snapshot_enemies.clear()
	_banner_text = ""
	_banner_life = 0.0
	_was_busy = false
	_hovered_enemy_idx = -1
	_init_ambient_motes()
	_hero_flash = 0.0
	_hero_lunge = 0.0
	_hero_lunge_vel = 0.0
	_hero_squash_t = 0.0
	_hero_squash_amp = 1.0
	_hero_hp_hold_t = 0.0
	_hero_bar_flash_t = 0.0
	_ward_ring_t = 0.0
	_heal_ring_t = 0.0
	_hurt_vignette_t = 0.0
	_vis_enemy_hp.clear()
	_vis_enemy_ward.clear()
	_vis_enemy_steps.clear()
	_vis_enemy_intent_idx.clear()
	_vis_enemy_break_left.clear()
	_vis_enemy_break_max.clear()
	_vis_enemy_stunned.clear()
	_enemy_hp_lag.clear()
	_enemy_hp_hold_t.clear()
	_enemy_bar_flash_t.clear()
	_vis_trial_total_dmg = 0
	_vis_trial_hit_log.clear()
	_vis_trial_flash_t = 0.0
	_enemy_flash.clear()
	_enemy_windup_glow.clear()
	_enemy_recoil.clear()
	_enemy_recoil_vel.clear()
	_enemy_squash_t.clear()
	_enemy_squash_amp.clear()
	_dying_enemies.clear()
	_arena_hitstop_t = 0.0
	_arena_hitstop_cooldown = 0.0
	_arena_hitstop_priority = 0
	_stage_dip_y = 0.0


func _sync_visuals_to_truth() -> void:
	if run_ref == null:
		return
	_vis_hero_hp = run_ref.hp
	_vis_hero_ward = run_ref.ward
	_hero_hp_lag = float(run_ref.hp)
	for foe: Dictionary in run_ref.enemies:
		var uid := int(foe.uid)
		_vis_enemy_hp[uid] = int(foe.hp)
		_vis_enemy_ward[uid] = int(foe.ward)
		_vis_enemy_steps[uid] = int(foe.steps_left)
		_vis_enemy_intent_idx[uid] = int(foe.intent_idx)
		_vis_enemy_break_left[uid] = int(foe.get("charge_break_left", 0))
		_vis_enemy_break_max[uid] = int(foe.get("charge_break_max", 0))
		_vis_enemy_stunned[uid] = bool(foe.get("stunned", false))
		_enemy_hp_lag[uid] = float(foe.hp)


func is_playing_combat_fx() -> bool:
	return not _pending_impacts.is_empty() or not _volleys.is_empty() or not _dying_enemies.is_empty() or _arena_hitstop_t > 0.0


func _displayed_enemies() -> Array[Dictionary]:
	if not _wave_snapshot_enemies.is_empty():
		return _wave_snapshot_enemies
	if run_ref != null:
		return run_ref.enemies
	return []


func _vis_hp_for(foe: Dictionary) -> int:
	var uid := int(foe.uid)
	if _vis_enemy_hp.has(uid):
		return int(_vis_enemy_hp[uid])
	return int(foe.hp)


func _vis_ward_for(foe: Dictionary) -> int:
	var uid := int(foe.uid)
	if _vis_enemy_ward.has(uid):
		return int(_vis_enemy_ward[uid])
	return int(foe.ward)


func _tex(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if not _portrait_cache.has(path):
		_portrait_cache[path] = load(path)
	return _portrait_cache[path]


func set_board_rect(r: Rect2) -> void:
	if not _board_rect.is_equal_approx(r):
		_board_rect = r
		queue_redraw()


func _has_board_shoulders() -> bool:
	# Wide/sidebar screens have real left/right floor shoulders flanking the centered 8x8 rune board;
	# tall portrait mobile screens have board spanning full width -> units stand right above the board!
	return _board_rect.size.x > 40.0 and _board_rect.position.x >= 90.0


func _stage_unit_size() -> float:
	if _has_board_shoulders():
		var shoulder_w := minf(_board_rect.position.x, size.x - _board_rect.end.x)
		var avail_above := maxf(80.0, _board_rect.position.y)
		return clampf(minf(avail_above * 0.68, shoulder_w * 0.60), 76.0, 138.0)
	var upper_h := _board_rect.position.y if _board_rect.size.y > 40.0 else (size.y * 0.44)
	var usable_h := maxf(60.0, upper_h - 68.0)
	return clampf(minf(usable_h * 0.78, size.x * 0.24), 68.0, 154.0)


func _ground_line_y() -> float:
	# Raised ground line matching user's yellow line (~45.5% of full viewport, right along the
	# top row of the 8x8 rune board: ~+5% of board height below board top, well in front of the
	# raised ~37.5% wall-floor seam so Hero & Enemies stand solidly grounded on the stone floor!).
	if _has_board_shoulders():
		return clampf(_board_rect.position.y + _board_rect.size.y * 0.055, size.y * 0.36, size.y * 0.47)
	var upper_h := _board_rect.position.y if _board_rect.size.y > 40.0 else (size.y * 0.44)
	return clampf(upper_h - 24.0, 110.0, size.y * 0.48)


func _stage_center_y() -> float:
	# Compensate for ~9% bottom sprite margin so visual feet land directly ON `_ground_line_y()`!
	return _ground_line_y() - _stage_unit_size() * 0.41


func get_fighter_ground_anchors_global() -> Dictionary:
	## Exposes exact global foot coordinates & ground-line Y for real-time 3D stage grounding!
	var usz := _stage_unit_size()
	var gy := _ground_line_y()
	var ha := _hero_anchor()
	var hero_feet := global_position + Vector2(ha.x + (_hero_lunge if not reduced_motion else 0.0), gy)
	var list := _displayed_enemies()
	var enemy_feet := global_position + Vector2(size.x * 0.75, gy)
	if not list.is_empty():
		var ea := _enemy_anchor_by_index(0, list.size())
		var uid := int(list[0].uid)
		var rx := float(_enemy_recoil.get(uid, 0.0)) if not reduced_motion else 0.0
		var esz := usz * (1.08 if str(list[0].tier) == "boss" else (1.02 if str(list[0].tier) == "elite" else 0.92))
		enemy_feet = global_position + Vector2(ea.x + rx, ea.y + esz * 0.41)
	return {
		"hero_feet": hero_feet,
		"enemy_feet": enemy_feet,
		"ground_y": global_position.y + gy
	}


func _hero_anchor() -> Vector2:
	# Left shoulder of the 8x8 Match-3 board — keeps Hero & board inside one natural eye-span!
	var usz := _stage_unit_size()
	var cy := _stage_center_y()
	if _has_board_shoulders():
		# Hug the board's left shoulder tightly (matches user's left yellow box ~37% on desktop; adapts cleanly on sidebar!)
		var hx := clampf(_board_rect.position.x - usz * 0.34, usz * 0.58 + 10.0, _board_rect.position.x + usz * 0.08)
		return Vector2(hx, cy)
	return Vector2(size.x * 0.21, cy)


func _enemy_anchor_by_index(i: int, count: int) -> Vector2:
	# Right shoulder of the 8x8 Match-3 board — cohesive right-side enemy squad standing on the same
	# dungeon ground line so the player sees Board + Hero + Enemies simultaneously without eye jumping!
	var cy := _stage_center_y()
	var usz := _stage_unit_size()
	if _has_board_shoulders():
		var shoulder_right_w := size.x - _board_rect.end.x
		# Front enemy hugs the board's right shoulder cleanly (overlapping slightly behind board corner if desired)
		var front_x := _board_rect.end.x + clampf(usz * 0.28, 22.0, 44.0)
		var right_edge := size.x - maxf(54.0, usz * 0.54)
		if count <= 1:
			var solo_x := clampf(_board_rect.end.x + minf(shoulder_right_w * 0.42, usz * 0.62), front_x, right_edge)
			return Vector2(solo_x, cy)
		var desired_gap := clampf(usz * (1.06 if count == 2 else 0.90), 86.0 if count >= 3 else 104.0, 134.0 if count >= 3 else 148.0)
		var max_span := maxf(76.0, right_edge - front_x)
		var span := minf(desired_gap * float(count - 1), max_span)
		var start_x := clampf(front_x, _board_rect.end.x - usz * 0.06, right_edge - span)
		var ex := start_x + (float(i) / float(count - 1)) * span
		var y_off := (-3.0 if i == 0 else 4.0) if count == 2 else (-5.0 if i == 0 else (5.0 if i == 1 else -1.0))
		return Vector2(ex, cy + y_off)

	# Portrait mobile fallback (board spans full width below): tight right-side squad above board
	var team_center_x := size.x * 0.72
	var half_right_bound := size.x - maxf(68.0, usz * 0.60)
	var min_left_bound := size.x * 0.49
	if count <= 1:
		return Vector2(clampf(team_center_x, min_left_bound, half_right_bound), cy)
	var desired_gap_m := clampf(usz * (1.22 if count == 2 else 1.08), 96.0 if count >= 3 else 112.0, 146.0 if count >= 3 else 166.0)
	var max_span_m := maxf(96.0, half_right_bound - min_left_bound)
	var span_m := minf(desired_gap_m * float(count - 1), max_span_m)
	var start_x_m := clampf(team_center_x - span_m * 0.5, min_left_bound, half_right_bound - span_m)
	var ex_m := start_x_m + (float(i) / float(count - 1)) * span_m
	var y_off_m := (-3.0 if i == 0 else 4.0) if count == 2 else (-5.0 if i == 0 else (6.0 if i == 1 else -1.0))
	return Vector2(ex_m, cy + y_off_m)


func _enemy_center_by_uid(uid: int) -> Vector2:
	var list := _displayed_enemies()
	var count := list.size()
	for i in range(count):
		if int(list[i].uid) == uid:
			if i < _enemy_rects.size():
				return _enemy_rects[i].get_center()
			return _enemy_anchor_by_index(i, count)
	return Vector2(size.x * 0.72, size.y * 0.54)


func _request_hitstop(duration: float, tier: String) -> void:
	if reduced_motion or duration <= 0.0:
		return
	var prio: int = int(TIER_PRIORITY.get(tier, 1))
	if _arena_hitstop_t > 0.0:
		if prio >= _arena_hitstop_priority:
			_arena_hitstop_t = maxf(_arena_hitstop_t, duration)
			_arena_hitstop_priority = prio
		return
	# High-impact tiers (heavy / ward_break / boss_phase2 / finisher) ALWAYS bypass cooldown
	# so a routine medium poke can NEVER swallow a killing-blow or ward-shatter freeze!
	if _arena_hitstop_cooldown > 0.0 and prio < 3:
		return
	_arena_hitstop_t = duration
	_arena_hitstop_priority = prio
	_arena_hitstop_cooldown = duration + 0.11


func spawn_board_volley(color_idx: int, cleared_count: int, board_global_x: float) -> void:
	if run_ref == null or reduced_motion:
		return
	var cidx := clampi(color_idx, 0, Catalog.GEMS.size() - 1)
	var gcol: Color = Catalog.GEMS[cidx].glow
	var local_x := clampf(board_global_x - global_position.x, size.x * 0.12, size.x * 0.88)
	var origin_y := (_board_rect.position.y + _board_rect.size.y * 0.35) if _board_rect.size.y > 40.0 else (size.y - 3.0)
	var origin := Vector2(local_x, origin_y)
	var bolt_count := clampi(cleared_count, 2, 5)

	# Split-bolt routing for polarized 5-gem system:
	# - Azure with lunar_aegis / Gold with blood_chalice: bolt 0 channels into Hero (Ward/Heal),
	#   remaining bolts launch at enemies with Hero pullback anticipation!
	# - Gold without solar_cleaver or blood_chalice / Azure without lunar_aegis:
	#   all bolts channel cleanly into Hero (zero fake-hitting enemies!).
	var has_hero_component := (cidx == Catalog.Gem.AZURE or cidx == Catalog.Gem.GOLD)
	var deals_damage_to_enemy := true
	if cidx == Catalog.Gem.AZURE and run_ref.weapon_level("lunar_aegis") <= 0:
		deals_damage_to_enemy = false
	elif cidx == Catalog.Gem.GOLD and run_ref.weapon_level("solar_cleaver") <= 0 and run_ref.weapon_level("blood_chalice") <= 0:
		deals_damage_to_enemy = false

	var list := _displayed_enemies()
	var living: Array[Dictionary] = []
	for f: Dictionary in list:
		if _vis_hp_for(f) > 0:
			living.append(f)
	if living.is_empty():
		deals_damage_to_enemy = false

	if deals_damage_to_enemy:
		# Phase 1 Hero Anticipation: crisp wind-up pullback before snapping forward on contact!
		_hero_lunge = minf(_hero_lunge, -8.5)
		_hero_lunge_vel = -28.0

	var default_target_uid := -1
	if not list.is_empty():
		var tidx := clampi(run_ref.target_enemy_idx, 0, list.size() - 1)
		default_target_uid = int(list[tidx].uid)
		if _vis_hp_for(list[tidx]) <= 0 and not living.is_empty():
			default_target_uid = int(living[0].uid)

	var is_aoe := (cidx == Catalog.Gem.GOLD or cidx == Catalog.Gem.VIOLET) and living.size() >= 2
	for k in range(bolt_count):
		var bolt_to_hero := (not deals_damage_to_enemy) or (has_hero_component and k == 0)
		var dest := _hero_anchor()
		var target_uid := -1
		if not bolt_to_hero:
			if is_aoe:
				var f: Dictionary = living[k % living.size()]
				target_uid = int(f.uid)
			else:
				target_uid = default_target_uid
			dest = _enemy_center_by_uid(target_uid) + Vector2(randf_range(-12.0, 12.0), randf_range(-14.0, 10.0))
		else:
			dest += Vector2(randf_range(-12.0, 12.0), randf_range(-14.0, 10.0))

		var start := origin + Vector2(randf_range(-20.0, 20.0), randf_range(-3.0, 3.0))
		var mid := start.lerp(dest, 0.45) + Vector2(randf_range(-42.0, 42.0), -randf_range(34.0, 68.0))
		_volleys.append({
			"p0": start,
			"p1": mid,
			"p2": dest,
			"color": gcol,
			"t": -float(k) * 0.018,
			"dur": VOLLEY_TRAVEL_TIME,
			"radius": randf_range(4.6, 6.4),
			"to_hero": bolt_to_hero,
			"enemy_uid": target_uid,
			"color_idx": cidx
		})
	_was_busy = true
	queue_redraw()


func play_combat_report(report: Dictionary, impact_delay: float = VOLLEY_TRAVEL_TIME) -> void:
	if run_ref == null:
		return
	var delay_base := 0.0 if reduced_motion else maxf(0.0, impact_delay)
	var pre_enemies: Array = report.get("pre_enemies", [])
	var wave_spawned := bool(report.get("wave_spawned", false))
	var p2_uid := int(report.get("boss_phase2_uid", -1))
	var hits: Array = report.get("hit_events", [])
	var e_acts: Array = report.get("enemy_actions", [])

	# Hold pre-swap enemy roster snapshot whenever Wave 2 spawns OR Boss Phase 2 summons/replaces a guard!
	var roster_changed := wave_spawned or p2_uid >= 0
	if roster_changed and not reduced_motion and not pre_enemies.is_empty():
		_wave_snapshot_enemies.clear()
		for pe: Dictionary in pre_enemies:
			_wave_snapshot_enemies.append(pe.duplicate())
			var puid := int(pe.uid)
			if not _vis_enemy_hp.has(puid):
				_vis_enemy_hp[puid] = int(pe.hp)
				_vis_enemy_ward[puid] = int(pe.ward)
				_enemy_hp_lag[puid] = float(pe.hp)
			_vis_enemy_steps[puid] = int(pe.steps_left)
			_vis_enemy_intent_idx[puid] = int(pe.intent_idx)
			_vis_enemy_break_left[puid] = int(pe.get("charge_break_left", 0))
			_vis_enemy_break_max[puid] = int(pe.get("charge_break_max", 0))
			_vis_enemy_stunned[puid] = bool(pe.get("stunned", false))
	else:
		for pe: Dictionary in pre_enemies:
			var puid := int(pe.uid)
			if not _vis_enemy_hp.has(puid):
				_vis_enemy_hp[puid] = int(pe.hp)
				_vis_enemy_ward[puid] = int(pe.ward)
				_enemy_hp_lag[puid] = float(pe.hp)
			if not _vis_enemy_steps.has(puid):
				_vis_enemy_steps[puid] = int(pe.steps_left)
				_vis_enemy_intent_idx[puid] = int(pe.intent_idx)
			if not _vis_enemy_break_left.has(puid):
				_vis_enemy_break_left[puid] = int(pe.get("charge_break_left", 0))
				_vis_enemy_break_max[puid] = int(pe.get("charge_break_max", 0))
				_vis_enemy_stunned[puid] = bool(pe.get("stunned", false))
		# Keep attacking enemies visibly locked at pre-swap intent & break bar until their lunge connects!
		for act: Dictionary in e_acts:
			var auid := int(act.enemy_uid)
			if auid < 0:
				continue
			_vis_enemy_steps[auid] = 1
			for pe: Dictionary in pre_enemies:
				if int(pe.uid) == auid:
					_vis_enemy_intent_idx[auid] = int(pe.intent_idx)
					_vis_enemy_break_left[auid] = int(pe.get("charge_break_left", 0))
					_vis_enemy_break_max[auid] = int(pe.get("charge_break_max", 0))
					break
		# Non-attacking enemies sync step, stun recovery, and charge state cleanly!
		for foe: Dictionary in run_ref.enemies:
			var fuid := int(foe.uid)
			var attacking := false
			for act: Dictionary in e_acts:
				if int(act.enemy_uid) == fuid:
					attacking = true
					break
			if not attacking:
				_vis_enemy_steps[fuid] = int(foe.steps_left)
				_vis_enemy_intent_idx[fuid] = int(foe.intent_idx)
				var hit_breaks_foe := false
				for h_chk: Dictionary in hits:
					if int(h_chk.enemy_uid) == fuid and bool(h_chk.get("charge_broken", false)):
						hit_breaks_foe = true
						break
				if not hit_breaks_foe:
					_vis_enemy_stunned[fuid] = bool(foe.get("stunned", false))
					if not _vis_enemy_break_left.has(fuid) or int(_vis_enemy_break_left[fuid]) == 0:
						_vis_enemy_break_left[fuid] = int(foe.get("charge_break_left", 0))
						_vis_enemy_break_max[fuid] = int(foe.get("charge_break_max", 0))

	# Commit Hero Ward / Heal gains using exact pre-enemy-step snapshot (never spoils an in-flight enemy strike!)
	var pre_hero_ward := int(report.get("pre_hero_ward", _vis_hero_ward))
	var hp_before_e := int(report.get("hero_hp_before_enemy", int(report.get("post_hero_hp", run_ref.hp))))
	var ward_before_e := int(report.get("hero_ward_before_enemy", int(report.get("post_hero_ward", run_ref.ward))))
	if delay_base <= 0.001:
		if ward_before_e > _vis_hero_ward and not reduced_motion:
			_ward_ring_t = WARD_RING_DURATION
		_vis_hero_ward = ward_before_e
		_vis_hero_hp = hp_before_e
	else:
		_pending_impacts.append({
			"delay": delay_base,
			"kind": "hero_sync",
			"payload": {"hp": hp_before_e, "ward": ward_before_e, "gained_ward": ward_before_e > pre_hero_ward},
			"idx": 0
		})

	# Schedule staggered hit impacts locked to volley arrival (HP/Ward/Death commit ONLY inside _trigger_hit_impact!)
	var last_hit_t := delay_base
	for idx in range(hits.size()):
		var h: Dictionary = hits[idx]
		var d := delay_base + minf(0.30, float(idx) * 0.055)
		last_hit_t = maxf(last_hit_t, d)
		if d <= 0.001:
			_trigger_hit_impact(h, idx)
		else:
			_pending_impacts.append({"delay": d, "kind": "hit", "payload": h, "idx": idx})

	# Schedule Boss Phase 2 reveal AFTER the blow that pushed Boss <= 50% HP lands!
	if p2_uid >= 0:
		var p2_ward := int(report.get("boss_phase2_ward_after", 0))
		var p2_delay := 0.0 if reduced_motion else (last_hit_t + 0.18)
		if p2_delay <= 0.001:
			_trigger_boss_phase2_fx(p2_uid, p2_ward)
		else:
			_pending_impacts.append({"delay": p2_delay, "kind": "boss_phase2", "payload": {"uid": p2_uid, "ward": p2_ward}, "idx": 0})

	# Schedule Wave 2 entrance AFTER Wave 1's killing blow & shatter finish!
	if wave_spawned:
		var w_delay := 0.0 if reduced_motion else (last_hit_t + DEATH_DISSOLVE_DURATION + 0.06)
		if w_delay <= 0.001:
			_reveal_next_wave()
		else:
			_pending_impacts.append({"delay": w_delay, "kind": "wave_reveal", "payload": {}, "idx": 0})

	# Schedule Enemy Counter-Attacks with a TRUE 125ms anticipation wind-up pullback before contact!
	var enemy_base := (last_hit_t + 0.24) if not hits.is_empty() else (delay_base + 0.12)
	for a_idx in range(e_acts.size()):
		var act: Dictionary = e_acts[a_idx]
		var strike_t := 0.0 if reduced_motion else (enemy_base + float(a_idx) * 0.18)
		if strike_t <= 0.001:
			_trigger_enemy_action(act)
		else:
			if int(act.enemy_uid) >= 0:
				var windup_t := maxf(0.01, strike_t - ENEMY_WINDUP_DURATION)
				_pending_impacts.append({"delay": windup_t, "kind": "enemy_windup", "payload": act, "idx": a_idx})
			_pending_impacts.append({"delay": strike_t, "kind": "enemy_action", "payload": act, "idx": a_idx})

	# Final safety reconciliation when reduced_motion is active
	if reduced_motion:
		_sync_visuals_to_truth()

	var anns: Array = report.get("announcements", [])
	if not anns.is_empty():
		_banner_text = "  •  ".join(anns.slice(0, 2))
		_banner_life = 2.15
	_was_busy = true
	queue_redraw()


func _reveal_next_wave() -> void:
	_wave_snapshot_enemies.clear()
	if run_ref == null:
		return
	for foe: Dictionary in run_ref.enemies:
		var fuid := int(foe.uid)
		_vis_enemy_hp[fuid] = int(foe.hp)
		_vis_enemy_ward[fuid] = int(foe.ward)
		_vis_enemy_steps[fuid] = int(foe.steps_left)
		_vis_enemy_intent_idx[fuid] = int(foe.intent_idx)
		_vis_enemy_break_left[fuid] = int(foe.get("charge_break_left", 0))
		_vis_enemy_break_max[fuid] = int(foe.get("charge_break_max", 0))
		_vis_enemy_stunned[fuid] = bool(foe.get("stunned", false))
		_enemy_hp_lag[fuid] = float(foe.hp)
		if not reduced_motion:
			var fpos := _enemy_center_by_uid(fuid)
			_enemy_recoil[fuid] = 28.0
			_enemy_recoil_vel[fuid] = -120.0
			_impact_rings.append({"pos": fpos, "max_r": 72.0, "color": Hades.CRIMSON, "life": 0.36, "max_life": 0.36, "width": 3.5})


func _classify_hit_tier(h: Dictionary) -> String:
	var amt := int(h.get("amount", 0))
	if bool(h.get("killed", false)):
		return "finisher"
	if bool(h.get("charge_broken", false)):
		return "charge_break"
	if bool(h.get("ward_broken", false)):
		return "ward_break"
	if bool(h.get("crit", false)) or amt >= 34:
		return "heavy"
	if amt >= 14:
		return "medium"
	return "light"


func _trigger_hit_impact(h: Dictionary, idx: int) -> void:
	var uid := int(h.enemy_uid)
	var e_pos := _enemy_center_by_uid(uid)
	var is_crit := bool(h.get("crit", false))
	var is_kill := bool(h.get("killed", false))
	var ward_broken := bool(h.get("ward_broken", false))
	var charge_broken := bool(h.get("charge_broken", false))
	var ward_absorbed := int(h.get("ward_absorbed", 0))
	var amt := int(h.get("amount", 0))
	var col: Color = Color(h.get("color", Hades.CRIMSON))
	var tier := _classify_hit_tier(h)

	# 0. CAUSAL IMPACT LOCK: Commit displayed HP & Ward on THIS EXACT FRAME!
	var prev_vis_hp := int(_vis_enemy_hp.get(uid, int(h.get("hp_before", 0))))
	if not _enemy_hp_lag.has(uid):
		_enemy_hp_lag[uid] = float(prev_vis_hp)
	else:
		_enemy_hp_lag[uid] = maxf(float(_enemy_hp_lag[uid]), float(prev_vis_hp))
	if h.has("hp_after"):
		_vis_enemy_hp[uid] = int(h.hp_after)
	else:
		_vis_enemy_hp[uid] = maxi(0, prev_vis_hp - int(h.get("hp_dmg", amt)))
	if h.has("ward_after"):
		_vis_enemy_ward[uid] = int(h.ward_after)
	else:
		_vis_enemy_ward[uid] = maxi(0, int(_vis_enemy_ward.get(uid, 0)) - ward_absorbed)
	if h.has("charge_break_after"):
		_vis_enemy_break_left[uid] = int(h.charge_break_after)
	if charge_broken:
		_vis_enemy_stunned[uid] = true
		_vis_enemy_steps[uid] = 1
		_vis_enemy_break_left[uid] = 0
		_vis_enemy_break_max[uid] = 0
	_enemy_hp_hold_t[uid] = HP_CHUNK_HOLD_DURATION
	_enemy_bar_flash_t[uid] = 0.14
	if run_ref != null and run_ref.is_trial_mode and amt > 0:
		_vis_trial_total_dmg += amt
		_vis_trial_flash_t = 0.24
		_vis_trial_hit_log.append({
			"amount": amt,
			"source": str(h.get("source", "攻击")),
			"color": col,
			"crit": is_crit
		})
		if _vis_trial_hit_log.size() > 5:
			_vis_trial_hit_log.pop_front()

	# Fire 0ms-synchronized impact audio with hit_index for ascending multi-hit pitch!
	impact_landed.emit(tier, false, ward_absorbed > 0 and int(h.get("hp_dmg", amt)) == 0, idx)

	# Crisp silhouette flash & death shatter strictly gated on `not reduced_motion`!
	if not reduced_motion:
		var flash_dur := 0.155 if tier in ["finisher", "ward_break", "charge_break"] else (0.12 if tier == "heavy" else 0.085)
		_enemy_flash[uid] = maxf(float(_enemy_flash.get(uid, 0.0)), flash_dur)
		if is_kill:
			_dying_enemies[uid] = DEATH_DISSOLVE_DURATION

	if not reduced_motion:
		# 1. Hero explosive forward strike snap!
		var lunge_imp := 26.0 if tier in ["finisher", "heavy"] else 16.0
		_hero_lunge = maxf(_hero_lunge, lunge_imp)
		_hero_lunge_vel = maxf(_hero_lunge_vel, 75.0)

		# 2. Spring-loaded Enemy knockback + tilt + volume-preserving squash
		var kb := 28.0 if tier == "finisher" else (24.0 if tier in ["heavy", "ward_break", "charge_break"] else (15.0 if tier == "medium" else 9.5))
		_enemy_recoil[uid] = maxf(float(_enemy_recoil.get(uid, 0.0)), kb)
		_enemy_recoil_vel[uid] = kb * 5.2
		_enemy_squash_t[uid] = SQUASH_DURATION
		_enemy_squash_amp[uid] = 1.50 if tier in ["finisher", "ward_break", "charge_break"] else (1.25 if tier == "heavy" else 0.92)

		# 3. Priority Local Hit-Stop + Localized Radial Backlight behind struck enemy (no flat border stroke!)
		if tier == "finisher":
			_request_hitstop(0.110, tier)
			_stage_dip_y = maxf(_stage_dip_y, 2.6)
			_backlights.append({"pos": e_pos, "max_r": 96.0, "color": Hades.GOLD, "life": 0.24, "max_life": 0.24})
		elif tier == "charge_break":
			_request_hitstop(0.105, tier)
			_stage_dip_y = maxf(_stage_dip_y, 2.6)
			_backlights.append({"pos": e_pos, "max_r": 102.0, "color": Hades.GOLD, "life": 0.28, "max_life": 0.28})
			_impact_rings.append({"pos": e_pos, "max_r": 110.0, "color": Hades.GOLD, "life": 0.36, "max_life": 0.36, "width": 5.0})
			_spawn_directional_sparks(e_pos, Hades.GOLD, 16, Vector2.ZERO, true, "shard")
		elif tier == "ward_break":
			_request_hitstop(0.085, tier)
			_stage_dip_y = maxf(_stage_dip_y, 2.2)
			_backlights.append({"pos": e_pos, "max_r": 84.0, "color": Hades.AZURE, "life": 0.22, "max_life": 0.22})
		elif tier == "heavy":
			_request_hitstop(0.065, tier)
			_stage_dip_y = maxf(_stage_dip_y, 1.8)
			_backlights.append({"pos": e_pos, "max_r": 74.0, "color": Hades.GOLD if is_crit else col, "life": 0.18, "max_life": 0.18})
		elif tier == "medium":
			_request_hitstop(0.030, tier)
			_backlights.append({"pos": e_pos, "max_r": 54.0, "color": col, "life": 0.14, "max_life": 0.14})

		# 4. Elemental-Distinct Impact Signature VFX!
		var src_txt := str(h.get("source", ""))
		var is_lightning := src_txt.contains("雷") or src_txt.contains("风暴")
		var is_meteor := src_txt.contains("陨") or src_txt.contains("爆破") or src_txt.contains("巨炮") or src_txt.contains("超新星")
		var is_venom := src_txt.contains("毒") or src_txt.contains("瘟疫")
		var slash_col := Hades.GOLD if is_crit else col

		if is_lightning:
			_spawn_lightning_bolt(Vector2(e_pos.x + randf_range(-28, 28), 4.0), e_pos, Hades.VIOLET if not is_crit else Hades.GOLD, 4.4 if tier in ["heavy", "finisher"] else 3.2)
		elif is_meteor:
			_meteors.append({
				"p0": e_pos + Vector2(-78.0, -92.0),
				"p1": e_pos,
				"color": slash_col,
				"t": 0.0,
				"dur": 0.14,
				"radius": 14.0 if tier in ["heavy", "finisher"] else 10.0
			})
			_impact_rings.append({"pos": e_pos, "max_r": 76.0, "color": slash_col, "life": 0.28, "max_life": 0.28, "width": 4.2})
		elif is_venom:
			_impact_rings.append({"pos": e_pos, "max_r": 56.0, "color": Hades.JADE, "life": 0.26, "max_life": 0.26, "width": 3.4})
			_spawn_directional_sparks(e_pos, Hades.JADE, 8, Vector2(0, -0.7), false, "shard")
		else:
			var base_ang := randf_range(-0.95, 0.35) + (0.55 if (idx % 2 == 1) else -0.25)
			var arc_r := 58.0 if tier in ["finisher", "heavy"] else 44.0
			var arc_thick := 13.5 if tier in ["finisher", "heavy"] else 9.0
			_slash_arcs.append({
				"center": e_pos + Vector2(randf_range(-8.0, 8.0), randf_range(-10.0, 6.0)),
				"radius": arc_r,
				"angle": base_ang,
				"sweep": PI * (0.90 if tier in ["finisher", "heavy"] else 0.72),
				"thickness": arc_thick,
				"color": slash_col,
				"life": 0.24 if tier in ["finisher", "heavy"] else 0.19,
				"max_life": 0.24 if tier in ["finisher", "heavy"] else 0.19
			})
			if tier == "finisher" or is_crit:
				_slash_arcs.append({
					"center": e_pos,
					"radius": arc_r * 1.16,
					"angle": base_ang + PI * 0.62,
					"sweep": PI * 0.84,
					"thickness": arc_thick * 0.88,
					"color": Color("#fff7d6"),
					"life": 0.22,
					"max_life": 0.22
				})

		# 5. Crisp 4-point Impact Star Flare + Expanding Shockwave Ring
		_hit_stars.append({
			"pos": e_pos + Vector2(-6.0, randf_range(-10.0, 10.0)),
			"max_r": 48.0 if tier in ["finisher", "ward_break"] else (38.0 if tier == "heavy" else 24.0),
			"color": Hades.AZURE if ward_broken else (Hades.GOLD if is_crit else col),
			"life": 0.18 if tier in ["finisher", "heavy", "ward_break"] else 0.13,
			"max_life": 0.18 if tier in ["finisher", "heavy", "ward_break"] else 0.13,
			"rot": randf_range(0.0, PI * 0.5)
		})
		if tier in ["heavy", "ward_break", "finisher"]:
			_impact_rings.append({
				"pos": e_pos,
				"max_r": 92.0 if tier == "finisher" else 68.0,
				"color": Hades.AZURE if ward_broken else (Hades.GOLD if is_crit else col),
				"life": 0.30,
				"max_life": 0.30,
				"width": 5.2 if tier == "finisher" else 3.8
			})
		if tier == "finisher":
			_impact_rings.append({
				"pos": e_pos,
				"max_r": 122.0,
				"color": Hades.CRIMSON,
				"life": 0.38,
				"max_life": 0.38,
				"width": 4.2
			})

		# 6. Directional Velocity-Aligned Sparks + Explosive Finisher / Ward Shatter Shards
		var spark_n := 18 if tier == "finisher" else (12 if tier in ["heavy", "ward_break"] else (7 if tier == "medium" else 4))
		_spawn_directional_sparks(e_pos, Hades.GOLD if is_crit else col, spark_n, Vector2(1.0, -0.2), tier in ["finisher", "heavy"])
		if ward_broken:
			_spawn_directional_sparks(e_pos, Hades.AZURE, 14, Vector2.ZERO, true, "shard")
		if tier == "finisher":
			_spawn_directional_sparks(e_pos, Hades.CRIMSON, 14, Vector2.ZERO, true, "shard")
			_spawn_directional_sparks(e_pos, Hades.GOLD, 10, Vector2(0.0, -0.6), true, "shard")

	# 7. Centered Overshoot Damage Numbers + Charge-Break / Ward-Break / Kill callouts
	if charge_broken:
		_floaters.append({
			"pos": e_pos + Vector2(0, -52.0),
			"vel": Vector2(0, -64.0),
			"text": "破招眩晕！",
			"color": Hades.GOLD,
			"scale": 1.60,
			"life": 1.15,
			"max_life": 1.15,
			"heavy": true
		})
	elif ward_broken:
		_floaters.append({
			"pos": e_pos + Vector2(0, -44.0),
			"vel": Vector2(0, -58.0),
			"text": "破盾！",
			"color": Hades.AZURE,
			"scale": 1.48,
			"life": 1.05,
			"max_life": 1.05,
			"heavy": true
		})

	var txt := ("暴击 %d！" % amt) if is_crit else (str(amt) if amt > 0 else str(h.source))
	if is_kill:
		txt += " 击杀！"
	var f_scale := 1.58 if is_kill else (1.44 if is_crit else (1.16 if tier == "medium" else 0.96))
	_floaters.append({
		"pos": e_pos + Vector2(randf_range(-16, 16), -20.0 - float(idx % 4) * 16.0),
		"vel": Vector2(randf_range(8.0, 32.0), -74.0 if tier in ["finisher", "heavy"] else -54.0),
		"text": txt,
		"color": Hades.GOLD if (is_crit or is_kill) else col,
		"scale": f_scale,
		"life": 1.02 if tier in ["finisher", "heavy"] else 0.88,
		"max_life": 1.02 if tier in ["finisher", "heavy"] else 0.88,
		"heavy": tier in ["finisher", "heavy", "ward_break"]
	})


func _trigger_boss_phase2_fx(uid: int, ward_after: int) -> void:
	# Release pre-phase2 snapshot NOW so newly summoned Phase 2 guard appears on the exact awakening beat!
	_wave_snapshot_enemies.clear()
	if run_ref != null:
		for foe: Dictionary in run_ref.enemies:
			var fuid := int(foe.uid)
			if not _vis_enemy_hp.has(fuid):
				_vis_enemy_hp[fuid] = int(foe.hp)
				_vis_enemy_ward[fuid] = int(foe.ward)
				_vis_enemy_steps[fuid] = int(foe.steps_left)
				_vis_enemy_intent_idx[fuid] = int(foe.intent_idx)
				_vis_enemy_break_left[fuid] = int(foe.get("charge_break_left", 0))
				_vis_enemy_break_max[fuid] = int(foe.get("charge_break_max", 0))
				_vis_enemy_stunned[fuid] = bool(foe.get("stunned", false))
				_enemy_hp_lag[fuid] = float(foe.hp)
				if not reduced_motion:
					var spos := _enemy_center_by_uid(fuid)
					_impact_rings.append({"pos": spos, "max_r": 68.0, "color": Hades.CRIMSON, "life": 0.34, "max_life": 0.34, "width": 3.5})
	_vis_enemy_ward[uid] = ward_after
	impact_landed.emit("boss_phase2", false, false, 0)
	if reduced_motion:
		return
	var e_pos := _enemy_center_by_uid(uid)
	_request_hitstop(0.100, "boss_phase2")
	_stage_dip_y = maxf(_stage_dip_y, 2.8)
	_backlights.append({"pos": e_pos, "max_r": 115.0, "color": Hades.CRIMSON, "life": 0.34, "max_life": 0.34})
	_enemy_flash[uid] = 0.18
	_enemy_squash_t[uid] = SQUASH_DURATION
	_enemy_squash_amp[uid] = 1.40
	_impact_rings.append({"pos": e_pos, "max_r": 128.0, "color": Hades.CRIMSON, "life": 0.42, "max_life": 0.42, "width": 5.0})
	_impact_rings.append({"pos": e_pos, "max_r": 92.0, "color": Hades.GOLD, "life": 0.34, "max_life": 0.34, "width": 3.5})
	_spawn_directional_sparks(e_pos, Hades.GOLD, 16, Vector2.ZERO, true, "shard")
	_floaters.append({
		"pos": e_pos + Vector2(0, -48.0),
		"vel": Vector2(0, -46.0),
		"text": "二阶段觉醒！",
		"color": Hades.GOLD,
		"scale": 1.52,
		"life": 1.25,
		"max_life": 1.25,
		"heavy": true
	})


func _trigger_enemy_windup(act: Dictionary) -> void:
	var uid := int(act.enemy_uid)
	if reduced_motion or uid < 0:
		return
	var e_pos := _enemy_center_by_uid(uid)
	# Crisp 125ms anticipation pullback (+13px right) + crimson telegraph glint!
	_enemy_recoil[uid] = 13.5
	_enemy_recoil_vel[uid] = 35.0
	_enemy_windup_glow[uid] = ENEMY_WINDUP_DURATION + 0.04
	_hit_stars.append({
		"pos": e_pos + Vector2(-12.0, -14.0),
		"max_r": 22.0,
		"color": Hades.CRIMSON,
		"life": 0.12,
		"max_life": 0.12,
		"rot": 0.25
	})


func _trigger_enemy_action(act: Dictionary) -> void:
	var uid := int(act.enemy_uid)
	var hero_center := _hero_anchor()
	var ep := _enemy_center_by_uid(uid) if uid >= 0 else Vector2(hero_center.x, size.y - 6.0)
	var blocked := int(act.get("blocked", 0))
	var hp_dmg := int(act.get("hp_dmg", 0))
	var blocked_only := blocked > 0 and hp_dmg == 0
	var itype := str(act.get("type", "attack"))
	var is_doom := (itype == "doom_bomb" or uid < 0)
	var is_charge_nuke := (itype == "charge_attack")
	var is_strike := is_doom or (itype in ["attack", "charge_attack", "multi_attack", "ward_attack"])

	# Commit Hero HP & Ward drop + Enemy self-ward & next intent/charge state on THIS EXACT CONTACT FRAME!
	var prev_hhp := _vis_hero_hp
	if act.has("hero_hp_after"):
		_vis_hero_hp = int(act.hero_hp_after)
	else:
		_vis_hero_hp = maxi(0, _vis_hero_hp - hp_dmg)
	if act.has("hero_ward_after"):
		_vis_hero_ward = int(act.hero_ward_after)
	else:
		_vis_hero_ward = maxi(0, _vis_hero_ward - blocked)
	if uid >= 0:
		if act.has("enemy_ward_after"):
			_vis_enemy_ward[uid] = int(act.enemy_ward_after)
		if act.has("next_intent_idx"):
			_vis_enemy_intent_idx[uid] = int(act.next_intent_idx)
		if act.has("next_steps_left"):
			_vis_enemy_steps[uid] = int(act.next_steps_left)
		if act.has("next_charge_break_left"):
			_vis_enemy_break_left[uid] = int(act.next_charge_break_left)
		if act.has("next_charge_break_max"):
			_vis_enemy_break_max[uid] = int(act.next_charge_break_max)
	if _vis_hero_hp < prev_hhp:
		_hero_hp_lag = maxf(_hero_hp_lag, float(prev_hhp))
		_hero_hp_hold_t = HP_CHUNK_HOLD_DURATION
		_hero_bar_flash_t = 0.18 if is_charge_nuke else 0.16

	if is_strike:
		var atk_tier := "finisher" if (is_charge_nuke and hp_dmg >= 25) else ("heavy" if (hp_dmg >= 14 or is_charge_nuke or is_doom) else "medium")
		impact_landed.emit(atk_tier, true, blocked_only, 0)

	if not reduced_motion:
		_hero_flash = 0.20 if (is_charge_nuke and hp_dmg > 0) else (0.16 if hp_dmg > 0 else 0.08)
		if uid >= 0:
			_enemy_recoil[uid] = -34.0 if is_charge_nuke else -28.0
			_enemy_recoil_vel[uid] = -140.0 if is_charge_nuke else -115.0
		if is_strike:
			_hero_lunge = -24.0 if (is_charge_nuke and hp_dmg > 0) else (-18.0 if hp_dmg > 0 else -9.0)
			_hero_lunge_vel = -85.0 if is_charge_nuke else -65.0
			_hero_squash_t = SQUASH_DURATION
			_hero_squash_amp = 1.48 if is_charge_nuke else (1.32 if hp_dmg >= 14 else 0.94)
			if is_charge_nuke:
				_request_hitstop(0.095, "heavy")
				_stage_dip_y = maxf(_stage_dip_y, 2.8)
				_impact_rings.append({"pos": hero_center, "max_r": 110.0, "color": Hades.CRIMSON, "life": 0.36, "max_life": 0.36, "width": 5.0})
			elif hp_dmg >= 14 or is_doom:
				_request_hitstop(0.062, "heavy")
				_stage_dip_y = maxf(_stage_dip_y, 2.2)
			if is_doom:
				_impact_rings.append({"pos": hero_center, "max_r": 84.0, "color": Hades.CRIMSON, "life": 0.32, "max_life": 0.32, "width": 4.4})
			if hp_dmg > 0:
				_hurt_vignette_t = 0.34 if is_charge_nuke else 0.28
			_backlights.append({"pos": hero_center, "max_r": 76.0, "color": Hades.AZURE if blocked_only else Hades.CRIMSON, "life": 0.20, "max_life": 0.20})
			if blocked > 0:
				_ward_ring_t = WARD_RING_DURATION
				_impact_rings.append({"pos": hero_center, "max_r": 68.0, "color": Hades.AZURE, "life": 0.28, "max_life": 0.28, "width": 4.2})
			_slash_arcs.append({
				"center": hero_center,
				"radius": 50.0,
				"angle": PI * 0.72,
				"sweep": PI * 0.80,
				"thickness": 11.5 if hp_dmg > 0 else 7.5,
				"color": Hades.AZURE if blocked_only else Hades.CRIMSON,
				"life": 0.24,
				"max_life": 0.24
			})
			_hit_stars.append({
				"pos": hero_center + Vector2(10.0, 0.0),
				"max_r": 36.0,
				"color": Hades.AZURE if blocked_only else Hades.CRIMSON,
				"life": 0.16,
				"max_life": 0.16,
				"rot": 0.3
			})
			_spawn_directional_sparks(hero_center, Hades.AZURE if blocked_only else Hades.CRIMSON, 11, Vector2(-1.0, -0.2), hp_dmg >= 14, "shard" if blocked_only else "streak")
		else:
			_impact_rings.append({"pos": ep, "max_r": 68.0, "color": Hades.VIOLET, "life": 0.32, "max_life": 0.32, "width": 3.5})

	var f_txt := ("格挡 %d" % blocked) if blocked_only else (("%s (-%d)" % [str(act.label), hp_dmg]) if hp_dmg > 0 else str(act.label))
	_floaters.append({
		"pos": hero_center + Vector2(0, -34.0),
		"vel": Vector2(-10.0, -54.0),
		"text": f_txt,
		"color": Hades.AZURE if blocked_only else Hades.CRIMSON,
		"scale": 1.26 if hp_dmg >= 14 else 1.12,
		"life": 1.0,
		"max_life": 1.0,
		"heavy": hp_dmg >= 14
	})

	# Fire Thorns / Eclipse Bastion reflected hits AFTER enemy contact (true causal order!)
	var thorns_list: Array = act.get("thorns_hits", [])
	for t_idx in range(thorns_list.size()):
		var th: Dictionary = thorns_list[t_idx]
		if reduced_motion:
			_trigger_hit_impact(th, t_idx)
		else:
			_pending_impacts.append({"delay": 0.045 + float(t_idx) * 0.04, "kind": "hit", "payload": th, "idx": t_idx})


func _spawn_lightning_bolt(from_pt: Vector2, to_pt: Vector2, col: Color, width: float) -> void:
	var pts := PackedVector2Array([from_pt])
	var segs := 6
	for s in range(1, segs):
		var u := float(s) / float(segs)
		var base := from_pt.lerp(to_pt, u)
		pts.append(base + Vector2(randf_range(-18.0, 18.0), randf_range(-6.0, 6.0)))
	pts.append(to_pt)
	_lightning_bolts.append({"points": pts, "color": col, "life": 0.24, "max_life": 0.24, "width": width})


func _spawn_directional_sparks(center: Vector2, col: Color, count: int, bias_dir: Vector2, heavy: bool, kind: String = "streak") -> void:
	var base_ang := bias_dir.angle() if bias_dir.length_squared() > 0.01 else 0.0
	var spread := 1.15 if bias_dir.length_squared() > 0.2 else TAU
	for k in range(count):
		var ang := base_ang + randf_range(-spread, spread) if spread < PI else (TAU * float(k) / float(maxi(1, count)) + randf_range(-0.3, 0.3))
		var spd := randf_range(140.0, 330.0 if heavy else 240.0)
		_sparks.append({
			"pos": center + Vector2(randf_range(-6, 6), randf_range(-6, 6)),
			"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0, -30.0),
			"color": Color.WHITE if (k % 4 == 0) else col,
			"length": randf_range(9.0, 19.0 if heavy else 13.5),
			"width": randf_range(2.2, 3.8 if heavy else 3.0),
			"life": randf_range(0.20, 0.38),
			"max_life": 0.38,
			"kind": kind
		})


func _process(delta: float) -> void:
	var dt := minf(delta, 0.10)

	# Local real-time hit-stop: holds the ENTIRE combat timeline (staggered hits, slashes,
	# shockwave rings, recoil, flash) in crisp pose while the Match-3 board stays 100% live!
	var sim_dt := dt
	if _arena_hitstop_cooldown > 0.0:
		_arena_hitstop_cooldown = maxf(0.0, _arena_hitstop_cooldown - dt)
	if _arena_hitstop_t > 0.0:
		_arena_hitstop_t = maxf(0.0, _arena_hitstop_t - dt)
		sim_dt = dt * 0.06
		if _arena_hitstop_t <= 0.0:
			_arena_hitstop_priority = 0

	_elapsed += sim_dt

	# Dispatch staggered combat impacts on sim_dt so hits NEVER pile up inside a freeze frame!
	for i in range(_pending_impacts.size() - 1, -1, -1):
		_pending_impacts[i].delay = float(_pending_impacts[i].delay) - sim_dt
		if float(_pending_impacts[i].delay) <= 0.0:
			var item: Dictionary = _pending_impacts[i]
			_pending_impacts.remove_at(i)
			var k := str(item.kind)
			if k == "hit":
				_trigger_hit_impact(item.payload, int(item.idx))
			elif k == "boss_phase2":
				_trigger_boss_phase2_fx(int(item.payload.uid), int(item.payload.ward))
			elif k == "wave_reveal":
				_reveal_next_wave()
			elif k == "enemy_windup":
				_trigger_enemy_windup(item.payload)
			elif k == "hero_sync":
				# Guard against concurrent swap clobbering an earlier pending enemy strike on the Hero!
				var has_pending_enemy_hit := false
				for pi: Dictionary in _pending_impacts:
					if str(pi.kind) == "enemy_action":
						has_pending_enemy_hit = true
						break
				if bool(item.payload.get("gained_ward", false)) and not reduced_motion:
					_ward_ring_t = WARD_RING_DURATION
				if not has_pending_enemy_hit:
					_vis_hero_ward = int(item.payload.ward)
					_vis_hero_hp = int(item.payload.hp)
				else:
					_vis_hero_ward = maxi(_vis_hero_ward, int(item.payload.ward))
			else:
				_trigger_enemy_action(item.payload)

	# Critically-damped stage vertical micro-dip & hurt edge decay (real time, never stuck!)
	if _stage_dip_y > 0.01:
		_stage_dip_y = move_toward(_stage_dip_y, 0.0, dt * 20.0)
	else:
		_stage_dip_y = 0.0
	if _hurt_vignette_t > 0.0:
		_hurt_vignette_t = maxf(0.0, _hurt_vignette_t - dt)
	if _hero_bar_flash_t > 0.0:
		_hero_bar_flash_t = maxf(0.0, _hero_bar_flash_t - dt)
	if _vis_trial_flash_t > 0.0:
		_vis_trial_flash_t = maxf(0.0, _vis_trial_flash_t - dt)

	# Hero spring-damped lunge & feel decay (snaps cleanly to exact rest 0.0!)
	if _hero_flash > 0.0:
		_hero_flash = maxf(0.0, _hero_flash - sim_dt)
	if absf(_hero_lunge) > 0.08 or absf(_hero_lunge_vel) > 0.5:
		var acc := -185.0 * _hero_lunge - 27.5 * _hero_lunge_vel
		_hero_lunge_vel += acc * sim_dt
		_hero_lunge += _hero_lunge_vel * sim_dt
		if absf(_hero_lunge) < 0.15 and absf(_hero_lunge_vel) < 1.5:
			_hero_lunge = 0.0
			_hero_lunge_vel = 0.0
	else:
		_hero_lunge = 0.0
		_hero_lunge_vel = 0.0
	if _hero_squash_t > 0.0:
		_hero_squash_t = maxf(0.0, _hero_squash_t - sim_dt)
	if _ward_ring_t > 0.0:
		_ward_ring_t = maxf(0.0, _ward_ring_t - dt)
	if _heal_ring_t > 0.0:
		_heal_ring_t = maxf(0.0, _heal_ring_t - dt)

	# Hades II Damage-Chunk Ghost-Bar Hold (115ms freeze) -> Smooth Drain!
	if _hero_hp_hold_t > 0.0:
		_hero_hp_hold_t = maxf(0.0, _hero_hp_hold_t - dt)
	elif _hero_hp_lag > float(_vis_hero_hp):
		_hero_hp_lag = maxf(float(_vis_hero_hp), _hero_hp_lag - maxf(26.0, (_hero_hp_lag - float(_vis_hero_hp)) * 5.2) * dt)
	else:
		_hero_hp_lag = float(_vis_hero_hp)

	for uid in _vis_enemy_hp.keys():
		var thp := float(_vis_enemy_hp[uid])
		var hold := float(_enemy_hp_hold_t.get(uid, 0.0))
		if hold > 0.0:
			_enemy_hp_hold_t[uid] = maxf(0.0, hold - dt)
			continue
		var cur := float(_enemy_hp_lag.get(uid, thp))
		if cur > thp:
			_enemy_hp_lag[uid] = maxf(thp, cur - maxf(34.0, (cur - thp) * 5.4) * dt)
		else:
			_enemy_hp_lag[uid] = thp

	for uid in _enemy_bar_flash_t.keys():
		var rem := float(_enemy_bar_flash_t[uid]) - dt
		if rem <= 0.0:
			_enemy_bar_flash_t.erase(uid)
		else:
			_enemy_bar_flash_t[uid] = rem

	# Enemy recoil / windup / squash / flash / death shatter decay (all snap to exact zero!)
	for uid in _enemy_flash.keys():
		var rem := float(_enemy_flash[uid]) - sim_dt
		if rem <= 0.0:
			_enemy_flash.erase(uid)
		else:
			_enemy_flash[uid] = rem
	for uid in _enemy_windup_glow.keys():
		var rem := float(_enemy_windup_glow[uid]) - sim_dt
		if rem <= 0.0:
			_enemy_windup_glow.erase(uid)
		else:
			_enemy_windup_glow[uid] = rem
	for uid in _enemy_recoil.keys():
		var pos_r := float(_enemy_recoil[uid])
		var vel_r := float(_enemy_recoil_vel.get(uid, 0.0))
		var acc_r := -175.0 * pos_r - 26.5 * vel_r
		vel_r += acc_r * sim_dt
		pos_r += vel_r * sim_dt
		if absf(pos_r) < 0.18 and absf(vel_r) < 1.8:
			_enemy_recoil.erase(uid)
			_enemy_recoil_vel.erase(uid)
		else:
			_enemy_recoil[uid] = pos_r
			_enemy_recoil_vel[uid] = vel_r
	for uid in _enemy_squash_t.keys():
		var rem := float(_enemy_squash_t[uid]) - sim_dt
		if rem <= 0.0:
			_enemy_squash_t.erase(uid)
			_enemy_squash_amp.erase(uid)
		else:
			_enemy_squash_t[uid] = rem
	for uid in _dying_enemies.keys():
		var rem := float(_dying_enemies[uid]) - sim_dt
		if rem <= 0.0:
			_dying_enemies.erase(uid)
		else:
			_dying_enemies[uid] = rem

	if _banner_life > 0.0:
		_banner_life = maxf(0.0, _banner_life - dt)

	# Drift subtle StS2 torchlight embers & dust motes across the dungeon stage
	if not reduced_motion:
		if _ambient_motes.is_empty():
			_init_ambient_motes()
		for m: Dictionary in _ambient_motes:
			m.u = fposmod(float(m.u) + float(m.vx) * dt, 1.0)
			m.v = float(m.v) + float(m.vy) * dt
			if float(m.v) < -0.04:
				m.v = 1.04

	# Advance curved rune volleys (pure visual delivery conduits — zero fake side-effect twitches!)
	for i in range(_volleys.size() - 1, -1, -1):
		var v: Dictionary = _volleys[i]
		v.t = float(v.t) + sim_dt
		var dur := maxf(0.05, float(v.dur))
		if float(v.t) >= dur:
			if bool(v.to_hero):
				var dest := Vector2(v.p2)
				var col: Color = v.color
				_spawn_directional_sparks(dest, col, 4, Vector2(0, -0.8), false)
				if int(v.color_idx) == Catalog.Gem.AZURE:
					_ward_ring_t = WARD_RING_DURATION
				elif int(v.color_idx) == Catalog.Gem.GOLD:
					_heal_ring_t = WARD_RING_DURATION
			_volleys.remove_at(i)

	for i in range(_slash_arcs.size() - 1, -1, -1):
		_slash_arcs[i].life = float(_slash_arcs[i].life) - sim_dt
		if float(_slash_arcs[i].life) <= 0.0:
			_slash_arcs.remove_at(i)

	for i in range(_lightning_bolts.size() - 1, -1, -1):
		_lightning_bolts[i].life = float(_lightning_bolts[i].life) - sim_dt
		if float(_lightning_bolts[i].life) <= 0.0:
			_lightning_bolts.remove_at(i)

	for i in range(_meteors.size() - 1, -1, -1):
		_meteors[i].t = float(_meteors[i].t) + sim_dt
		if float(_meteors[i].t) >= float(_meteors[i].dur):
			_meteors.remove_at(i)

	for i in range(_hit_stars.size() - 1, -1, -1):
		_hit_stars[i].life = float(_hit_stars[i].life) - sim_dt
		if float(_hit_stars[i].life) <= 0.0:
			_hit_stars.remove_at(i)

	for i in range(_impact_rings.size() - 1, -1, -1):
		_impact_rings[i].life = float(_impact_rings[i].life) - sim_dt
		if float(_impact_rings[i].life) <= 0.0:
			_impact_rings.remove_at(i)

	for i in range(_backlights.size() - 1, -1, -1):
		_backlights[i].life = float(_backlights[i].life) - sim_dt
		if float(_backlights[i].life) <= 0.0:
			_backlights.remove_at(i)

	for i in range(_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _sparks[i]
		sp.life = float(sp.life) - sim_dt
		if float(sp.life) <= 0.0:
			_sparks.remove_at(i)
			continue
		var vel := Vector2(sp.vel)
		vel.y += 320.0 * sim_dt
		vel *= (1.0 - minf(0.9, sim_dt * 4.2))
		sp.vel = vel
		sp.pos = Vector2(sp.pos) + vel * sim_dt

	for i in range(_floaters.size() - 1, -1, -1):
		var fl: Dictionary = _floaters[i]
		fl.life = float(fl.life) - dt
		if float(fl.life) <= 0.0:
			_floaters.remove_at(i)
			continue
		var fv := Vector2(fl.vel)
		fv *= (1.0 - minf(0.9, dt * 2.8))
		fl.vel = fv
		fl.pos = Vector2(fl.pos) + fv * dt

	# Notify controller as soon as all combat impacts & death shatters finish!
	if _was_busy and not is_playing_combat_fx():
		_was_busy = false
		_sync_visuals_to_truth()
		combat_fx_settled.emit()

	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if run_ref == null or not _wave_snapshot_enemies.is_empty():
		return
	if event is InputEventMouseMotion:
		var found := -1
		for i in range(_enemy_rects.size()):
			var hit_r := _enemy_rects[i].grow(14.0)
			if hit_r.has_point(event.position) and i < run_ref.enemies.size() and int(run_ref.enemies[i].hp) > 0:
				found = i
				break
		if found != _hovered_enemy_idx:
			_hovered_enemy_idx = found
			if found >= 0:
				var f: Dictionary = run_ref.enemies[found]
				var uid := int(f.uid)
				var pat: Array = f.pattern
				var vis_iidx := int(_vis_enemy_intent_idx.get(uid, int(f.intent_idx)))
				var intent: Dictionary = pat[vis_iidx % pat.size()]
				var vis_steps := int(_vis_enemy_steps.get(uid, int(f.steps_left)))
				var t_name := str(f.get("trait_name", ""))
				var t_desc := str(f.get("trait_desc", ""))
				var title := t_name if not t_name.is_empty() else "敌方意图"
				var body := t_desc if bool(f.get("immortal", false)) else ("下一行动：%s（%d 步后）\n%s" % [str(intent.label), vis_steps, t_desc])
				tooltip_requested.emit(title, body, get_global_rect().position + event.position)
			else:
				tooltip_cleared.emit()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		for i in range(_enemy_rects.size()):
			if _enemy_rects[i].has_point(event.position) and i < run_ref.enemies.size() and int(run_ref.enemies[i].hp) > 0:
				run_ref.target_enemy_idx = i
				enemy_targeted.emit(i)
				queue_redraw()
				accept_event()
				return


func _init_ambient_motes() -> void:
	_ambient_motes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026 + (run_ref.act_index * 97 if run_ref != null else 0)
	for _i in range(22):
		_ambient_motes.append({
			"u": rng.randf(),
			"v": rng.randf(),
			"vx": rng.randf_range(-0.012, 0.018),
			"vy": rng.randf_range(-0.036, -0.012),
			"rad": rng.randf_range(1.2, 2.8),
			"phase": rng.randf() * TAU,
			"warm": rng.randf() < 0.72
		})


func _draw_ground_ellipse(center: Vector2, rx: float, ry: float, col: Color) -> void:
	if rx < 1.5 or ry < 1.0:
		return
	var segs := 24
	var cols3 := PackedColorArray([col, col, col])
	for k in range(segs):
		var a0 := float(k) * (TAU / float(segs))
		var a1 := float(k + 1) * (TAU / float(segs))
		draw_primitive(PackedVector2Array([center, center + Vector2(cos(a0) * rx, sin(a0) * ry), center + Vector2(cos(a1) * rx, sin(a1) * ry)]), cols3, PackedVector2Array())


func _draw_texture_cover(tex: Texture2D, dest: Rect2, v_anchor: float = 0.58, tint: Color = Color.WHITE) -> void:
	## Aspect-preserving cover crop so 16:9 Blender 3D dungeon dioramas NEVER stretch horizontally!
	var tsz := tex.get_size()
	if tsz.x <= 1.0 or tsz.y <= 1.0 or dest.size.x <= 1.0 or dest.size.y <= 1.0:
		return
	var src_aspect := tsz.x / tsz.y
	var dst_aspect := dest.size.x / dest.size.y
	var src_r := Rect2(Vector2.ZERO, tsz)
	if dst_aspect > src_aspect:
		var crop_h := tsz.x / dst_aspect
		src_r = Rect2(0.0, (tsz.y - crop_h) * clampf(v_anchor, 0.0, 1.0), tsz.x, crop_h)
	else:
		var crop_w := tsz.y * dst_aspect
		src_r = Rect2((tsz.x - crop_w) * 0.5, 0.0, crop_w, tsz.y)
	draw_texture_rect_region(tex, dest, src_r, tint)


func _draw_target_ellipse(center: Vector2, rx: float, ry: float, col: Color, width: float) -> void:
	var pts := PackedVector2Array()
	var segs := 28
	for k in range(segs + 1):
		var a := float(k) * (TAU / float(segs))
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, col, width, true)


func _intent_icon_for(itype: String) -> Texture2D:
	if itype in ["attack", "multi_attack"]:
		return ICON_SWORD
	if itype == "charge_attack":
		return ICON_FLAME
	if itype == "ward_attack":
		return ICON_SHIELD
	if itype == "beam_row":
		return ICON_FLAME
	if itype == "devour_gem":
		return ICON_SKULL
	if itype in ["curse_board", "lock_board"]:
		return ICON_ORACLE
	return ICON_SKULL


func _ease_out_cubic(t: float) -> float:
	var u := 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - u * u * u


func _ease_out_back(t: float) -> float:
	var x := clampf(t, 0.0, 1.0) - 1.0
	return 1.0 + 2.70158 * x * x * x + 1.70158 * x * x


func _bezier2(p0: Vector2, p1: Vector2, p2: Vector2, u: float) -> Vector2:
	var inv := 1.0 - u
	return inv * inv * p0 + 2.0 * inv * u * p1 + u * u * p2


func _squash_scale(rem_t: float, amp_mult: float = 1.0) -> Vector2:
	if rem_t <= 0.0 or reduced_motion:
		return Vector2.ONE
	var prog := 1.0 - clampf(rem_t / SQUASH_DURATION, 0.0, 1.0)
	var amp := sin(prog * PI) * (1.0 - prog * 0.42) * amp_mult
	return Vector2(maxf(0.66, 1.0 - 0.18 * amp), minf(1.38, 1.0 + 0.18 * amp))


func _draw_tapered_crescent(sl: Dictionary, dip: Vector2) -> void:
	## Draw a smooth, razor-tapered crescent slash using strictly CONVEX quads/triangles!
	## Never relies on ear-clipping triangulation of a thin concave crescent -> ZERO triangulation errors guaranteed!
	var a := clampf(float(sl.life) / maxf(0.01, float(sl.max_life)), 0.0, 1.0)
	var thick := float(sl.thickness) * a
	if a < 0.04 or thick < 0.8:
		return
	var prog := 1.0 - a
	var center := Vector2(sl.center) + dip
	var rad := float(sl.radius) * lerpf(0.86, 1.18, _ease_out_cubic(prog))
	if rad < 4.0:
		return
	var start_a := float(sl.angle) - float(sl.sweep) * 0.5 + prog * 0.22
	var sweep := float(sl.sweep) * (0.65 + 0.35 * sin(minf(1.0, prog * 2.2) * PI * 0.5))
	var col: Color = sl.color
	var steps := 14
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in range(steps + 1):
		var u := float(i) / float(steps)
		var ang := start_a + sweep * u
		var w := 0.0 if (i == 0 or i == steps) else maxf(0.7, thick * sin(u * PI))
		var dir := Vector2(cos(ang), sin(ang))
		outer.append(center + dir * (rad + w * 0.65))
		inner.append(center + dir * (rad - w * 0.45))
	_draw_crescent_strip(outer, inner, Color(col.r, col.g, col.b, a * 0.92))
	if thick * 0.44 >= 0.7:
		var c_out := PackedVector2Array()
		var c_in := PackedVector2Array()
		for i in range(steps + 1):
			var u := float(i) / float(steps)
			var ang := start_a + sweep * u
			var w := 0.0 if (i == 0 or i == steps) else maxf(0.5, thick * 0.44 * sin(u * PI))
			var dir := Vector2(cos(ang), sin(ang))
			c_out.append(center + dir * (rad + w * 0.5))
			c_in.append(center + dir * (rad - w * 0.3))
		_draw_crescent_strip(c_out, c_in, Color(1.0, 0.99, 0.95, a * 0.96))


func _draw_crescent_strip(outer: PackedVector2Array, inner: PackedVector2Array, col: Color) -> void:
	## Draw crescent using draw_primitive (exact triangle fan/strip — NEVER invokes Godot's ear-clipping triangulator!)
	var n := outer.size() - 1
	if n < 2:
		return
	var cols3 := PackedColorArray([col, col, col])
	for i in range(n):
		if i == 0:
			draw_primitive(PackedVector2Array([outer[0], outer[1], inner[1]]), cols3, PackedVector2Array())
		elif i == n - 1:
			draw_primitive(PackedVector2Array([outer[i], outer[i + 1], inner[i]]), cols3, PackedVector2Array())
		else:
			draw_primitive(PackedVector2Array([outer[i], outer[i + 1], inner[i + 1]]), cols3, PackedVector2Array())
			draw_primitive(PackedVector2Array([outer[i], inner[i + 1], inner[i]]), cols3, PackedVector2Array())


func _draw_impact_star(st: Dictionary, dip: Vector2) -> void:
	## Draw 4-point impact flare via draw_primitive triangles (ZERO triangulation errors ever possible!)
	var a := clampf(float(st.life) / maxf(0.01, float(st.max_life)), 0.0, 1.0)
	if a < 0.05:
		return
	var u := 1.0 - a
	var pos := Vector2(st.pos) + dip
	var ray := float(st.max_r) * lerpf(0.35, 1.15, _ease_out_cubic(u))
	if ray < 3.0:
		return
	var arm := maxf(1.5, ray * 0.16 * a)
	var rot := float(st.rot)
	var col: Color = st.color
	var outer_c := Color(col.r, col.g, col.b, a * 0.85)
	var cols_o := PackedColorArray([outer_c, outer_c, outer_c])
	for k in range(8):
		var a0 := rot + float(k) * (PI * 0.25)
		var a1 := rot + float(k + 1) * (PI * 0.25)
		var r0 := ray if (k % 2 == 0) else arm
		var r1 := ray if ((k + 1) % 2 == 0) else arm
		draw_primitive(PackedVector2Array([pos, pos + Vector2(cos(a0), sin(a0)) * r0, pos + Vector2(cos(a1), sin(a1)) * r1]), cols_o, PackedVector2Array())
	var core_ray := ray * 0.65
	var core_arm := maxf(1.1, arm * 0.7)
	var core_c := Color(1.0, 0.99, 0.94, a)
	var cols_c := PackedColorArray([core_c, core_c, core_c])
	for k in range(8):
		var a0 := rot + float(k) * (PI * 0.25)
		var a1 := rot + float(k + 1) * (PI * 0.25)
		var r0 := core_ray if (k % 2 == 0) else core_arm
		var r1 := core_ray if ((k + 1) % 2 == 0) else core_arm
		draw_primitive(PackedVector2Array([pos, pos + Vector2(cos(a0), sin(a0)) * r0, pos + Vector2(cos(a1), sin(a1)) * r1]), cols_c, PackedVector2Array())


func _draw() -> void:
	if run_ref == null:
		return
	var rect := Rect2(Vector2.ZERO, size)
	var dip := Vector2(0.0, _stage_dip_y if not reduced_motion else 0.0)

	# Full-screen dungeon backdrop is now rendered continuously behind the entire combat screen by SanctumGame;
	# ArenaView stays transparent over it so the room never cuts off horizontally between Arena & Board!

	# Subtle full-height atmospheric dungeon embers drifting across the upper arena
	if not reduced_motion:
		var act_mote_col := Color("#f5b95b") if run_ref.act_index == 1 else (Color("#6ee7b7") if run_ref.act_index == 2 else Color("#f49a4c"))
		for m: Dictionary in _ambient_motes:
			var mp := Vector2(float(m.u) * size.x, float(m.v) * size.y)
			var tw := 0.22 + 0.28 * (0.5 + 0.5 * sin(_elapsed * 2.4 + float(m.phase)))
			var mc := act_mote_col if bool(m.warm) else Color("#efe3c8")
			var mr := float(m.rad)
			draw_circle(mp, mr * 2.2, Color(mc.r, mc.g, mc.b, tw * 0.24))
			draw_circle(mp, mr, Color(mc.r, mc.g, mc.b, tw))
	if _hurt_vignette_t > 0.0 and not reduced_motion:
		var ha := clampf(_hurt_vignette_t / 0.28, 0.0, 1.0) * 0.44
		draw_rect(rect, Color(Hades.CRIMSON.r, Hades.CRIMSON.g, Hades.CRIMSON.b, ha), false, 10.0)
	if run_ref.frenzy_turns_left > 0:
		var pulse := 0.22 + 0.14 * sin(_elapsed * 7.0)
		draw_rect(rect, Color(Hades.GOLD.r, Hades.GOLD.g, Hades.GOLD.b, pulse), false, 6.0)
	elif run_ref.is_last_stand():
		# Last Stand Adrenaline (HP <= 35%): subtle crimson heartbeat edge vignette!
		var hb := 0.14 if reduced_motion else (0.14 + 0.12 * sin(_elapsed * 8.0))
		draw_rect(rect, Color(Hades.CRIMSON.r, Hades.CRIMSON.g, Hades.CRIMSON.b, hb), false, 5.0)

	# --- Localized Impact Backlight Halos BEHIND Struck Units (Hades II focal contrast!) ---
	for bl: Dictionary in _backlights:
		var a := clampf(float(bl.life) / maxf(0.01, float(bl.max_life)), 0.0, 1.0)
		var u := 1.0 - a
		var pos := Vector2(bl.pos) + dip
		var rad := float(bl.max_r) * lerpf(0.55, 1.15, _ease_out_cubic(u))
		var col: Color = bl.color
		draw_circle(pos, rad, Color(col.r, col.g, col.b, a * 0.26))
		draw_circle(pos, rad * 0.58, Color(1.0, 0.98, 0.92, a * 0.34))

	# Proportional unit sizing so Intent Emblem (top) + Unit Sprite (mid) + HP Bar (bottom) NEVER overlap!
	var top_reserve := 28.0
	var unit_sz := _stage_unit_size()
	var stage_center_y := _stage_center_y()

	# --- HERO (Left Team, organic breathing squash/stretch + subtle stance sway + attack/knockback tilt!) ---
	var hdef := Catalog.hero_by_id(run_ref.hero_id)
	var h_breath := 0.0 if reduced_motion else sin(_elapsed * 2.4)
	var bob := h_breath * 2.0
	var hero_base := _hero_anchor() + Vector2(0.0, bob) + dip
	var hero_pos := hero_base + Vector2(_hero_lunge if not reduced_motion else 0.0, 0.0)
	var h_scale := _squash_scale(_hero_squash_t, _hero_squash_amp) * Vector2(1.0 - h_breath * 0.018, 1.0 + h_breath * 0.024)
	var h_draw_sz := Vector2(unit_sz * h_scale.x, unit_sz * h_scale.y)
	var hero_rect := Rect2(hero_pos - h_draw_sz * 0.5, h_draw_sz)
	var hero_rest_bottom := hero_base.y + unit_sz * 0.5
	var hero_tilt := (clampf(_hero_lunge * 0.008, -0.20, 0.20) + sin(_elapsed * 1.4) * 0.018) if not reduced_motion else 0.0

	_draw_ground_ellipse(Vector2(hero_pos.x, hero_rest_bottom - unit_sz * 0.09), unit_sz * 0.38, unit_sz * 0.11, Color("#0a0705", 0.56))
	if not reduced_motion:
		var h_glow_col: Color = hdef.accent
		draw_texture_rect(VFX_GLOW, Rect2(hero_pos - Vector2.ONE * (unit_sz * 0.62), Vector2.ONE * (unit_sz * 1.24)), false, Color(h_glow_col.r, h_glow_col.g, h_glow_col.b, 0.22 + 0.06 * h_breath))
	var h_tex := _tex(str(hdef.portrait))
	if h_tex != null:
		var h_tint := Color(2.2, 0.95, 0.95) if (_hero_flash > 0.0 and not reduced_motion) else Color.WHITE
		if absf(hero_tilt) > 0.005:
			draw_set_transform(hero_pos, hero_tilt, Vector2.ONE)
			draw_texture_rect(h_tex, Rect2(-h_draw_sz * 0.5, h_draw_sz), false, h_tint)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture_rect(h_tex, hero_rect, false, h_tint)

	if _ward_ring_t > 0.0 and not reduced_motion:
		var u := 1.0 - clampf(_ward_ring_t / WARD_RING_DURATION, 0.0, 1.0)
		var rad := lerpf(unit_sz * 0.34, unit_sz * 0.78, _ease_out_cubic(u))
		draw_arc(hero_pos, rad, 0, TAU, 32, Color(Hades.AZURE.r, Hades.AZURE.g, Hades.AZURE.b, (1.0 - u) * 0.92), 4.5 * (1.0 - u) + 1.0, true)
	if _heal_ring_t > 0.0 and not reduced_motion:
		var u := 1.0 - clampf(_heal_ring_t / WARD_RING_DURATION, 0.0, 1.0)
		var rad := lerpf(unit_sz * 0.32, unit_sz * 0.70, _ease_out_cubic(u))
		draw_arc(hero_pos, rad, 0, TAU, 32, Color(Hades.JADE.r, Hades.JADE.g, Hades.JADE.b, (1.0 - u) * 0.85), 3.5 * (1.0 - u) + 1.0, true)

	# Hero HP & Integrated StS2 Left-Endcap Shield Crest + Incoming 1-Step Damage Preview!
	var incoming_1step := 0
	for e_p: Dictionary in _displayed_enemies():
		if _vis_hp_for(e_p) > 0 and not bool(_vis_enemy_stunned.get(int(e_p.uid), bool(e_p.get("stunned", false)))):
			if int(_vis_enemy_steps.get(int(e_p.uid), int(e_p.steps_left))) <= 1:
				var p_pat: Array = e_p.pattern
				var p_int: Dictionary = p_pat[int(_vis_enemy_intent_idx.get(int(e_p.uid), int(e_p.intent_idx))) % p_pat.size()]
				var p_t := str(p_int.get("type", ""))
				if p_t in ["attack", "charge_attack", "ward_attack", "beam_row"]:
					incoming_1step += int(p_int.get("value", 0))
				elif p_t == "multi_attack":
					incoming_1step += int(p_int.get("value", 0)) * int(p_int.get("hits", 2))
	var unblocked_preview := maxi(0, incoming_1step - _vis_hero_ward)
	var bar_w := clampf(unit_sz * 0.86, 76.0, 104.0)
	var bar_x := clampf(hero_base.x - bar_w * 0.5, 20.0, (_board_rect.position.x - bar_w - 8.0) if _has_board_shoulders() else (size.x * 0.44))
	# Sit tightly right under the character's visual feet (compensating for ~9% sprite bottom pad!)
	var bar_y := clampf(hero_rest_bottom - unit_sz * 0.03, top_reserve + 44.0, size.y - 22.0)
	var h_ratio := float(_vis_hero_hp) / maxf(1.0, float(run_ref.max_hp))
	var h_lag_ratio := _hero_hp_lag / maxf(1.0, float(run_ref.max_hp))
	var prev_frac := clampf(float(unblocked_preview) / maxf(1.0, float(run_ref.max_hp)), 0.0, h_ratio) if unblocked_preview > 0 else 0.0
	var hp_rect := Rect2(bar_x, bar_y, bar_w, 5.5)
	_draw_bar(hp_rect, h_ratio, h_lag_ratio,
		Color("#c94638"), "%d/%d" % [_vis_hero_hp, run_ref.max_hp],
		_hero_bar_flash_t > 0.0, _vis_hero_ward, prev_frac)

	# --- ENEMIES (Right Team Squad — cohesive StS2 formation, driven strictly by causal shadow state!) ---
	_enemy_rects.clear()
	var list := _displayed_enemies()
	var count := list.size()
	var crowd_scale := 0.80 if (count >= 3 and size.x < 680.0) else (0.88 if count >= 3 else 1.0)
	for i in range(count):
		var foe: Dictionary = list[i]
		var uid := int(foe.uid)
		var base_anchor := _enemy_anchor_by_index(i, count) + dip
		var e_breath := 0.0 if reduced_motion else sin(_elapsed * 2.2 + float(i) * 1.7)
		var e_bob := e_breath * 2.4
		var esz := unit_sz * crowd_scale * (1.08 if str(foe.tier) == "boss" else (1.02 if str(foe.tier) == "elite" else 0.92))
		var recoil_x := float(_enemy_recoil.get(uid, 0.0)) if not reduced_motion else 0.0
		var e_scale := _squash_scale(float(_enemy_squash_t.get(uid, 0.0)), float(_enemy_squash_amp.get(uid, 1.0))) * Vector2(1.0 - e_breath * 0.020, 1.0 + e_breath * 0.026)
		var e_pos := Vector2(base_anchor.x + recoil_x, base_anchor.y + e_bob)
		var rest_rect := Rect2(base_anchor - Vector2(esz * 0.5, esz * 0.5), Vector2.ONE * esz)
		_enemy_rects.append(rest_rect)

		var vis_hp := _vis_hp_for(foe)
		var vis_ward := _vis_ward_for(foe)
		var alive := vis_hp > 0
		var dying_rem := float(_dying_enemies.get(uid, 0.0))
		if not alive and dying_rem <= 0.0:
			continue

		var dissolve_alpha := 1.0
		var death_white := false
		if not alive:
			var du := clampf(dying_rem / DEATH_DISSOLVE_DURATION, 0.0, 1.0)
			# Crisp Hades II death cleave: bright flash hold -> sharp outward/downward collapse!
			death_white = du > 0.62
			dissolve_alpha = clampf(du * 1.35, 0.0, 1.0)
			e_pos.x += (1.0 - du) * 20.0
			e_pos.y += (1.0 - du) * 14.0
			e_scale *= Vector2(lerpf(1.32, 1.0, du), lerpf(0.28, 1.0, du))

		var draw_sz := Vector2(esz * e_scale.x, esz * e_scale.y)
		var er := Rect2(e_pos - draw_sz * 0.5, draw_sz)
		var rest_bottom := base_anchor.y + esz * 0.5

		var is_target := alive and (i == run_ref.target_enemy_idx)
		var feet_y := rest_bottom - esz * 0.09
		if is_target:
			var t_pulse := 1.0 if reduced_motion else (1.0 + 0.04 * sin(_elapsed * 5.0))
			_draw_target_ellipse(Vector2(base_anchor.x, feet_y), esz * 0.42 * t_pulse, esz * 0.12 * t_pulse, Hades.GOLD, 2.2)
			# Crisp StS2 brass targeting corner chevrons framing the selected enemy!
			var cr_t := rest_rect.grow(1.0)
			var clen := 9.0
			for cpt in [cr_t.position, Vector2(cr_t.end.x, cr_t.position.y), Vector2(cr_t.position.x, cr_t.end.y), cr_t.end]:
				var sx := 1.0 if cpt.x <= cr_t.position.x + 1.0 else -1.0
				var sy := 1.0 if cpt.y <= cr_t.position.y + 1.0 else -1.0
				draw_line(cpt, cpt + Vector2(sx * clen, 0), Color(Hades.GOLD, 0.80), 1.8)
				draw_line(cpt, cpt + Vector2(0, sy * clen), Color(Hades.GOLD, 0.80), 1.8)
		_draw_ground_ellipse(Vector2(e_pos.x, feet_y), esz * 0.36, esz * 0.10, Color("#0a0705", 0.56 * dissolve_alpha))

		# Wind-up danger halo behind enemy when telegraphing counter-attack
		var windup := float(_enemy_windup_glow.get(uid, 0.0))
		if windup > 0.0 and not reduced_motion:
			draw_circle(e_pos, esz * 0.50, Color(Hades.CRIMSON.r, Hades.CRIMSON.g, Hades.CRIMSON.b, 0.34))

		var tilt_rad := clampf(recoil_x * 0.009, -0.24, 0.26) if not reduced_motion else 0.0
		var etex := _tex(str(foe.portrait))
		if etex != null:
			var flash := (not reduced_motion) and (float(_enemy_flash.get(uid, 0.0)) > 0.0 or death_white)
			var base_col := Color(foe.tint)
			# Super-bright over-driven white pop so even dark obsidian portraits flash crisply!
			var tint: Color = Color(5.5, 5.5, 5.5, dissolve_alpha) if flash else (
				Color(1.45, 0.65, 0.65, dissolve_alpha) if (windup > 0.0 and not reduced_motion) else Color(base_col.r, base_col.g, base_col.b, dissolve_alpha)
			)
			if absf(tilt_rad) > 0.005:
				draw_set_transform(e_pos, tilt_rad, Vector2.ONE)
				draw_texture_rect(etex, Rect2(-draw_sz * 0.5, draw_sz), false, tint)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				draw_texture_rect(etex, er, false, tint)
			if flash and not reduced_motion:
				draw_circle(e_pos, esz * 0.30, Color(1.0, 0.99, 0.94, 0.42 * dissolve_alpha))

		if not alive:
			continue

		if vis_ward > 0:
			var w_pulse := 0.48 + 0.20 * sin(_elapsed * 4.5 + float(i))
			draw_arc(e_pos, esz * 0.52, 0, TAU, 28, Color(Hades.AZURE.r, Hades.AZURE.g, Hades.AZURE.b, w_pulse), 2.5, true)

		var is_immortal := bool(foe.get("immortal", false))
		if not is_immortal:
			var pattern: Array = foe.pattern
			var vis_iidx := int(_vis_enemy_intent_idx.get(uid, int(foe.intent_idx)))
			var intent: Dictionary = pattern[vis_iidx % pattern.size()]
			var steps := int(_vis_enemy_steps.get(uid, int(foe.steps_left)))
			var total_steps := maxi(1, int(intent.get("steps", 2)))
			var is_stunned := bool(_vis_enemy_stunned.get(uid, bool(foe.get("stunned", false))))
			var break_left := int(_vis_enemy_break_left.get(uid, int(foe.get("charge_break_left", 0))))
			var break_max := int(_vis_enemy_break_max.get(uid, int(foe.get("charge_break_max", 0))))
			var is_charging := (not is_stunned) and break_left > 0 and break_max > 0
			var i_tex := ICON_BOLT if is_stunned else _intent_icon_for(str(intent.get("type", "attack")))
			var badge_center := Vector2(
				clampf(base_anchor.x, 26.0, size.x - 26.0),
				maxf(28.0, rest_rect.position.y - 10.0)
			)
			_draw_intent_radial_emblem(badge_center, i_tex, intent, steps, total_steps, is_stunned, is_charging, break_left, break_max)

			var ebw := clampf(esz * 0.84, 62.0 if count >= 3 else 76.0, 98.0)
			var min_ebx := (_board_rect.end.x + 8.0) if _has_board_shoulders() else 14.0
			var ebx := clampf(base_anchor.x - ebw * 0.5, min_ebx, size.x - ebw - 8.0)
			var eby := clampf(rest_bottom - esz * 0.03, top_reserve + 44.0, size.y - 26.0)
			var eratio := float(vis_hp) / maxf(1.0, float(foe.max_hp))
			var elag := float(_enemy_hp_lag.get(uid, float(vis_hp))) / maxf(1.0, float(foe.max_hp))
			var bar_flash := float(_enemy_bar_flash_t.get(uid, 0.0)) > 0.0
			_draw_bar(Rect2(ebx, eby, ebw, 5.5), eratio, elag,
				Color("#c94638"), "%d/%d" % [vis_hp, int(foe.max_hp)], bar_flash, vis_ward)
			var sx := ebx + (12.0 if vis_ward > 0 else 1.0)
			var sy := eby + 9.0
			if int(foe.venom) > 0:
				draw_texture_rect(ICON_SKULL, Rect2(sx, sy, 13, 13), false)
				_draw_tinted_text(Hades.HEADING_FONT, Vector2(sx + 14, sy + 11), str(int(foe.venom)), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color("#96f2cc"), Color("#0d291d", 0.88))
				sx += 32.0
			if int(foe.vulnerable) > 0:
				draw_texture_rect(ICON_BOLT, Rect2(sx, sy, 13, 13), false)
				_draw_tinted_text(Hades.HEADING_FONT, Vector2(sx + 14, sy + 11), str(int(foe.vulnerable)), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color("#dfc2ff"), Color("#241038", 0.88))
		else:
			# Trial Mode Immortal Enemy: NO HP bar and NO attack intent;
			# renders a crisp dark-fantasy damage telemetry plaque directly beneath the enemy showing
			# cumulative total damage + each recent attack hit breakdown!
			var total_shown := maxi(_vis_trial_total_dmg, run_ref.trial_total_damage if reduced_motion else _vis_trial_total_dmg)
			var status_y := clampf(rest_bottom - esz * 0.02, top_reserve + 44.0, size.y - 120.0)
			_draw_trial_damage_panel(base_anchor.x, status_y, total_shown, foe)

	# --- Curved Rune Volleys launched from Match-3 Board (textured Toon FX glow orbs!) ---
	for v: Dictionary in _volleys:
		var raw_t := float(v.t)
		if raw_t < 0.0:
			continue
		var u := clampf(raw_t / maxf(0.05, float(v.dur)), 0.0, 1.0)
		var eu := u * u * 0.50 + u * 0.50
		var tail_u := maxf(0.0, eu - 0.22)
		var mid_u := maxf(0.0, eu - 0.11)
		var head := _bezier2(Vector2(v.p0), Vector2(v.p1), Vector2(v.p2), eu)
		var midp := _bezier2(Vector2(v.p0), Vector2(v.p1), Vector2(v.p2), mid_u)
		var tail := _bezier2(Vector2(v.p0), Vector2(v.p1), Vector2(v.p2), tail_u)
		var col: Color = v.color
		var r := float(v.radius)
		draw_line(tail, midp, Color(col.r, col.g, col.b, 0.48), r * 0.85, true)
		draw_line(midp, head, Color(col.r, col.g, col.b, 0.94), r * 1.55, true)
		draw_texture_rect(VFX_GLOW, Rect2(head - Vector2.ONE * (r * 3.0), Vector2.ONE * (r * 6.0)), false, Color(col.r, col.g, col.b, 0.82))
		draw_texture_rect(VFX_STAR, Rect2(head - Vector2.ONE * (r * 1.8), Vector2.ONE * (r * 3.6)), false, Color(1.0, 0.98, 0.92, 0.95))

	# --- Expanding Textured Impact Shockwave Bursts (Toon FX!) ---
	for rg: Dictionary in _impact_rings:
		var u := 1.0 - clampf(float(rg.life) / maxf(0.01, float(rg.max_life)), 0.0, 1.0)
		var rad := lerpf(16.0, float(rg.max_r), _ease_out_cubic(u))
		var col: Color = rg.color
		var rp := Vector2(rg.pos) + dip
		draw_texture_rect(VFX_BURST, Rect2(rp - Vector2.ONE * rad, Vector2.ONE * (rad * 2.0)), false, Color(col.r, col.g, col.b, (1.0 - u) * 0.72))
		draw_arc(rp, rad * 0.88, 0, TAU, 36, Color(col.r, col.g, col.b, (1.0 - u) * 0.88), maxf(1.2, float(rg.width) * (1.0 - u)), true)

	# --- Hades II Tapered Crescent Slash Arcs ---
	for sl: Dictionary in _slash_arcs:
		_draw_tapered_crescent(sl, dip)

	# --- Jagged Sky-to-Enemy Arcane Lightning Bolts ---
	for lb: Dictionary in _lightning_bolts:
		var a := clampf(float(lb.life) / maxf(0.01, float(lb.max_life)), 0.0, 1.0)
		var col: Color = lb.color
		var pts: PackedVector2Array = lb.points
		for i in range(pts.size() - 1):
			var p_a := pts[i] + dip
			var p_b := pts[i + 1] + dip
			draw_line(p_a, p_b, Color(col.r, col.g, col.b, a * 0.88), float(lb.width) * (1.2 + a), true)
			draw_line(p_a, p_b, Color(1.0, 0.99, 1.0, a), maxf(1.5, float(lb.width) * 0.55 * a), true)
		if pts.size() > 0:
			var tip := pts[pts.size() - 1] + dip
			draw_texture_rect(VFX_STAR, Rect2(tip - Vector2(26, 26), Vector2(52, 52)), false, Color(col.r, col.g, col.b, a * 0.92))

	# --- Diagonal Fiery Meteor Strikes (Textured Flame + Smoke Trail!) ---
	for mt: Dictionary in _meteors:
		var u := clampf(float(mt.t) / maxf(0.01, float(mt.dur)), 0.0, 1.0)
		var head := Vector2(mt.p0).lerp(Vector2(mt.p1), u * u) + dip
		var tail := Vector2(mt.p0).lerp(Vector2(mt.p1), maxf(0.0, u * u - 0.45)) + dip
		var col: Color = mt.color
		var r := float(mt.radius)
		draw_texture_rect(VFX_SMOKE, Rect2(tail - Vector2.ONE * (r * 1.8), Vector2.ONE * (r * 3.6)), false, Color(0.25, 0.18, 0.14, 0.45))
		draw_line(tail, head, Color(col.r, col.g, col.b, 0.78), r * 1.05, true)
		draw_texture_rect(VFX_FLAME, Rect2(head - Vector2.ONE * (r * 2.4), Vector2.ONE * (r * 4.8)), false, Color(col.r, col.g, col.b, 0.95))
		draw_texture_rect(VFX_STAR, Rect2(head - Vector2.ONE * (r * 1.4), Vector2.ONE * (r * 2.8)), false, Color(1.0, 0.98, 0.90, 0.95))

	# --- Textured Contact Star Flares (Toon FX Impact Punch + Crisp Star!) ---
	for st: Dictionary in _hit_stars:
		var a := clampf(float(st.life) / maxf(0.01, float(st.max_life)), 0.0, 1.0)
		var u := 1.0 - a
		var sp_p := Vector2(st.pos) + dip
		var sr := float(st.max_r) * lerpf(0.55, 1.35, _ease_out_cubic(u))
		var scol: Color = st.color
		draw_texture_rect(VFX_IMPACT, Rect2(sp_p - Vector2.ONE * sr, Vector2.ONE * (sr * 2.0)), false, Color(scol.r, scol.g, scol.b, a * 0.90))
		draw_texture_rect(VFX_STAR, Rect2(sp_p - Vector2.ONE * (sr * 0.8), Vector2.ONE * (sr * 1.6)), false, Color(1.0, 0.98, 0.92, a))

	# --- Velocity-Aligned Directional Sparks & Crystalline Ward Shards ---
	for sp: Dictionary in _sparks:
		var a := clampf(float(sp.life) / maxf(0.01, float(sp.max_life)), 0.0, 1.0)
		var col: Color = sp.color
		var p := Vector2(sp.pos) + dip
		var v := Vector2(sp.vel)
		if str(sp.kind) == "shard":
			var rad := maxf(1.0, float(sp.width) * (1.1 + 0.7 * a))
			var sc := Color(col.r, col.g, col.b, a)
			var cols3 := PackedColorArray([sc, sc, sc])
			var pt_t := p + Vector2(0, -rad * 1.5)
			var pt_r := p + Vector2(rad, 0)
			var pt_b := p + Vector2(0, rad * 1.5)
			var pt_l := p + Vector2(-rad, 0)
			draw_primitive(PackedVector2Array([pt_t, pt_r, pt_b]), cols3, PackedVector2Array())
			draw_primitive(PackedVector2Array([pt_t, pt_b, pt_l]), cols3, PackedVector2Array())
		else:
			var dir := v.normalized() if v.length_squared() > 1.0 else Vector2.RIGHT
			var seg_len := float(sp.length) * (0.35 + 0.65 * a)
			draw_line(p - dir * seg_len, p + dir * (seg_len * 0.3), Color(col.r, col.g, col.b, a), float(sp.width) * a + 0.8, true)

	# --- Properly Centered Overshoot Floating Damage Numbers (explicit width=220!) ---
	for fl: Dictionary in _floaters:
		var a := clampf(float(fl.life) / maxf(0.01, float(fl.max_life)), 0.0, 1.0)
		var age := 1.0 - a
		var pop := _ease_out_back(minf(1.0, age * 5.8))
		var px := int(round(18.0 * float(fl.scale) * maxf(0.75, pop)))
		var col: Color = fl.color
		var box_w := 220.0
		var pos := Vector2(clampf(float(fl.pos.x), 76.0, size.x - 76.0) - box_w * 0.5, float(fl.pos.y)) + dip
		var outline_off := 2.4 if bool(fl.get("heavy", false)) else 1.8
		draw_string(Hades.DISPLAY_FONT, pos + Vector2(outline_off, outline_off), str(fl.text), HORIZONTAL_ALIGNMENT_CENTER, box_w, px, Color(0, 0, 0, a * 0.92))
		draw_string(Hades.DISPLAY_FONT, pos + Vector2(-1, -1), str(fl.text), HORIZONTAL_ALIGNMENT_CENTER, box_w, px, Color(0, 0, 0, a * 0.55))
		draw_string(Hades.DISPLAY_FONT, pos, str(fl.text), HORIZONTAL_ALIGNMENT_CENTER, box_w, px, Color(col.r, col.g, col.b, a))

	# --- Center Announcement Banner (StS2 Engraved Brass Scroll Ribbon) ---
	if _banner_life > 0.0 and not _banner_text.is_empty():
		var a := minf(1.0, _banner_life * 2.0)
		var bw := minf(size.x - 24.0, 460.0)
		var br := Rect2((size.x - bw) * 0.5, 8.0, bw, 32.0)
		draw_rect(Rect2(br.position + Vector2(0, 3), br.size), Color("#050403", 0.55 * a), true)
		draw_rect(br, Color("#1e1712", 0.94 * a), true)
		draw_line(br.position, Vector2(br.end.x, br.position.y), Color(Hades.GOLD.r, Hades.GOLD.g, Hades.GOLD.b, a * 0.92), 2.0)
		draw_line(Vector2(br.position.x, br.end.y), br.end, Color(Hades.BORDER_BRONZE.r, Hades.BORDER_BRONZE.g, Hades.BORDER_BRONZE.b, a * 0.85), 2.0)
		draw_string(Hades.HEADING_FONT, br.position + Vector2(0, 22), _banner_text, HORIZONTAL_ALIGNMENT_CENTER, bw, 14, Color(Hades.INK_IVORY.r, Hades.INK_IVORY.g, Hades.INK_IVORY.b, a))


func _draw_trial_damage_panel(anchor_x: float, top_y: float, total_dmg: int, foe: Dictionary) -> void:
	## Sculpted dark-fantasy damage meter directly below the immortal Trial dummy:
	## displays cumulative Total Damage + each recent attack hit's source & damage value!
	var min_x := (_board_rect.end.x + 10.0) if _has_board_shoulders() else 12.0
	var avail_w := maxf(116.0, size.x - min_x - 10.0)
	var pw := clampf(avail_w, 120.0, 174.0)
	var px := clampf(anchor_x - pw * 0.5, min_x, size.x - pw - 10.0)
	var hits_to_show := _vis_trial_hit_log.size()
	var row_h := 16.0
	var ph := 46.0 + (float(hits_to_show) * row_h if hits_to_show > 0 else 18.0)
	var py := clampf(top_y + 4.0, 48.0, size.y - ph - 12.0)
	var r := Rect2(px, py, pw, ph)
	var flash := _vis_trial_flash_t > 0.0 and not reduced_motion

	# Subtle grounded slate plaque matching StS2 palette (never heavy SaaS card!)
	draw_rect(Rect2(r.position + Vector2(0.0, 2.0), r.size), Color("#050403", 0.50), true)
	draw_rect(r, Color("#171310", 0.84), true)
	var rim := Color("#ffe59e", 0.94) if flash else Color("#8a6d43", 0.78)
	draw_rect(r, rim, false, 1.8 if flash else 1.2)

	# Row 1: Cumulative Total Damage header
	_draw_tinted_text(Hades.BODY_FONT, r.position + Vector2(8.0, 15.0), "累计总伤", HORIZONTAL_ALIGNMENT_LEFT, pw - 16.0, 11, Hades.INK_MUTED, Color("#0a0705", 0.85))
	var tot_col := Color("#fff5d4") if flash else Hades.GOLD
	_draw_tinted_text(Hades.DISPLAY_FONT, r.position + Vector2(8.0, 34.0), str(total_dmg), HORIZONTAL_ALIGNMENT_LEFT, pw - 16.0, 18, tot_col, Color("#241508", 0.90))

	# Compact venom/vulnerable status badges tucked at top-right of plaque if active
	var st_x := r.end.x - 8.0
	if int(foe.vulnerable) > 0:
		st_x -= 28.0
		draw_texture_rect(ICON_BOLT, Rect2(st_x, r.position.y + 4.0, 12, 12), false)
		_draw_tinted_text(Hades.HEADING_FONT, Vector2(st_x + 13.0, r.position.y + 14.0), str(int(foe.vulnerable)), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, Color("#dfc2ff"), Color("#241038", 0.88))
	if int(foe.venom) > 0:
		st_x -= 28.0
		draw_texture_rect(ICON_SKULL, Rect2(st_x, r.position.y + 4.0, 12, 12), false)
		_draw_tinted_text(Hades.HEADING_FONT, Vector2(st_x + 13.0, r.position.y + 14.0), str(int(foe.venom)), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, Color("#96f2cc"), Color("#0d291d", 0.88))

	draw_line(r.position + Vector2(8.0, 40.0), Vector2(r.end.x - 8.0, r.position.y + 40.0), Color("#7d633d", 0.48), 1.0)

	# Row 2+: Every recent attack's individual damage readout (newest at top!)
	if hits_to_show == 0:
		_draw_tinted_text(Hades.BODY_FONT, r.position + Vector2(8.0, 56.0), "消除宝石开始试炼", HORIZONTAL_ALIGNMENT_LEFT, pw - 16.0, 11, Color("#9e8f78"), Color("#0a0705", 0.80))
		return
	var ry := r.position.y + 55.0
	for idx_rev in range(hits_to_show - 1, -1, -1):
		var item: Dictionary = _vis_trial_hit_log[idx_rev]
		var amt := int(item.amount)
		var src := str(item.source)
		var col: Color = item.color
		var is_c := bool(item.crit)
		var age_fade := 1.0 if idx_rev == hits_to_show - 1 else (0.86 if idx_rev == hits_to_show - 2 else 0.70)
		var label_s := (src + "!") if is_c else src
		_draw_tinted_text(Hades.BODY_FONT, Vector2(r.position.x + 8.0, ry), label_s, HORIZONTAL_ALIGNMENT_LEFT, pw * 0.56, 11, Color(Hades.INK_IVORY.r, Hades.INK_IVORY.g, Hades.INK_IVORY.b, age_fade), Color("#0a0705", 0.82))
		var dmg_col := Hades.GOLD if is_c else col.lightened(0.22)
		_draw_tinted_text(Hades.HEADING_FONT, Vector2(r.position.x + 8.0, ry), "+%d" % amt, HORIZONTAL_ALIGNMENT_RIGHT, pw - 16.0, 12, Color(dmg_col.r, dmg_col.g, dmg_col.b, age_fade), Color("#140b07", 0.86))
		ry += row_h


func _draw_intent_radial_emblem(center: Vector2, icon_tex: Texture2D, intent: Dictionary, steps: int, total_steps: int, is_stunned: bool, is_charging: bool, break_left: int, break_max: int) -> void:
	## Minimalist circular progress gauge above each enemy:
	## - Zero text clutter / zero enemy or move name banner!
	## - Circular radial progress ring shows how close the enemy is to attacking (fills clockwise as steps count down).
	## - Weapon / intent icon sits centered inside the circular dial.
	## - Compact outlined remaining-step numeral sits crisply at the top apex of the circle.
	## - For damaging intents, a compact StS2-style damage figure (`12`, `16×2`) sits cleanly below the icon.
	var r := 18.0
	var urgent := (not is_stunned) and (steps <= 1 or is_charging)
	var pulse := 0.0 if (reduced_motion or not urgent) else (0.5 + 0.5 * sin(_elapsed * 7.5))

	# Progress fills up toward full circle as remaining steps drop to 1 (1 step left = full urgent ring!)
	var denom := float(maxi(1, total_steps))
	var fill_ratio := 1.0 if steps <= 1 else clampf(1.0 - float(steps - 1) / denom, 0.20, 0.95)
	if is_stunned:
		fill_ratio = 0.0

	var bg_col := Color("#2a1e12", 0.88) if is_stunned else (Color("#3d1311", 0.90) if urgent else Color("#18130f", 0.86))
	var track_col := Color("#473b2f", 0.72)
	var prog_col := Hades.GOLD if is_stunned else (Color("#ff6248") if (urgent and pulse > 0.5) else (Hades.CRIMSON if urgent else Hades.GOLD))

	# Soft drop shadow + dark recessed circular dial
	draw_circle(center + Vector2(0.0, 2.0), r + 2.0, Color("#050403", 0.56))
	if urgent and not reduced_motion:
		draw_circle(center, r + 4.0 + pulse * 2.5, Color(prog_col.r, prog_col.g, prog_col.b, 0.16 + 0.12 * pulse))
	draw_circle(center, r, bg_col)
	draw_arc(center, r, 0.0, TAU, 36, track_col, 3.4, true)

	# Circular progress arc starting from 12 o'clock (-PI/2) sweeping clockwise!
	if fill_ratio > 0.01:
		var start_a := -PI * 0.5
		var end_a := start_a + TAU * fill_ratio
		draw_arc(center, r, start_a, end_a, maxi(12, int(round(36.0 * fill_ratio))), prog_col, 3.6, true)

	# Inner hairline metallic ring for StS2 brass craft
	draw_arc(center, r - 2.6, 0.0, TAU, 28, Color("#8a6d43", 0.42), 1.0, true)

	# Centered weapon / intent icon inside the circular progress dial
	var ico_sz := 19.0
	draw_texture_rect(icon_tex, Rect2(center - Vector2(ico_sz * 0.5, ico_sz * 0.5), Vector2(ico_sz, ico_sz)), false,
		Color(1.0, 0.92, 0.65, 0.92) if is_stunned else Color.WHITE)

	# Small crisp remaining-step numeral anchored right at the top apex of the circle!
	var top_pt := Vector2(center.x, center.y - r)
	draw_circle(top_pt, 7.2, Color("#17120e", 0.96))
	draw_arc(top_pt, 7.2, 0.0, TAU, 18, prog_col, 1.4, true)
	var step_col := Color("#fff5d8") if not urgent else Color("#ffe0d6")
	_draw_outlined_string(Hades.HEADING_FONT, Vector2(top_pt.x - 12.0, top_pt.y + 4.0), str(maxi(0, steps)), HORIZONTAL_ALIGNMENT_CENTER, 24.0, 11, step_col)

	# Compact numeric damage readout (e.g. "12" or "16×2") right at bottom-right edge of dial (zero move name!)
	if not is_stunned:
		var itype := str(intent.get("type", ""))
		var dmg_txt := ""
		if itype in ["attack", "charge_attack", "ward_attack", "beam_row"]:
			dmg_txt = str(int(intent.get("value", 0)))
		elif itype == "multi_attack":
			dmg_txt = "%d×%d" % [int(intent.get("value", 0)), int(intent.get("hits", 2))]
		if not dmg_txt.is_empty():
			_draw_outlined_string(Hades.HEADING_FONT, Vector2(center.x - 22.0, center.y + r + 11.0), dmg_txt, HORIZONTAL_ALIGNMENT_CENTER, 44.0, 12, Color("#fff8e8") if not urgent else Color("#ffdad2"))

	# For interruptible Charge Attacks, keep a slim golden break-threshold bar right underneath
	if is_charging:
		var brk_ratio := clampf(float(break_left) / maxf(1.0, float(break_max)), 0.0, 1.0)
		var brk_r := Rect2(center.x - 22.0, center.y + r + 14.0, 44.0, 4.0)
		draw_rect(brk_r, Color("#1a120d", 0.95), true)
		draw_rect(Rect2(brk_r.position, Vector2(brk_r.size.x * brk_ratio, brk_r.size.y)), Hades.GOLD, true)


func _draw_tinted_text(font: Font, pos: Vector2, text: String, align: HorizontalAlignment, width: float, font_size: int, col: Color, shadow_col: Color) -> void:
	## Refined StS2 hue-harmonized text: soft tinted umber/crimson/navy halo instead of harsh pure-black sticker outline!
	for off: Vector2 in [Vector2(-0.8, 0.0), Vector2(0.8, 0.0), Vector2(0.0, -0.8), Vector2(0.0, 1.0), Vector2(0.9, 1.1)]:
		draw_string(font, pos + off, text, align, width, font_size, shadow_col)
	draw_string(font, pos, text, align, width, font_size, col)


func _draw_outlined_string(font: Font, pos: Vector2, text: String, align: HorizontalAlignment, width: float, font_size: int, col: Color) -> void:
	_draw_tinted_text(font, pos, text, align, width, font_size, col, Color("#180f0a", 0.86))


func _draw_sts2_shield_crest(center: Vector2, ward_val: int) -> void:
	## Restraint-scaled Slay the Spire 2 pointed steel-blue heater shield docked seamlessly on the left edge of the slim bar.
	var pts := PackedVector2Array([
		center + Vector2(0.0, -9.2),
		center + Vector2(8.0, -6.8),
		center + Vector2(7.4, 1.4),
		center + Vector2(0.0, 9.6),
		center + Vector2(-7.4, 1.4),
		center + Vector2(-8.0, -6.8)
	])
	var sh_off := Vector2(0.0, 1.4)
	var sh_c := Color("#080c12", 0.52)
	var sh_cols := PackedColorArray([sh_c, sh_c, sh_c])
	for k in range(pts.size()):
		draw_primitive(PackedVector2Array([center + sh_off, pts[k] + sh_off, pts[(k + 1) % pts.size()] + sh_off]), sh_cols, PackedVector2Array())

	var body_c := Color("#356ca2", 0.96)
	var body_cols := PackedColorArray([body_c, body_c, body_c])
	for k in range(pts.size()):
		draw_primitive(PackedVector2Array([center, pts[k], pts[(k + 1) % pts.size()]]), body_cols, PackedVector2Array())

	var hi_c := Color("#7cbbe8", 0.42)
	var hi_cols := PackedColorArray([hi_c, hi_c, hi_c])
	draw_primitive(PackedVector2Array([pts[0], pts[1], center + Vector2(0.0, -0.8)]), hi_cols, PackedVector2Array())
	draw_primitive(PackedVector2Array([pts[0], center + Vector2(0.0, -0.8), pts[5]]), hi_cols, PackedVector2Array())

	var loop := PackedVector2Array()
	for pt in pts:
		loop.append(pt)
	loop.append(pts[0])
	draw_polyline(loop, Color("#8cc8f2", 0.88), 1.3, true)

	var fsz := 10 if ward_val >= 100 else 11
	_draw_tinted_text(Hades.HEADING_FONT, center + Vector2(-13.0, 4.0), str(ward_val), HORIZONTAL_ALIGNMENT_CENTER, 26.0, fsz, Color("#e2f3ff"), Color("#102438", 0.90))


func _draw_bar(r: Rect2, ratio: float, lag_ratio: float, fill: Color, text: String, impact_flash: bool = false, ward_val: int = 0, preview_frac: float = 0.0) -> void:
	## Authentic Slay the Spire 2 Slim Square-Edged HP Bar (directly sampled from StS2 reference):
	## - Slender ~5.5px crisp straight-edged bar (ZERO rounded pill endcaps, understated visual weight!)
	## - Muted terracotta-crimson fill (#c94638) or steel-blue (#356ca2) when shielded, with delicate 1px dark trough border.
	## - Hue-harmonized warm peach-ivory numerals (#ffd5c2 + soft dark crimson-sepia halo #3b1409;
	##   or icy pale-sky #d4ecff + deep navy halo #102438 when shielded) — never harsh pure-white + heavy black sticker!
	var shielded := ward_val > 0
	var bar_fill := Color("#356ca2") if shielded else fill
	var trough_col := Color("#13202e", 0.78) if shielded else Color("#24120d", 0.76)
	var rim_col := Color("#fff0d0", 0.92) if impact_flash else (Color("#6fb4e6", 0.78) if shielded else Color("#33150b", 0.76))

	# 1. Subtle grounded shadow + crisp straight-edged recessed trough
	draw_rect(Rect2(r.position + Vector2(0.0, 1.2), r.size), Color("#080504", 0.36), true)
	draw_rect(r, trough_col, true)

	# 2. Damage-chunk ghost lag strip
	var clamped_r := clampf(ratio, 0.0, 1.0)
	var lag_w := r.size.x * clampf(lag_ratio, 0.0, 1.0)
	var fw := r.size.x * clamped_r
	if lag_w > fw + 0.8:
		draw_rect(Rect2(r.position, Vector2(lag_w, r.size.y)), Color("#f5dfb0" if impact_flash else "#d99d4a", 0.88), true)

	# 3. Slim flat HP fill (square edges, gentle top specular sheen)
	if fw > 1.0:
		var fill_r := Rect2(r.position, Vector2(fw, r.size.y))
		draw_rect(fill_r, bar_fill.lightened(0.22) if impact_flash else bar_fill, true)
		draw_rect(Rect2(r.position, Vector2(fw, 1.5)), Color(1.0, 0.94, 0.88, 0.18), true)

	# 4. Pulsing incoming 1-step unblocked HP damage preview
	if preview_frac > 0.005 and fw > 2.0:
		var pw := minf(fw, r.size.x * preview_frac)
		var px := r.position.x + fw - pw
		var blink := 0.55 if reduced_motion else (0.42 + 0.38 * sin(_elapsed * 9.0))
		draw_rect(Rect2(px, r.position.y, maxf(2.0, pw), r.size.y), Color("#ff9c42", blink), true)

	# 5. Whisper-thin 1px square frame
	draw_rect(r, rim_col, false, 1.5 if impact_flash else 1.0)

	# 6. Refined StS2 hue-harmonized HP numerals sitting cleanly over the slim bar
	var txt_col := Color("#d8eeff") if shielded else Color("#ffd5c2")
	var txt_sh := Color("#102438", 0.88) if shielded else Color("#3a1409", 0.86)
	var txt_y := r.position.y + r.size.y * 0.5 + 4.3
	_draw_tinted_text(Hades.BODY_FONT, Vector2(r.position.x, txt_y), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, txt_col, txt_sh)

	# 7. Pointed steel-blue StS2 shield crest on left edge when Ward > 0
	if shielded:
		_draw_sts2_shield_crest(Vector2(r.position.x - 1.0, r.position.y + r.size.y * 0.5), ward_val)
