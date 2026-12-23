extends Control
## Upper-Half Slay-the-Spire-2 × Hades II Tactical Battle Stage.
## Physically fused to the lower Match-3 board:
## - Curved rune-energy volleys launch from each popping Match-3 wave up into Hero/Enemies
## - Hero forward lunge on attack, recoil on hit, and radiant Azure Ward shield ripple
## - Enemy knockback recoil (+10..18px), volume-preserving squash-and-stretch, crisp white hit-flash,
##   local 55ms micro hit-stop on Crits/Kills (never freezes Match-3 input!), smooth HP drain trail,
##   and soul-ember dissolve on enemy death.
## - Rock-steady stage backdrop (zero dizzying screen shake) + full reduced_motion compliance.

signal enemy_targeted(index: int)

const Catalog = preload("res://scripts/sanctum/core/sanctum_catalog.gd")
const RunState = preload("res://scripts/sanctum/core/run_state.gd")
const Hades = preload("res://scripts/sanctum/ui/hades_theme.gd")

const ICON_SHIELD := preload("res://assets/sanctum/art/icons/icon_shield.webp")
const ICON_SKULL := preload("res://assets/sanctum/art/icons/icon_skull.webp")
const ICON_BOLT := preload("res://assets/sanctum/art/icons/icon_bolt.webp")

const SQUASH_DURATION := 0.22
const RECOIL_DURATION := 0.24
const DEATH_DISSOLVE_DURATION := 0.36
const WARD_RING_DURATION := 0.38

var run_ref: RunState
var reduced_motion: bool = false
var _portrait_cache: Dictionary = {}
var _enemy_rects: Array[Rect2] = []
var _floaters: Array[Dictionary] = [] # {pos, vel, text, color, scale, life, max_life}
var _slashes: Array[Dictionary] = [] # {from, to, color, life, max_life}
var _volleys: Array[Dictionary] = [] # {p0, p1, p2, color, t, dur, radius, to_hero, enemy_uid, color_idx}
var _sparks: Array[Dictionary] = [] # {pos, vel, color, radius, life, max_life}
var _pending_impacts: Array[Dictionary] = [] # {delay, kind, payload}
var _banner_text: String = ""
var _banner_life: float = 0.0
var _elapsed: float = 0.0

# Tactile Unit Feel State (all decay cleanly back to exact rest!)
var _hero_flash: float = 0.0
var _hero_lunge: float = 0.0 # +right on attack, -left on hit
var _hero_squash_t: float = 0.0
var _hero_hp_lag: float = 0.0
var _last_ward: int = 0
var _ward_ring_t: float = 0.0
var _heal_ring_t: float = 0.0

var _enemy_flash: Dictionary = {} # uid -> float
var _enemy_recoil: Dictionary = {} # uid -> float (+right knockback, -left lunge)
var _enemy_squash_t: Dictionary = {} # uid -> float
var _enemy_hp_lag: Dictionary = {} # uid -> float
var _dying_enemies: Dictionary = {} # uid -> float (remaining dissolve life)
var _arena_hitstop_t: float = 0.0 # Local 0.055s crit/kill pose freeze (never blocks Match-3!)


func bind(r: RunState) -> void:
	run_ref = r
	_reset_feel_state()
	if run_ref != null:
		_hero_hp_lag = float(run_ref.hp)
		_last_ward = run_ref.ward
		for foe: Dictionary in run_ref.enemies:
			_enemy_hp_lag[int(foe.uid)] = float(foe.hp)
	queue_redraw()


func _exit_tree() -> void:
	_reset_feel_state()


func _reset_feel_state() -> void:
	_floaters.clear()
	_slashes.clear()
	_volleys.clear()
	_sparks.clear()
	_pending_impacts.clear()
	_banner_text = ""
	_banner_life = 0.0
	_hero_flash = 0.0
	_hero_lunge = 0.0
	_hero_squash_t = 0.0
	_ward_ring_t = 0.0
	_heal_ring_t = 0.0
	_enemy_flash.clear()
	_enemy_recoil.clear()
	_enemy_squash_t.clear()
	_enemy_hp_lag.clear()
	_dying_enemies.clear()
	_arena_hitstop_t = 0.0


func _tex(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if not _portrait_cache.has(path):
		_portrait_cache[path] = load(path)
	return _portrait_cache[path]


func _hero_anchor() -> Vector2:
	var compact := size.x < 520.0
	return Vector2(size.x * (0.20 if compact else 0.19), size.y * 0.54)


func _enemy_anchor_by_index(i: int, count: int) -> Vector2:
	var span_start := size.x * (0.50 if count >= 2 else 0.64)
	var span_end := size.x * 0.90
	var ex := lerpf(span_start, span_end, 0.5 if count <= 1 else float(i) / float(count - 1))
	return Vector2(ex, size.y * 0.54)


func _enemy_center_by_uid(uid: int) -> Vector2:
	if run_ref == null:
		return Vector2(size.x * 0.72, size.y * 0.54)
	var count := run_ref.enemies.size()
	for i in range(count):
		if int(run_ref.enemies[i].uid) == uid:
			if i < _enemy_rects.size():
				return _enemy_rects[i].get_center()
			return _enemy_anchor_by_index(i, count)
	return Vector2(size.x * 0.72, size.y * 0.54)


func spawn_board_volley(color_idx: int, cleared_count: int, board_global_x: float) -> void:
	if run_ref == null or reduced_motion:
		return
	var cidx := clampi(color_idx, 0, Catalog.GEMS.size() - 1)
	var gcol: Color = Catalog.GEMS[cidx].glow
	var local_x := clampf(board_global_x - global_position.x, size.x * 0.12, size.x * 0.88)
	var origin := Vector2(local_x, size.y - 4.0)
	var bolt_count := clampi(cleared_count, 2, 5)
	var to_hero := (cidx == Catalog.Gem.AZURE or cidx == Catalog.Gem.PEARL)

	# Choose target(s)
	var living: Array[Dictionary] = run_ref.living_enemies()
	var default_target_uid := -1
	if not run_ref.enemies.is_empty():
		var tidx := clampi(run_ref.target_enemy_idx, 0, run_ref.enemies.size() - 1)
		default_target_uid = int(run_ref.enemies[tidx].uid)
		if int(run_ref.enemies[tidx].hp) <= 0 and not living.is_empty():
			default_target_uid = int(living[0].uid)

	var is_aoe := (cidx == Catalog.Gem.GOLD or cidx == Catalog.Gem.VIOLET) and living.size() >= 2
	for k in range(bolt_count):
		var dest := _hero_anchor()
		var target_uid := -1
		if not to_hero:
			if is_aoe:
				var f: Dictionary = living[k % living.size()]
				target_uid = int(f.uid)
			else:
				target_uid = default_target_uid
			dest = _enemy_center_by_uid(target_uid) + Vector2(randf_range(-16.0, 16.0), randf_range(-18.0, 14.0))
		else:
			dest += Vector2(randf_range(-14.0, 14.0), randf_range(-16.0, 12.0))

		var start := origin + Vector2(randf_range(-24.0, 24.0), randf_range(-4.0, 4.0))
		var mid := start.lerp(dest, 0.48) + Vector2(randf_range(-42.0, 42.0), -randf_range(28.0, 62.0))
		_volleys.append({
			"p0": start,
			"p1": mid,
			"p2": dest,
			"color": gcol,
			"t": -float(k) * 0.025, # Crisp staggered launch burst
			"dur": randf_range(0.21, 0.28),
			"radius": randf_range(4.2, 6.2),
			"to_hero": to_hero,
			"enemy_uid": target_uid,
			"color_idx": cidx
		})
	queue_redraw()


func play_combat_report(report: Dictionary, impact_delay: float = 0.14) -> void:
	if run_ref == null:
		return
	var delay_base := 0.0 if reduced_motion else maxf(0.0, impact_delay)

	# Detect Ward gain immediately for hero shield ripple
	if run_ref.ward > _last_ward and not reduced_motion:
		_ward_ring_t = WARD_RING_DURATION
	_last_ward = run_ref.ward

	var hits: Array = report.get("hit_events", [])
	for idx in range(hits.size()):
		var h: Dictionary = hits[idx]
		var uid := int(h.enemy_uid)
		# Keep dying enemy visible while the finishing volley & blow land!
		if bool(h.killed) and not _dying_enemies.has(uid):
			_dying_enemies[uid] = DEATH_DISSOLVE_DURATION + delay_base + minf(0.25, float(idx) * 0.05)
		var d := delay_base + minf(0.28, float(idx) * 0.052)
		if d <= 0.001:
			_trigger_hit_impact(h, idx)
		else:
			_pending_impacts.append({"delay": d, "kind": "hit", "payload": h, "idx": idx})

	var e_acts: Array = report.get("enemy_actions", [])
	var enemy_base := delay_base + (0.24 if not hits.is_empty() else 0.08)
	for a_idx in range(e_acts.size()):
		var act: Dictionary = e_acts[a_idx]
		var d := 0.0 if reduced_motion else (enemy_base + float(a_idx) * 0.10)
		if d <= 0.001:
			_trigger_enemy_action(act)
		else:
			_pending_impacts.append({"delay": d, "kind": "enemy_action", "payload": act, "idx": a_idx})

	var anns: Array = report.get("announcements", [])
	if not anns.is_empty():
		_banner_text = "  •  ".join(anns.slice(0, 2))
		_banner_life = 2.15
	queue_redraw()


func _trigger_hit_impact(h: Dictionary, idx: int) -> void:
	var uid := int(h.enemy_uid)
	var hero_center := _hero_anchor()
	var e_pos := _enemy_center_by_uid(uid)
	var is_crit := bool(h.crit)
	var is_kill := bool(h.killed)

	_enemy_flash[uid] = 0.11 if (is_crit or is_kill) else 0.085
	if not reduced_motion:
		_hero_lunge = maxf(_hero_lunge, 11.0 if is_crit else 8.0)
		_enemy_recoil[uid] = 17.0 if (is_crit or is_kill) else 11.0
		_enemy_squash_t[uid] = SQUASH_DURATION
		if (is_crit or is_kill) and _arena_hitstop_t <= 0.0:
			# Crisp local 50ms micro hit-stop on heavy crit/kill impacts (never freezes board!)
			_arena_hitstop_t = 0.052
		_slashes.append({
			"from": hero_center + Vector2(28, randf_range(-18, 18)),
			"to": e_pos + Vector2(randf_range(-14, 14), randf_range(-14, 14)),
			"color": h.color,
			"life": 0.28,
			"max_life": 0.28
		})
		_spawn_impact_sparks(e_pos, Hades.GOLD if is_crit else Color(h.color), 9 if (is_crit or is_kill) else 5)

	var txt := ("暴击 %d！" % int(h.amount)) if is_crit else (str(h.amount) if int(h.amount) > 0 else str(h.source))
	if is_kill:
		txt += " 击杀！"
		if not _dying_enemies.has(uid):
			_dying_enemies[uid] = DEATH_DISSOLVE_DURATION
	_floaters.append({
		"pos": e_pos + Vector2(randf_range(-20, 20), -22.0 - float(idx % 4) * 15.0),
		"vel": Vector2(randf_range(-18.0, 18.0), -62.0 if (is_crit or is_kill) else -48.0),
		"text": txt,
		"color": Hades.GOLD if is_crit else h.color,
		"scale": 1.42 if (is_crit or is_kill) else 1.05,
		"life": 0.96,
		"max_life": 0.96
	})


func _trigger_enemy_action(act: Dictionary) -> void:
	var uid := int(act.enemy_uid)
	var hero_center := _hero_anchor()
	var ep := _enemy_center_by_uid(uid)
	_hero_flash = 0.16
	if not reduced_motion:
		_enemy_recoil[uid] = -18.0 # Enemy lunges left toward hero!
		_hero_lunge = -11.0 # Hero knocked back left
		_hero_squash_t = SQUASH_DURATION
		if run_ref != null and run_ref.ward > 0:
			_ward_ring_t = WARD_RING_DURATION
		_slashes.append({"from": ep, "to": hero_center, "color": Hades.CRIMSON, "life": 0.30, "max_life": 0.30})
		_spawn_impact_sparks(hero_center, Hades.AZURE if (run_ref != null and run_ref.ward > 0) else Hades.CRIMSON, 7)
	_floaters.append({
		"pos": hero_center + Vector2(0, -34.0),
		"vel": Vector2(0, -44.0),
		"text": str(act.label),
		"color": Hades.CRIMSON,
		"scale": 1.18,
		"life": 1.0,
		"max_life": 1.0
	})


func _spawn_impact_sparks(center: Vector2, col: Color, count: int) -> void:
	for k in range(count):
		var ang := (TAU * float(k) / float(maxi(1, count))) + randf_range(-0.4, 0.4)
		var spd := randf_range(75.0, 200.0)
		_sparks.append({
			"pos": center,
			"vel": Vector2(cos(ang), sin(ang)) * spd + Vector2(0, -25.0),
			"color": Color.WHITE if k == 0 else col,
			"radius": randf_range(2.6, 5.2),
			"life": randf_range(0.22, 0.36),
			"max_life": 0.36
		})


func _process(delta: float) -> void:
	var dt := minf(delta, 0.10)

	# Local micro hit-stop only briefly holds recoil/flash poses while keeping floaters & timers responsive
	var sim_dt := dt
	if _arena_hitstop_t > 0.0:
		_arena_hitstop_t = maxf(0.0, _arena_hitstop_t - dt)
		sim_dt = dt * 0.12

	_elapsed += sim_dt

	# Dispatch staggered combat impacts in real time
	for i in range(_pending_impacts.size() - 1, -1, -1):
		_pending_impacts[i].delay = float(_pending_impacts[i].delay) - dt
		if float(_pending_impacts[i].delay) <= 0.0:
			var item: Dictionary = _pending_impacts[i]
			_pending_impacts.remove_at(i)
			if str(item.kind) == "hit":
				_trigger_hit_impact(item.payload, int(item.idx))
			else:
				_trigger_enemy_action(item.payload)

	# Hero feel decay (snaps strictly to exact rest 0.0!)
	if _hero_flash > 0.0:
		_hero_flash = maxf(0.0, _hero_flash - sim_dt)
	if absf(_hero_lunge) > 0.05:
		_hero_lunge = move_toward(_hero_lunge, 0.0, sim_dt * 68.0)
	else:
		_hero_lunge = 0.0
	if _hero_squash_t > 0.0:
		_hero_squash_t = maxf(0.0, _hero_squash_t - sim_dt)
	if _ward_ring_t > 0.0:
		_ward_ring_t = maxf(0.0, _ward_ring_t - dt)
	if _heal_ring_t > 0.0:
		_heal_ring_t = maxf(0.0, _heal_ring_t - dt)

	# Smooth HP ghost-bar chase (StS2 / Hades II damage chunk readability!)
	if run_ref != null:
		var target_hhp := float(run_ref.hp)
		if _hero_hp_lag > target_hhp:
			_hero_hp_lag = maxf(target_hhp, _hero_hp_lag - maxf(24.0, (_hero_hp_lag - target_hhp) * 5.2) * dt)
		else:
			_hero_hp_lag = target_hhp
		for foe: Dictionary in run_ref.enemies:
			var uid := int(foe.uid)
			var thp := float(foe.hp)
			var cur := float(_enemy_hp_lag.get(uid, thp))
			if cur > thp:
				_enemy_hp_lag[uid] = maxf(thp, cur - maxf(28.0, (cur - thp) * 5.5) * dt)
			else:
				_enemy_hp_lag[uid] = thp

	# Enemy recoil / squash / flash / dissolve decay (all return cleanly to exact rest!)
	for uid in _enemy_flash.keys():
		var rem := float(_enemy_flash[uid]) - sim_dt
		if rem <= 0.0:
			_enemy_flash.erase(uid)
		else:
			_enemy_flash[uid] = rem
	for uid in _enemy_recoil.keys():
		var cur_r := move_toward(float(_enemy_recoil[uid]), 0.0, sim_dt * 82.0)
		if absf(cur_r) <= 0.05:
			_enemy_recoil.erase(uid)
		else:
			_enemy_recoil[uid] = cur_r
	for uid in _enemy_squash_t.keys():
		var rem := float(_enemy_squash_t[uid]) - sim_dt
		if rem <= 0.0:
			_enemy_squash_t.erase(uid)
		else:
			_enemy_squash_t[uid] = rem
	for uid in _dying_enemies.keys():
		var rem := float(_dying_enemies[uid]) - dt
		if rem <= 0.0:
			_dying_enemies.erase(uid)
		else:
			_dying_enemies[uid] = rem

	if _banner_life > 0.0:
		_banner_life = maxf(0.0, _banner_life - dt)

	# Advance curved rune volleys from lower board up into targets
	for i in range(_volleys.size() - 1, -1, -1):
		var v: Dictionary = _volleys[i]
		v.t = float(v.t) + dt
		var dur := maxf(0.05, float(v.dur))
		if float(v.t) >= dur:
			var dest := Vector2(v.p2)
			var col: Color = v.color
			_spawn_impact_sparks(dest, col, 4)
			if bool(v.to_hero):
				if int(v.color_idx) == Catalog.Gem.AZURE:
					_ward_ring_t = WARD_RING_DURATION
				else:
					_heal_ring_t = WARD_RING_DURATION
			else:
				var euid := int(v.enemy_uid)
				if euid >= 0:
					_enemy_flash[euid] = maxf(float(_enemy_flash.get(euid, 0.0)), 0.055)
					_enemy_recoil[euid] = maxf(float(_enemy_recoil.get(euid, 0.0)), 5.0)
			_volleys.remove_at(i)

	for i in range(_slashes.size() - 1, -1, -1):
		_slashes[i].life = float(_slashes[i].life) - dt
		if float(_slashes[i].life) <= 0.0:
			_slashes.remove_at(i)

	for i in range(_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _sparks[i]
		sp.life = float(sp.life) - dt
		if float(sp.life) <= 0.0:
			_sparks.remove_at(i)
			continue
		var vel := Vector2(sp.vel)
		vel.y += 280.0 * dt
		vel *= (1.0 - minf(0.9, dt * 3.5))
		sp.vel = vel
		sp.pos = Vector2(sp.pos) + vel * dt

	for i in range(_floaters.size() - 1, -1, -1):
		var fl: Dictionary = _floaters[i]
		fl.life = float(fl.life) - dt
		if float(fl.life) <= 0.0:
			_floaters.remove_at(i)
			continue
		var fv := Vector2(fl.vel)
		fv *= (1.0 - minf(0.9, dt * 2.4))
		fl.vel = fv
		fl.pos = Vector2(fl.pos) + fv * dt

	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if run_ref == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		for i in range(_enemy_rects.size()):
			if _enemy_rects[i].has_point(event.position) and i < run_ref.enemies.size() and int(run_ref.enemies[i].hp) > 0:
				run_ref.target_enemy_idx = i
				enemy_targeted.emit(i)
				queue_redraw()
				accept_event()
				return


func _ease_out_back(t: float) -> float:
	var x := clampf(t, 0.0, 1.0) - 1.0
	return 1.0 + 2.70158 * x * x * x + 1.70158 * x * x


func _bezier2(p0: Vector2, p1: Vector2, p2: Vector2, u: float) -> Vector2:
	var inv := 1.0 - u
	return inv * inv * p0 + 2.0 * inv * u * p1 + u * u * p2


func _squash_scale(rem_t: float) -> Vector2:
	if rem_t <= 0.0 or reduced_motion:
		return Vector2.ONE
	var prog := 1.0 - clampf(rem_t / SQUASH_DURATION, 0.0, 1.0)
	var amp := sin(prog * PI) * (1.0 - prog * 0.45)
	return Vector2(1.0 - 0.16 * amp, 1.0 + 0.16 * amp)


func _draw() -> void:
	if run_ref == null:
		return
	var rect := Rect2(Vector2.ZERO, size)
	var act_def: Dictionary = Catalog.ACTS[clampi(run_ref.act_index - 1, 0, Catalog.ACTS.size() - 1)]
	var bg_tex := _tex(str(act_def.backdrop))
	if bg_tex != null:
		draw_texture_rect(bg_tex, rect, false, Color(0.86, 0.84, 0.94, 1.0))
	else:
		draw_rect(rect, Hades.BG_OBSIDIAN, true)

	# Atmospheric bottom vignette + Frenzy crimson-gold edge glow
	draw_rect(Rect2(0, size.y * 0.72, size.x, size.y * 0.28), Color("#080610", 0.56), true)
	if run_ref.frenzy_turns_left > 0:
		var pulse := 0.22 + 0.14 * sin(_elapsed * 7.0)
		draw_rect(rect, Color(Hades.GOLD.r, Hades.GOLD.g, Hades.GOLD.b, pulse), false, 6.0)

	var unit_sz := clampf(minf(size.y * 0.52, size.x * 0.24), 78.0, 146.0)

	# --- HERO (Left Stage) ---
	var hdef := Catalog.hero_by_id(run_ref.hero_id)
	var bob := 0.0 if reduced_motion else sin(_elapsed * 2.6) * 3.0
	var hero_base := _hero_anchor() + Vector2(0.0, bob)
	var hero_pos := hero_base + Vector2(_hero_lunge if not reduced_motion else 0.0, 0.0)
	var h_scale := _squash_scale(_hero_squash_t)
	var h_draw_sz := Vector2(unit_sz * h_scale.x, unit_sz * h_scale.y)
	var hero_rect := Rect2(hero_pos - h_draw_sz * 0.5, h_draw_sz)
	var hero_rest_bottom := hero_base.y + unit_sz * 0.5

	# Ground rune shadow
	draw_circle(Vector2(hero_pos.x, hero_rest_bottom - 4.0), unit_sz * 0.36, Color("#040308", 0.55))
	var h_tex := _tex(str(hdef.portrait))
	if h_tex != null:
		var h_tint := Color(1.0, 0.35, 0.35) if _hero_flash > 0.0 else Color.WHITE
		draw_texture_rect(h_tex, hero_rect, false, h_tint)

	# Azure Ward Shield Ripple / Pearl Heal Aura
	if _ward_ring_t > 0.0 and not reduced_motion:
		var u := 1.0 - clampf(_ward_ring_t / WARD_RING_DURATION, 0.0, 1.0)
		var rad := lerpf(unit_sz * 0.34, unit_sz * 0.72, u)
		draw_arc(hero_pos, rad, 0, TAU, 32, Color(Hades.AZURE.r, Hades.AZURE.g, Hades.AZURE.b, (1.0 - u) * 0.90), 4.0 * (1.0 - u) + 1.0, true)
	if _heal_ring_t > 0.0 and not reduced_motion:
		var u := 1.0 - clampf(_heal_ring_t / WARD_RING_DURATION, 0.0, 1.0)
		var rad := lerpf(unit_sz * 0.32, unit_sz * 0.68, u)
		draw_arc(hero_pos, rad, 0, TAU, 32, Color(Hades.JADE.r, Hades.JADE.g, Hades.JADE.b, (1.0 - u) * 0.85), 3.5 * (1.0 - u) + 1.0, true)

	# Hero HP & Ward Bar (with smooth damage-drain ghost bar!)
	var bar_w := maxf(unit_sz * 1.15, 118.0)
	var bar_x := clampf(hero_base.x - bar_w * 0.5, 10.0, size.x * 0.45)
	var bar_y := minf(size.y - 34.0, hero_rest_bottom + 4.0)
	var h_ratio := float(run_ref.hp) / maxf(1.0, float(run_ref.max_hp))
	var h_lag_ratio := _hero_hp_lag / maxf(1.0, float(run_ref.max_hp))
	_draw_bar(Rect2(bar_x, bar_y, bar_w, 16.0), h_ratio, h_lag_ratio,
		Hades.CRIMSON, "%d / %d" % [run_ref.hp, run_ref.max_hp])
	if run_ref.ward > 0:
		var w_rect := Rect2(bar_x + bar_w + 6.0, bar_y - 2.0, 62.0, 20.0)
		draw_rect(w_rect, Color("#0f2842", 0.94), true)
		draw_rect(w_rect, Hades.AZURE, false, 2.0)
		draw_texture_rect(ICON_SHIELD, Rect2(w_rect.position + Vector2(4, 2), Vector2(16, 16)), false)
		draw_string(Hades.HEADING_FONT, w_rect.position + Vector2(23, 15), str(run_ref.ward), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#e0f7ff"))

	# --- ENEMIES (Right Stage) ---
	_enemy_rects.clear()
	var count := run_ref.enemies.size()
	for i in range(count):
		var foe: Dictionary = run_ref.enemies[i]
		var uid := int(foe.uid)
		var base_anchor := _enemy_anchor_by_index(i, count)
		var e_bob := 0.0 if reduced_motion else sin(_elapsed * 2.3 + float(i) * 1.7) * 3.5
		var esz := unit_sz * (1.16 if str(foe.tier) == "boss" else (1.05 if str(foe.tier) == "elite" else 0.92))
		var recoil_x := float(_enemy_recoil.get(uid, 0.0)) if not reduced_motion else 0.0
		var e_scale := _squash_scale(float(_enemy_squash_t.get(uid, 0.0)))
		var e_pos := Vector2(base_anchor.x + recoil_x, base_anchor.y + e_bob)
		var rest_rect := Rect2(base_anchor - Vector2(esz * 0.5, esz * 0.5), Vector2.ONE * esz)
		_enemy_rects.append(rest_rect)

		var alive := int(foe.hp) > 0
		var dying_rem := float(_dying_enemies.get(uid, 0.0))
		if not alive and dying_rem <= 0.0:
			continue

		var dissolve_alpha := 1.0
		if not alive:
			var du := clampf(dying_rem / DEATH_DISSOLVE_DURATION, 0.0, 1.0)
			dissolve_alpha = du
			e_pos.y -= (1.0 - du) * 18.0
			e_scale *= lerpf(0.65, 1.08, du)

		var draw_sz := Vector2(esz * e_scale.x, esz * e_scale.y)
		var er := Rect2(e_pos - draw_sz * 0.5, draw_sz)
		var rest_bottom := base_anchor.y + esz * 0.5

		var is_target := alive and (i == run_ref.target_enemy_idx)
		if is_target:
			draw_arc(Vector2(base_anchor.x, rest_bottom - 4.0), esz * 0.42, 0, TAU, 28, Hades.GOLD, 2.5)
		draw_circle(Vector2(e_pos.x, rest_bottom - 4.0), esz * 0.36, Color("#040308", 0.58 * dissolve_alpha))

		var etex := _tex(str(foe.portrait))
		if etex != null:
			var flash := float(_enemy_flash.get(uid, 0.0)) > 0.0
			var base_col := Color(foe.tint)
			var tint: Color = Color(2.2, 2.2, 2.2, dissolve_alpha) if flash else Color(base_col.r, base_col.g, base_col.b, dissolve_alpha)
			draw_texture_rect(etex, er, false, tint)

		if not alive:
			continue

		# Transparent Slay-the-Spire-2 Telegraphed Intent Pill above Enemy!
		var intent := run_ref.current_enemy_intent(foe)
		var steps := int(foe.steps_left)
		var urgent := steps <= 1
		var pill_txt := "%s · %d步%s" % [str(intent.label), steps, "！" if urgent else ""]
		var pill_w := maxf(104.0, Hades.HEADING_FONT.get_string_size(pill_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 18.0)
		var pill_r := Rect2(clampf(base_anchor.x - pill_w * 0.5, 6.0, size.x - pill_w - 6.0), maxf(6.0, rest_rect.position.y - 26.0), pill_w, 22.0)
		var pill_col := Color("#5c111e", 0.94) if urgent else Color("#1c1733", 0.92)
		var pill_rim := Hades.CRIMSON if urgent else Hades.BORDER_BRONZE
		draw_rect(pill_r, pill_col, true)
		draw_rect(pill_r, pill_rim, false, 2.0)
		draw_string(Hades.HEADING_FONT, pill_r.position + Vector2(9, 16), pill_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#fff5e6"))

		# Enemy HP Bar (with smooth ghost-drain trail!) + Statuses
		var ebw := maxf(esz * 1.05, 108.0)
		var ebx := clampf(base_anchor.x - ebw * 0.5, 6.0, size.x - ebw - 6.0)
		var eby := minf(size.y - 34.0, rest_bottom + 4.0)
		var eratio := float(foe.hp) / maxf(1.0, float(foe.max_hp))
		var elag := float(_enemy_hp_lag.get(uid, float(foe.hp))) / maxf(1.0, float(foe.max_hp))
		_draw_bar(Rect2(ebx, eby, ebw, 16.0), eratio, elag,
			Color("#dc2626"), "%d/%d" % [int(foe.hp), int(foe.max_hp)])
		var sx := ebx
		var sy := eby + 20.0
		if int(foe.ward) > 0:
			draw_texture_rect(ICON_SHIELD, Rect2(sx, sy, 14, 14), false)
			draw_string(Hades.HEADING_FONT, Vector2(sx + 16, sy + 12), str(int(foe.ward)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Hades.AZURE)
			sx += 38.0
		if int(foe.venom) > 0:
			draw_texture_rect(ICON_SKULL, Rect2(sx, sy, 14, 14), false)
			draw_string(Hades.HEADING_FONT, Vector2(sx + 16, sy + 12), str(int(foe.venom)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Hades.JADE)
			sx += 38.0
		if int(foe.vulnerable) > 0:
			draw_texture_rect(ICON_BOLT, Rect2(sx, sy, 14, 14), false)
			draw_string(Hades.HEADING_FONT, Vector2(sx + 16, sy + 12), str(int(foe.vulnerable)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Hades.VIOLET)

	# --- Curved Rune Volleys launched from Match-3 Board ---
	for v: Dictionary in _volleys:
		var raw_t := float(v.t)
		if raw_t < 0.0:
			continue
		var u := clampf(raw_t / maxf(0.05, float(v.dur)), 0.0, 1.0)
		# Ease-in-quad acceleration so bolts whip cleanly into targets!
		var eu := u * u * 0.45 + u * 0.55
		var tail_u := maxf(0.0, eu - 0.18)
		var mid_u := maxf(0.0, eu - 0.09)
		var head := _bezier2(Vector2(v.p0), Vector2(v.p1), Vector2(v.p2), eu)
		var midp := _bezier2(Vector2(v.p0), Vector2(v.p1), Vector2(v.p2), mid_u)
		var tail := _bezier2(Vector2(v.p0), Vector2(v.p1), Vector2(v.p2), tail_u)
		var col: Color = v.color
		var r := float(v.radius)
		draw_line(tail, midp, Color(col.r, col.g, col.b, 0.45), r * 0.8, true)
		draw_line(midp, head, Color(col.r, col.g, col.b, 0.90), r * 1.4, true)
		draw_circle(head, r * 1.45, Color(col.r, col.g, col.b, 0.45))
		draw_circle(head, r * 0.95, col)
		draw_circle(head, r * 0.45, Color.WHITE)

	# --- Slashes & Impact Sparks ---
	for sl: Dictionary in _slashes:
		var a := clampf(float(sl.life) / float(sl.max_life), 0.0, 1.0)
		var col: Color = sl.color
		draw_line(Vector2(sl.from), Vector2(sl.to), Color(col.r, col.g, col.b, a), 6.5 * a, true)
		draw_line(Vector2(sl.from), Vector2(sl.to), Color(1, 1, 1, a * 0.85), 2.5 * a, true)

	for sp: Dictionary in _sparks:
		var a := clampf(float(sp.life) / float(sp.max_life), 0.0, 1.0)
		var col: Color = sp.color
		var rad := float(sp.radius) * (0.4 + 0.6 * a)
		draw_circle(Vector2(sp.pos), rad, Color(col.r, col.g, col.b, a))

	# --- Overshoot Floating Damage Numbers ---
	for fl: Dictionary in _floaters:
		var a := clampf(float(fl.life) / float(fl.max_life), 0.0, 1.0)
		var age := 1.0 - a
		var pop := _ease_out_back(minf(1.0, age * 5.2))
		var px := int(round(18.0 * float(fl.scale) * maxf(0.75, pop)))
		var col: Color = fl.color
		var pos := Vector2(fl.pos)
		draw_string(Hades.DISPLAY_FONT, pos + Vector2(2, 2), str(fl.text), HORIZONTAL_ALIGNMENT_CENTER, -1, px, Color(0, 0, 0, a * 0.88))
		draw_string(Hades.DISPLAY_FONT, pos, str(fl.text), HORIZONTAL_ALIGNMENT_CENTER, -1, px, Color(col.r, col.g, col.b, a))

	# --- Center Announcement Banner (Totems / Frenzy / Evolutions) ---
	if _banner_life > 0.0 and not _banner_text.is_empty():
		var a := minf(1.0, _banner_life * 2.0)
		var bw := minf(size.x - 24.0, 480.0)
		var br := Rect2((size.x - bw) * 0.5, 8.0, bw, 30.0)
		draw_rect(br, Color("#140f24", 0.90 * a), true)
		draw_rect(br, Color(Hades.GOLD.r, Hades.GOLD.g, Hades.GOLD.b, a), false, 2.0)
		draw_string(Hades.HEADING_FONT, br.position + Vector2(0, 21), _banner_text, HORIZONTAL_ALIGNMENT_CENTER, bw, 14, Color(Hades.GOLD.r, Hades.GOLD.g, Hades.GOLD.b, a))


func _draw_bar(r: Rect2, ratio: float, lag_ratio: float, fill: Color, text: String) -> void:
	draw_rect(r, Color("#100d1c", 0.95), true)
	var lag_w := r.size.x * clampf(lag_ratio, 0.0, 1.0)
	var fw := r.size.x * clampf(ratio, 0.0, 1.0)
	if lag_w > fw + 1.0:
		draw_rect(Rect2(r.position, Vector2(lag_w, r.size.y)), Color("#fcd34d", 0.78), true)
	if fw > 1.0:
		draw_rect(Rect2(r.position, Vector2(fw, r.size.y)), fill, true)
		draw_rect(Rect2(r.position, Vector2(fw, r.size.y * 0.35)), Color(1, 1, 1, 0.22), true)
	draw_rect(r, Hades.BORDER_BRONZE, false, 1.5)
	draw_string(Hades.HEADING_FONT, r.position + Vector2(0, r.size.y - 3.0), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, Color.WHITE)
