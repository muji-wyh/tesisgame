extends Control
## Upper-Half Slay-the-Spire-2 × Hades II Tactical Battle Stage.
## Displays Act backdrop, Hero portrait + HP/Ward/Frenzy, 1–3 Enemies with clickable target ring,
## transparent Telegraphed Intents (Attack/Multi/Lock/Curse + step countdown), floating damage numbers,
## slash/bolt projectiles, and active Totem glow bar.

signal enemy_targeted(index: int)

const Catalog = preload("res://scripts/sanctum/core/sanctum_catalog.gd")
const RunState = preload("res://scripts/sanctum/core/run_state.gd")
const Hades = preload("res://scripts/sanctum/ui/hades_theme.gd")

const ICON_SHIELD := preload("res://assets/sanctum/art/icons/icon_shield.webp")
const ICON_SKULL := preload("res://assets/sanctum/art/icons/icon_skull.webp")
const ICON_BOLT := preload("res://assets/sanctum/art/icons/icon_bolt.webp")

var run_ref: RunState
var reduced_motion: bool = false
var _backdrop_cache: Dictionary = {}
var _portrait_cache: Dictionary = {}
var _enemy_rects: Array[Rect2] = []
var _floaters: Array[Dictionary] = [] # {pos, text, color, scale, life, max_life}
var _slashes: Array[Dictionary] = [] # {from, to, color, life, max_life}
var _banner_text: String = ""
var _banner_life: float = 0.0
var _elapsed: float = 0.0
var _hero_flash: float = 0.0
var _enemy_flash: Dictionary = {} # uid -> float


func bind(r: RunState) -> void:
	run_ref = r
	_floaters.clear()
	_slashes.clear()
	_banner_text = ""
	_banner_life = 0.0
	queue_redraw()


func _tex(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if not _portrait_cache.has(path):
		_portrait_cache[path] = load(path)
	return _portrait_cache[path]


func play_combat_report(report: Dictionary) -> void:
	if run_ref == null:
		return
	var hero_center := Vector2(size.x * 0.18, size.y * 0.56)
	var hits: Array = report.get("hit_events", [])
	for idx in range(hits.size()):
		var h: Dictionary = hits[idx]
		var e_pos := _enemy_center_by_uid(int(h.enemy_uid))
		_enemy_flash[int(h.enemy_uid)] = 0.22
		if not reduced_motion:
			_slashes.append({
				"from": hero_center + Vector2(30, randf_range(-20, 20)),
				"to": e_pos + Vector2(randf_range(-16, 16), randf_range(-16, 16)),
				"color": h.color, "life": 0.30, "max_life": 0.30
			})
		var txt := ("暴击 %d！" % int(h.amount)) if bool(h.crit) else (str(h.amount) if int(h.amount) > 0 else str(h.source))
		if bool(h.killed):
			txt += " 击杀！"
		_floaters.append({
			"pos": e_pos + Vector2(randf_range(-24, 24), -24.0 - float(idx % 4) * 16.0),
			"text": txt, "color": Hades.GOLD if bool(h.crit) else h.color,
			"scale": 1.35 if bool(h.crit) else 1.0,
			"life": 0.95, "max_life": 0.95
		})
	var e_acts: Array = report.get("enemy_actions", [])
	if not e_acts.is_empty():
		_hero_flash = 0.26
		for act: Dictionary in e_acts:
			var ep := _enemy_center_by_uid(int(act.enemy_uid))
			if not reduced_motion:
				_slashes.append({"from": ep, "to": hero_center, "color": Hades.CRIMSON, "life": 0.34, "max_life": 0.34})
			_floaters.append({
				"pos": hero_center + Vector2(0, -34),
				"text": str(act.label), "color": Hades.CRIMSON, "scale": 1.15,
				"life": 1.0, "max_life": 1.0
			})
	var anns: Array = report.get("announcements", [])
	if not anns.is_empty():
		_banner_text = "  •  ".join(anns.slice(0, 2))
		_banner_life = 2.1
	queue_redraw()


func _enemy_center_by_uid(uid: int) -> Vector2:
	if run_ref == null:
		return Vector2(size.x * 0.72, size.y * 0.54)
	for i in range(run_ref.enemies.size()):
		if int(run_ref.enemies[i].uid) == uid and i < _enemy_rects.size():
			return _enemy_rects[i].get_center()
	return Vector2(size.x * 0.72, size.y * 0.54)


func _process(delta: float) -> void:
	_elapsed += delta
	if _hero_flash > 0.0:
		_hero_flash = maxf(0.0, _hero_flash - delta)
	for uid in _enemy_flash.keys():
		_enemy_flash[uid] = maxf(0.0, float(_enemy_flash[uid]) - delta)
	if _banner_life > 0.0:
		_banner_life = maxf(0.0, _banner_life - delta)
	for i in range(_slashes.size() - 1, -1, -1):
		_slashes[i].life = float(_slashes[i].life) - delta
		if float(_slashes[i].life) <= 0.0:
			_slashes.remove_at(i)
	for i in range(_floaters.size() - 1, -1, -1):
		_floaters[i].life = float(_floaters[i].life) - delta
		_floaters[i].pos = Vector2(_floaters[i].pos) + Vector2(0, -34.0 * delta)
		if float(_floaters[i].life) <= 0.0:
			_floaters.remove_at(i)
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

	var compact := size.x < 520.0
	var unit_sz := clampf(minf(size.y * 0.52, size.x * 0.24), 78.0, 146.0)

	# --- HERO (Left Stage) ---
	var hdef := Catalog.hero_by_id(run_ref.hero_id)
	var bob := 0.0 if reduced_motion else sin(_elapsed * 2.6) * 3.0
	var hero_pos := Vector2(size.x * (0.20 if compact else 0.19), size.y * 0.54 + bob)
	var hero_rect := Rect2(hero_pos - Vector2(unit_sz * 0.5, unit_sz * 0.5), Vector2.ONE * unit_sz)
	# Ground rune shadow
	draw_circle(Vector2(hero_pos.x, hero_rect.end.y - 4.0), unit_sz * 0.36, Color("#040308", 0.55))
	var h_tex := _tex(str(hdef.portrait))
	if h_tex != null:
		var h_tint := Color(1.0, 0.35, 0.35) if _hero_flash > 0.0 else Color.WHITE
		draw_texture_rect(h_tex, hero_rect, false, h_tint)

	# Hero HP & Ward Bar
	var bar_w := maxf(unit_sz * 1.15, 118.0)
	var bar_x := clampf(hero_pos.x - bar_w * 0.5, 10.0, size.x * 0.45)
	var bar_y := minf(size.y - 34.0, hero_rect.end.y + 4.0)
	_draw_bar(Rect2(bar_x, bar_y, bar_w, 16.0), float(run_ref.hp) / maxf(1.0, float(run_ref.max_hp)),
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
	var span_start := size.x * (0.50 if count >= 2 else 0.64)
	var span_end := size.x * 0.90
	for i in range(count):
		var foe: Dictionary = run_ref.enemies[i]
		var ex := lerpf(span_start, span_end, 0.5 if count == 1 else float(i) / float(count - 1))
		var e_bob := 0.0 if reduced_motion else sin(_elapsed * 2.3 + float(i) * 1.7) * 3.5
		var esz := unit_sz * (1.16 if str(foe.tier) == "boss" else (1.05 if str(foe.tier) == "elite" else 0.92))
		var e_pos := Vector2(ex, size.y * 0.54 + e_bob)
		var er := Rect2(e_pos - Vector2(esz * 0.5, esz * 0.5), Vector2.ONE * esz)
		_enemy_rects.append(er)
		if int(foe.hp) <= 0:
			continue

		var is_target := (i == run_ref.target_enemy_idx)
		if is_target:
			draw_arc(Vector2(ex, er.end.y - 4.0), esz * 0.42, 0, TAU, 28, Hades.GOLD, 2.5)
		draw_circle(Vector2(ex, er.end.y - 4.0), esz * 0.36, Color("#040308", 0.58))

		var etex := _tex(str(foe.portrait))
		if etex != null:
			var flash := float(_enemy_flash.get(int(foe.uid), 0.0)) > 0.0
			var tint: Color = Color(1.8, 1.8, 1.8) if flash else Color(foe.tint)
			draw_texture_rect(etex, er, false, tint)

		# Transparent Slay-the-Spire-2 Telegraphed Intent Pill above Enemy!
		var intent := run_ref.current_enemy_intent(foe)
		var steps := int(foe.steps_left)
		var urgent := steps <= 1
		var pill_txt := "%s · %d步%s" % [str(intent.label), steps, "！" if urgent else ""]
		var pill_w := maxf(104.0, Hades.HEADING_FONT.get_string_size(pill_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 18.0)
		var pill_r := Rect2(clampf(ex - pill_w * 0.5, 6.0, size.x - pill_w - 6.0), maxf(6.0, er.position.y - 26.0), pill_w, 22.0)
		var pill_col := Color("#5c111e", 0.94) if urgent else Color("#1c1733", 0.92)
		var pill_rim := Hades.CRIMSON if urgent else Hades.BORDER_BRONZE
		draw_rect(pill_r, pill_col, true)
		draw_rect(pill_r, pill_rim, false, 2.0)
		draw_string(Hades.HEADING_FONT, pill_r.position + Vector2(9, 16), pill_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#fff5e6"))

		# Enemy Name + HP Bar + Statuses (Ward / Venom / Vulnerable)
		var ebw := maxf(esz * 1.05, 108.0)
		var ebx := clampf(ex - ebw * 0.5, 6.0, size.x - ebw - 6.0)
		var eby := minf(size.y - 34.0, er.end.y + 4.0)
		_draw_bar(Rect2(ebx, eby, ebw, 16.0), float(foe.hp) / maxf(1.0, float(foe.max_hp)),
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

	# --- Slashes & Projectiles ---
	for sl: Dictionary in _slashes:
		var a := clampf(float(sl.life) / float(sl.max_life), 0.0, 1.0)
		var col: Color = sl.color
		draw_line(Vector2(sl.from), Vector2(sl.to), Color(col.r, col.g, col.b, a), 6.0 * a, true)
		draw_line(Vector2(sl.from), Vector2(sl.to), Color(1, 1, 1, a * 0.8), 2.5 * a, true)

	# --- Floating Damage Numbers ---
	for fl: Dictionary in _floaters:
		var a := clampf(float(fl.life) / float(fl.max_life), 0.0, 1.0)
		var px := int(round(18.0 * float(fl.scale)))
		var col: Color = fl.color
		draw_string(Hades.DISPLAY_FONT, Vector2(fl.pos) + Vector2(2, 2), str(fl.text), HORIZONTAL_ALIGNMENT_CENTER, -1, px, Color(0, 0, 0, a * 0.85))
		draw_string(Hades.DISPLAY_FONT, Vector2(fl.pos), str(fl.text), HORIZONTAL_ALIGNMENT_CENTER, -1, px, Color(col.r, col.g, col.b, a))

	# --- Center Announcement Banner (Totems / Frenzy / Evolutions) ---
	if _banner_life > 0.0 and not _banner_text.is_empty():
		var a := minf(1.0, _banner_life * 2.0)
		var bw := minf(size.x - 24.0, 480.0)
		var br := Rect2((size.x - bw) * 0.5, 8.0, bw, 30.0)
		draw_rect(br, Color("#140f24", 0.90 * a), true)
		draw_rect(br, Color(Hades.GOLD.r, Hades.GOLD.g, Hades.GOLD.b, a), false, 2.0)
		draw_string(Hades.HEADING_FONT, br.position + Vector2(0, 21), _banner_text, HORIZONTAL_ALIGNMENT_CENTER, bw, 14, Color(Hades.GOLD.r, Hades.GOLD.g, Hades.GOLD.b, a))


func _draw_bar(r: Rect2, ratio: float, fill: Color, text: String) -> void:
	draw_rect(r, Color("#100d1c", 0.95), true)
	var fw := r.size.x * clampf(ratio, 0.0, 1.0)
	if fw > 1.0:
		draw_rect(Rect2(r.position, Vector2(fw, r.size.y)), fill, true)
		draw_rect(Rect2(r.position, Vector2(fw, r.size.y * 0.35)), Color(1, 1, 1, 0.22), true)
	draw_rect(r, Hades.BORDER_BRONZE, false, 1.5)
	draw_string(Hades.HEADING_FONT, r.position + Vector2(0, r.size.y - 3.0), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, Color.WHITE)
