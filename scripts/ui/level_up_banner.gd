extends Control
class_name LevelUpBanner

## Святковий банер підвищення рівня з золотим медальйоном, сяйвом, іскрами та переліком приросту характеристик

const SCENE_PATH: String = "res://ui/level_up_banner.tscn"
const ENTRANCE_SEC: float = 0.42
const TOTAL_DURATION_SEC: float = 7.0
const FADE_OUT_SEC: float = 0.85
const FADE_START_SEC: float = TOTAL_DURATION_SEC - FADE_OUT_SEC

var _crest_stage: Control = null
var _level_text_box: VBoxContainer = null
var _level_word_label: Label = null
var _level_num_label: Label = null
var _stat_gains_section: VBoxContainer = null
var _primary_ribbon: Control = null
var _primary_name_label: Label = null
var _primary_val_label: Label = null
var _secondary_stats_vbox: VBoxContainer = null

var _glow_canvas: _LevelUpGlowVFX = null
var _crest_canvas: _LevelUpCrestVFX = null
var _ribbon_bg_tex: GradientTexture2D = null
var _anim_tween: Tween = null
var _row_tweens: Array[Tween] = []
var _is_playing: bool = false
var _elapsed: float = 0.0
var _base_top: float = 42.0

static func instantiate_scene() -> LevelUpBanner:
	if ResourceLoader.exists(SCENE_PATH):
		var packed: PackedScene = load(SCENE_PATH) as PackedScene
		if packed != null:
			return packed.instantiate() as LevelUpBanner
	return LevelUpBanner.new()

func _ready() -> void:
	name = "LevelUpBanner"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bind_scene_nodes()
	_build_vfx_layers()
	_build_row_backdrop_texture()
	apply_localization()
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)
	hide()
	set_process(false)

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _bind_scene_nodes() -> void:
	_crest_stage = get_node_or_null("%CrestStage") as Control
	_level_text_box = get_node_or_null("%LevelTextBox") as VBoxContainer
	_level_word_label = get_node_or_null("%LevelWordLabel") as Label
	_level_num_label = get_node_or_null("%LevelNumLabel") as Label
	_stat_gains_section = get_node_or_null("%StatGainsSection") as VBoxContainer
	_primary_ribbon = get_node_or_null("%PrimaryRibbon") as Control
	_primary_name_label = get_node_or_null("%PrimaryNameLabel") as Label
	_primary_val_label = get_node_or_null("%PrimaryValLabel") as Label
	_secondary_stats_vbox = get_node_or_null("%SecondaryStatsVBox") as VBoxContainer

	if _level_word_label != null:
		_level_word_label.set_meta("ignore_text_scale", true)
	if _level_num_label != null:
		_level_num_label.set_meta("ignore_text_scale", true)

func _build_vfx_layers() -> void:
	if _crest_stage == null:
		return

	# 1. Адитивне золоте сяйво, промені, орбітальні шлейфи, астролябія й іскри
	_glow_canvas = _LevelUpGlowVFX.new()
	_glow_canvas.name = "GlowVFX"
	_glow_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glow_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add_mat: CanvasItemMaterial = CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_canvas.material = add_mat
	_crest_stage.add_child(_glow_canvas)
	_crest_stage.move_child(_glow_canvas, 0)

	# 2. Чіткий бронзово-золотий медальйон з орнаментом-ромбом (поверх сяйва, під текстом)
	_crest_canvas = _LevelUpCrestVFX.new()
	_crest_canvas.name = "CrestCoreVFX"
	_crest_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_crest_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crest_stage.add_child(_crest_canvas)
	if _level_text_box != null:
		_crest_stage.move_child(_crest_canvas, _level_text_box.get_index())

func _build_row_backdrop_texture() -> void:
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 0.82, 1.0])
	grad.colors = PackedColorArray([
		Color(0.05, 0.04, 0.03, 0.0),
		Color(0.06, 0.05, 0.038, 0.44),
		Color(0.08, 0.068, 0.045, 0.54),
		Color(0.06, 0.05, 0.038, 0.44),
		Color(0.05, 0.04, 0.03, 0.0)
	])
	_ribbon_bg_tex = GradientTexture2D.new()
	_ribbon_bg_tex.gradient = grad
	_ribbon_bg_tex.width = 360
	_ribbon_bg_tex.height = 4
	_ribbon_bg_tex.fill_from = Vector2(0.0, 0.5)
	_ribbon_bg_tex.fill_to = Vector2(1.0, 0.5)

func _on_language_changed(_locale: String) -> void:
	apply_localization()

func apply_localization() -> void:
	if _level_word_label != null:
		_level_word_label.text = LocalizationManager.t("LVL_UP_WORD")

func _process(delta: float) -> void:
	if not _is_playing:
		return
	_elapsed += delta
	if _glow_canvas != null:
		_glow_canvas.step_vfx(delta, _elapsed)
	if _crest_canvas != null:
		_crest_canvas.step_vfx(_elapsed)

	# Чітка 7-секундна шкала: повна видимість 6.15 с, потім плавне згасання 0.85 с
	if _elapsed >= TOTAL_DURATION_SEC:
		_is_playing = false
		set_process(false)
		hide()
		return
	if _elapsed >= FADE_START_SEC:
		var fade_p: float = clampf((_elapsed - FADE_START_SEC) / FADE_OUT_SEC, 0.0, 1.0)
		var ease_p: float = fade_p * fade_p
		modulate.a = 1.0 - ease_p
		offset_top = _base_top - (16.0 * ease_p)
		offset_bottom = offset_top + 368.0

## Запускає святкову анімацію підвищення рівня з переліком збільшених характеристик
func play_level_up(new_level: int, gains: Dictionary, shift_below_target_bar: bool = false) -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.hud_hidden:
		return

	apply_localization()
	if _level_num_label != null:
		_level_num_label.text = str(new_level)

	# Наповнюємо головний рядок (Очки характеристик) і список приросту параметрів
	var stat_pts: int = int(gains.get("stat_points", 0))
	var hp_gain: int = int(gains.get("max_health", 0))
	var mp_gain: int = int(gains.get("max_mana", 0))
	var atk_gain: int = int(gains.get("physical_damage", 0))
	var def_gain: int = int(gains.get("armor", 0))

	if _primary_ribbon != null:
		_primary_ribbon.visible = stat_pts > 0
		if _primary_name_label != null:
			_primary_name_label.text = LocalizationManager.t("LVL_UP_STAT_POINTS")
		if _primary_val_label != null:
			_primary_val_label.text = "+%d ▲" % stat_pts

	_clear_children(_secondary_stats_vbox)
	var rows_to_animate: Array[Control] = []
	if _primary_ribbon != null and _primary_ribbon.visible:
		rows_to_animate.append(_primary_ribbon)

	var stat_entries: Array[Dictionary] = [
		{"key": "LVL_UP_HP", "val": hp_gain},
		{"key": "LVL_UP_MP", "val": mp_gain},
		{"key": "LVL_UP_ATK", "val": atk_gain},
		{"key": "LVL_UP_DEF", "val": def_gain}
	]
	for entry: Dictionary in stat_entries:
		var delta_val: int = int(entry["val"])
		if delta_val <= 0:
			continue
		var row_ctrl: Control = _build_secondary_stat_row(LocalizationManager.t(str(entry["key"])), delta_val)
		_secondary_stats_vbox.add_child(row_ctrl)
		rows_to_animate.append(row_ctrl)

	# Скидаємо та готуємо стартові стани анімації
	_base_top = 104.0 if shift_below_target_bar else 42.0
	offset_top = _base_top
	offset_bottom = _base_top + 368.0
	modulate.a = 1.0
	show()

	_is_playing = true
	_elapsed = 0.0
	set_process(true)
	if _glow_canvas != null:
		_glow_canvas.reset_vfx()

	if _crest_stage != null:
		_crest_stage.pivot_offset = _crest_stage.size * 0.5
		_crest_stage.scale = Vector2(0.42, 0.42)
		_crest_stage.modulate.a = 0.0

	for r: Control in rows_to_animate:
		r.modulate.a = 0.0

	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	for old_tw: Tween in _row_tweens:
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()
	_row_tweens.clear()

	# 1. Ефектна поява золотого медальйона (0.00 -> 0.42 с)
	if _crest_stage != null:
		_anim_tween = create_tween()
		_anim_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_anim_tween.set_parallel(true)
		_anim_tween.tween_property(_crest_stage, "scale", Vector2(1.0, 1.0), ENTRANCE_SEC).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_anim_tween.tween_property(_crest_stage, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# 2. Почергова поява рядків характеристик із золотими стрілками ▲
	var delay_acc: float = 0.22
	for r: Control in rows_to_animate:
		var row_tw: Tween = create_tween()
		row_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		row_tw.tween_interval(delay_acc)
		row_tw.tween_property(r, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_row_tweens.append(row_tw)
		delay_acc += 0.09

func _build_secondary_stat_row(stat_label: String, delta_val: int) -> Control:
	var holder: Control = Control.new()
	holder.custom_minimum_size = Vector2(400.0, 26.0)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if _ribbon_bg_tex != null:
		var bg: TextureRect = TextureRect.new()
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.texture = _ribbon_bg_tex
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(bg)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 72.0
	hbox.offset_right = -72.0
	hbox.add_theme_constant_override("separation", 16)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(hbox)

	var name_lbl: Label = Label.new()
	name_lbl.text = stat_label
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.add_theme_font_size_override("font_size", 15)
	name_lbl.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82, 0.96))
	name_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 0.95))
	name_lbl.add_theme_constant_override("outline_size", 4)
	hbox.add_child(name_lbl)

	var val_lbl: Label = Label.new()
	val_lbl.text = "%d ▲" % delta_val
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	val_lbl.add_theme_font_size_override("font_size", 16)
	val_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44, 1.0))
	val_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 0.95))
	val_lbl.add_theme_constant_override("outline_size", 4)
	hbox.add_child(val_lbl)

	return holder

func _clear_children(container: Node) -> void:
	if container == null:
		return
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


# ==============================================================================
# ВНУТРІШНІЙ АДИТИВНИЙ ШАР СЯЙВА (СОНЯЧНІ ПРОМЕНІ, АСТРОЛЯБІЯ, КОМЕТИ, ІСКРИ)
# ==============================================================================
class _LevelUpGlowVFX extends Control:
	var _t: float = 0.0
	var _radial_tex: GradientTexture2D = null
	var _embers: Array[Dictionary] = []

	func _ready() -> void:
		var g: Gradient = Gradient.new()
		g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
		g.offsets = PackedFloat32Array([0.0, 0.25, 0.55, 0.82, 1.0])
		g.colors = PackedColorArray([
			Color(1.0, 0.96, 0.72, 0.92),
			Color(1.0, 0.82, 0.34, 0.52),
			Color(0.95, 0.62, 0.16, 0.20),
			Color(0.85, 0.44, 0.08, 0.05),
			Color(0.80, 0.38, 0.05, 0.0)
		])
		_radial_tex = GradientTexture2D.new()
		_radial_tex.gradient = g
		_radial_tex.width = 256
		_radial_tex.height = 256
		_radial_tex.fill = GradientTexture2D.FILL_RADIAL
		_radial_tex.fill_from = Vector2(0.5, 0.5)
		_radial_tex.fill_to = Vector2(0.5, 0.0)
		reset_vfx()

	func reset_vfx() -> void:
		_t = 0.0
		_embers.clear()
		for i: int in range(34):
			var ang: float = randf() * TAU
			_embers.append({
				"angle": ang,
				"radius": randf_range(58.0, 118.0),
				"speed_r": randf_range(12.0, 34.0),
				"speed_a": randf_range(-0.45, 0.45),
				"size": randf_range(1.4, 3.4),
				"phase": randf() * TAU
			})
		queue_redraw()

	func step_vfx(delta: float, elapsed: float) -> void:
		_t = elapsed
		for e: Dictionary in _embers:
			e["radius"] = float(e["radius"]) + float(e["speed_r"]) * delta
			e["angle"] = float(e["angle"]) + float(e["speed_a"]) * delta
			if float(e["radius"]) > 175.0:
				e["radius"] = randf_range(58.0, 82.0)
				e["angle"] = randf() * TAU
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var pulse: float = 0.92 + 0.08 * sin(_t * 3.6)

		# 1. М'яка багатошарова золота аура + горизонтальний відблиск
		if _radial_tex != null:
			var outer_r: float = 175.0 * pulse
			draw_texture_rect(_radial_tex, Rect2(c - Vector2(outer_r, outer_r), Vector2(outer_r * 2.0, outer_r * 2.0)), false, Color(1.0, 0.88, 0.55, 0.72))
			var flare_w: float = 215.0 * pulse
			var flare_h: float = 24.0
			draw_texture_rect(_radial_tex, Rect2(c - Vector2(flare_w, flare_h), Vector2(flare_w * 2.0, flare_h * 2.0)), false, Color(1.0, 0.94, 0.68, 0.65))

		# 2. 72 тонкі сонячні промені навколо медальйона
		var ray_count: int = 72
		var base_rot: float = _t * 0.14
		for i: int in range(ray_count):
			var ang: float = base_rot + (float(i) / float(ray_count)) * TAU
			var is_major: bool = (i % 6) == 0
			var is_mid: bool = (i % 2) == 0
			var shimmer: float = 0.75 + 0.25 * sin(_t * 4.0 + float(i) * 0.9)
			var r_in: float = 58.0
			var r_out: float = (128.0 if is_major else (106.0 if is_mid else 88.0)) * shimmer
			var alpha: float = (0.58 if is_major else (0.34 if is_mid else 0.18)) * pulse
			var width: float = 2.0 if is_major else 1.1
			var dir: Vector2 = Vector2(cos(ang), sin(ang))
			draw_line(c + dir * r_in, c + dir * r_out, Color(1.0, 0.90, 0.54, alpha), width, true)

		# 3. Концентричні астролябійні кільця зі шкалами (плавне зустрічне обертання)
		draw_arc(c, 84.0, 0.0, TAU, 72, Color(1.0, 0.86, 0.46, 0.32), 1.2, true)
		draw_arc(c, 102.0, 0.0, TAU, 84, Color(1.0, 0.82, 0.38, 0.24), 1.0, true)

		var tick_count: int = 72
		for i: int in range(tick_count):
			var ang: float = -_t * 0.22 + (float(i) / float(tick_count)) * TAU
			var dir: Vector2 = Vector2(cos(ang), sin(ang))
			var tick_len: float = 7.0 if (i % 6) == 0 else 3.5
			draw_line(c + dir * 98.0, c + dir * (98.0 + tick_len), Color(1.0, 0.88, 0.50, 0.35), 1.0, true)

		var dot_count: int = 36
		for i: int in range(dot_count):
			var ang: float = _t * 0.18 + (float(i) / float(dot_count)) * TAU
			var pos: Vector2 = c + Vector2(cos(ang), sin(ang)) * 114.0
			draw_circle(pos, 1.3, Color(1.0, 0.92, 0.64, 0.32))

		# 4. Дві золоті еліптичні дуги-шлейфи (як у референсі)
		_draw_comet_arc(c, 185.0, 74.0, -0.34, _t * 0.6, Color(1.0, 0.72, 0.28, 0.36))
		_draw_comet_arc(c, 170.0, 62.0, 0.42, -_t * 0.5 + 1.8, Color(1.0, 0.82, 0.42, 0.28))

		# 5. Стартова ударна хвиля сяйва (перші 0.65 с)
		if _t < 0.65:
			var prog: float = clampf(_t / 0.65, 0.0, 1.0)
			var ease_p: float = 1.0 - pow(1.0 - prog, 3.0)
			var wave_r: float = lerpf(52.0, 170.0, ease_p)
			var wave_a: float = (1.0 - prog) * 0.85
			draw_arc(c, wave_r, 0.0, TAU, 72, Color(1.0, 0.94, 0.66, wave_a), lerpf(4.0, 1.0, prog), true)

		# 6. Мерехтливі золоті іскри
		for e: Dictionary in _embers:
			var r: float = float(e["radius"])
			var a: float = float(e["angle"])
			var pos: Vector2 = c + Vector2(cos(a), sin(a)) * r
			var life_fade: float = clampf(1.0 - ((r - 58.0) / 117.0), 0.0, 1.0)
			var tw: float = 0.55 + 0.45 * sin(_t * 7.0 + float(e["phase"]))
			var sz: float = float(e["size"]) * (0.7 + 0.3 * tw)
			draw_circle(pos, sz, Color(1.0, 0.93, 0.66, life_fade * tw * 0.85))

	func _draw_comet_arc(center: Vector2, rx: float, ry: float, tilt: float, phase: float, col: Color) -> void:
		var segs: int = 36
		var prev_pt: Vector2 = Vector2.ZERO
		var ct: float = cos(tilt)
		var st: float = sin(tilt)
		for i: int in range(segs + 1):
			var frac: float = float(i) / float(segs)
			var ang: float = phase + frac * PI * 1.15
			var lx: float = cos(ang) * rx
			var ly: float = sin(ang) * ry
			var pt: Vector2 = center + Vector2(lx * ct - ly * st, lx * st + ly * ct)
			if i > 0:
				var arc_fade: float = sin(frac * PI)
				draw_line(prev_pt, pt, Color(col.r, col.g, col.b, col.a * arc_fade), 1.8 * arc_fade + 0.5, true)
			prev_pt = pt


# ==============================================================================
# ВНУТРІШНІЙ ШАР МЕДАЛЬЙОНА (ТЕМНИЙ ДИСК, ПОДВІЙНИЙ ЗОЛОТИЙ ОБІД ТА ОРНАМЕНТ-РОМБ)
# ==============================================================================
class _LevelUpCrestVFX extends Control:
	var _t: float = 0.0

	func step_vfx(elapsed: float) -> void:
		_t = elapsed
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r_outer: float = 62.0
		var r_inner: float = 55.0

		# 1. Глибокий темно-бронзовий внутрішній диск (щоб золотий номер рівня читався ідеально)
		draw_circle(c, r_outer, Color(0.08, 0.065, 0.042, 0.94))
		draw_circle(c, r_inner - 2.0, Color(0.14, 0.11, 0.062, 0.72))

		# М'який внутрішній діагональний відблиск усередині медальйона
		var shine_shift: float = sin(_t * 2.2) * 4.0
		draw_line(c + Vector2(-34.0, -24.0 + shine_shift), c + Vector2(34.0, 24.0 + shine_shift), Color(0.95, 0.78, 0.36, 0.16), 18.0, true)

		# 2. Подвійний золотий металевий обід
		draw_arc(c, r_outer, 0.0, TAU, 72, Color(1.0, 0.92, 0.62, 0.98), 3.2, true)
		draw_arc(c, r_outer - 3.0, 0.0, TAU, 72, Color(0.76, 0.58, 0.24, 0.85), 1.4, true)
		draw_arc(c, r_inner, 0.0, TAU, 72, Color(0.96, 0.86, 0.56, 0.78), 1.4, true)

		# 3. Вписаний геральдичний ромб-чотирилисник (4 плавні дуги + 4 золоті вершини)
		var tip_r: float = r_outer + 3.0
		var tips: Array[Vector2] = [
			c + Vector2(0.0, -tip_r),
			c + Vector2(tip_r, 0.0),
			c + Vector2(0.0, tip_r),
			c + Vector2(-tip_r, 0.0)
		]
		var corners: Array[Vector2] = [
			c + Vector2(35.0, -35.0),
			c + Vector2(35.0, 35.0),
			c + Vector2(-35.0, 35.0),
			c + Vector2(-35.0, -35.0)
		]
		for i: int in range(4):
			var p0: Vector2 = tips[i]
			var p2: Vector2 = tips[(i + 1) % 4]
			var ctrl: Vector2 = corners[i]
			_draw_quad_bezier(p0, ctrl, p2, Color(0.98, 0.90, 0.66, 0.86), 1.6)
			# Маленькі золоті ромбики у 4 сторонах світу
			_draw_small_diamond(p0, 5.2, Color(1.0, 0.95, 0.75, 1.0))

	func _draw_quad_bezier(p0: Vector2, p1: Vector2, p2: Vector2, col: Color, width: float) -> void:
		var steps: int = 16
		var prev: Vector2 = p0
		for s: int in range(1, steps + 1):
			var u: float = float(s) / float(steps)
			var inv: float = 1.0 - u
			var pt: Vector2 = (inv * inv) * p0 + (2.0 * inv * u) * p1 + (u * u) * p2
			draw_line(prev, pt, col, width, true)
			prev = pt

	func _draw_small_diamond(pos: Vector2, radius: float, col: Color) -> void:
		var pts: PackedVector2Array = PackedVector2Array([
			pos + Vector2(0.0, -radius),
			pos + Vector2(radius * 0.72, 0.0),
			pos + Vector2(0.0, radius),
			pos + Vector2(-radius * 0.72, 0.0)
		])
		draw_colored_polygon(pts, col)
