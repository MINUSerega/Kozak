extends Control
class_name RegionBanner

## Кінематографічний ААА-банер відкриття/переходу між регіонами безшовного світу.
## Повністю ігнорує кліки миші, використовує пір'яну ink-wash підкладку та золоті орнаментальні лінії.

const FADE_IN_SEC: float = 0.44
const HOLD_SEC: float = 2.40
const FADE_OUT_SEC: float = 0.76
const TOTAL_SEC: float = FADE_IN_SEC + HOLD_SEC + FADE_OUT_SEC
const REGION_COOLDOWN_SEC: float = 10.0

var _backdrop: TextureRect = null
var _top_rule: TextureRect = null
var _bottom_rule: TextureRect = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _elapsed: float = 0.0
var _active: bool = false
var _last_shown_by_region: Dictionary = {}

func _ready() -> void:
	name = "RegionBanner"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -310.0
	offset_right = 310.0
	offset_top = 82.0
	offset_bottom = 166.0
	hide()
	set_process(false)
	_build_visuals()

func _build_visuals() -> void:
	# 1. М'яка горизонтальна ink-wash віньєтка, що плавно розчиняється по краях
	_backdrop = TextureRect.new()
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	var bg_grad: Gradient = Gradient.new()
	bg_grad.offsets = PackedFloat32Array([0.0, 0.22, 0.50, 0.78, 1.0])
	bg_grad.colors = PackedColorArray([
		Color(0.05, 0.04, 0.035, 0.0),
		Color(0.05, 0.04, 0.035, 0.62),
		Color(0.05, 0.04, 0.035, 0.74),
		Color(0.05, 0.04, 0.035, 0.62),
		Color(0.05, 0.04, 0.035, 0.0)
	])
	var bg_tex: GradientTexture2D = GradientTexture2D.new()
	bg_tex.gradient = bg_grad
	bg_tex.width = 256
	bg_tex.height = 8
	bg_tex.fill_from = Vector2(0.0, 0.5)
	bg_tex.fill_to = Vector2(1.0, 0.5)
	_backdrop.texture = bg_tex
	add_child(_backdrop)

	# 2. Верхня та нижня орнаментальні золоті лінії (розходяться від центру при появі)
	_top_rule = _make_rule_line(6.0)
	add_child(_top_rule)
	_bottom_rule = _make_rule_line(76.0)
	add_child(_bottom_rule)

	# 3. Заголовок та підзаголовок регіону
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.offset_top = 12.0
	vbox.offset_bottom = -12.0
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 2)
	add_child(vbox)

	_title_label = Label.new()
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bold_f: Font = UIPalette.get_bold_font()
	if bold_f != null:
		_title_label.add_theme_font_override("font", bold_f)
	_title_label.add_theme_font_size_override("font_size", 26)
	_title_label.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	_title_label.add_theme_color_override("font_outline_color", Color(0.03, 0.025, 0.02, 0.98))
	_title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.80))
	_title_label.add_theme_constant_override("outline_size", 5)
	_title_label.add_theme_constant_override("shadow_offset_x", 0)
	_title_label.add_theme_constant_override("shadow_offset_y", 2)
	vbox.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_size_override("font_size", 14)
	_subtitle_label.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	_subtitle_label.add_theme_color_override("font_outline_color", Color(0.03, 0.025, 0.02, 0.96))
	_subtitle_label.add_theme_constant_override("outline_size", 3)
	vbox.add_child(_subtitle_label)

func _make_rule_line(y_pos: float) -> TextureRect:
	var line: TextureRect = TextureRect.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_preset(Control.PRESET_TOP_WIDE)
	line.offset_left = 48.0
	line.offset_right = -48.0
	line.offset_top = y_pos
	line.offset_bottom = y_pos + 2.0
	line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	line.stretch_mode = TextureRect.STRETCH_SCALE
	line.pivot_offset = Vector2(262.0, 1.0)

	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.25, 0.50, 0.75, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.86, 0.50, 0.0),
		Color(0.88, 0.72, 0.38, 0.70),
		Color(1.0, 0.90, 0.58, 0.96),
		Color(0.88, 0.72, 0.38, 0.70),
		Color(1.0, 0.86, 0.50, 0.0)
	])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256
	tex.height = 2
	tex.fill_from = Vector2(0.0, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	line.texture = tex
	return line

## Показує банер переходу в новий регіон світу (із захистом від спаму на межі зон)
func show_region(region_id: String, title_text: String, subtitle_text: String, danger_tier: int, has_target_bar: bool) -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.hud_hidden:
		return

	var now_sec: float = float(Time.get_ticks_msec()) * 0.001
	var prev_sec: float = float(_last_shown_by_region.get(region_id, -999.0))
	if now_sec - prev_sec < REGION_COOLDOWN_SEC:
		return
	_last_shown_by_region[region_id] = now_sec

	var top_y: float = 126.0 if has_target_bar else 82.0
	offset_top = top_y
	offset_bottom = top_y + 84.0

	var title_col: Color = UIPalette.GOLD_BRIGHT
	var rule_tint: Color = Color(1.0, 0.94, 0.78, 1.0)
	var sub_col: Color = UIPalette.TEXT_SECONDARY
	match danger_tier:
		0: # Безпечна зона
			title_col = Color(0.96, 0.88, 0.66, 1.0)
			rule_tint = Color(0.95, 0.84, 0.55, 1.0)
			sub_col = Color(0.76, 0.88, 0.72, 0.96)
		1: # Узлісся
			title_col = UIPalette.GOLD_BRIGHT
			rule_tint = Color(0.98, 0.80, 0.44, 1.0)
			sub_col = Color(0.88, 0.82, 0.72, 0.95)
		2: # Темний бір
			title_col = Color(1.0, 0.76, 0.48, 1.0)
			rule_tint = Color(0.96, 0.58, 0.34, 1.0)
			sub_col = Color(0.92, 0.74, 0.62, 0.96)
		_: # Лігво Рейд-Боса
			title_col = Color(1.0, 0.44, 0.36, 1.0)
			rule_tint = Color(0.96, 0.32, 0.26, 1.0)
			sub_col = Color(0.98, 0.78, 0.52, 0.98)

	if _title_label != null:
		_title_label.text = title_text.to_upper()
		_title_label.add_theme_color_override("font_color", title_col)
	if _subtitle_label != null:
		_subtitle_label.text = subtitle_text
		_subtitle_label.add_theme_color_override("font_color", sub_col)
	if _top_rule != null:
		_top_rule.modulate = rule_tint
		_top_rule.pivot_offset = Vector2(_top_rule.size.x * 0.5, 1.0)
		_top_rule.scale.x = 0.20
	if _bottom_rule != null:
		_bottom_rule.modulate = rule_tint
		_bottom_rule.pivot_offset = Vector2(_bottom_rule.size.x * 0.5, 1.0)
		_bottom_rule.scale.x = 0.20

	_elapsed = 0.0
	_active = true
	modulate.a = 0.0
	show()
	set_process(true)

func _process(delta: float) -> void:
	if not _active:
		set_process(false)
		return

	_elapsed += delta
	if _elapsed >= TOTAL_SEC:
		_active = false
		hide()
		set_process(false)
		return

	if _elapsed < FADE_IN_SEC:
		var t: float = _elapsed / FADE_IN_SEC
		var ease_t: float = 1.0 - pow(1.0 - t, 3.0)
		modulate.a = ease_t
		var line_s: float = lerpf(0.20, 1.0, ease_t)
		if _top_rule != null:
			_top_rule.scale.x = line_s
		if _bottom_rule != null:
			_bottom_rule.scale.x = line_s
	elif _elapsed < FADE_IN_SEC + HOLD_SEC:
		modulate.a = 1.0
		if _top_rule != null:
			_top_rule.scale.x = 1.0
		if _bottom_rule != null:
			_bottom_rule.scale.x = 1.0
	else:
		var ft: float = (_elapsed - (FADE_IN_SEC + HOLD_SEC)) / FADE_OUT_SEC
		modulate.a = clampf(1.0 - ft * ft, 0.0, 1.0)
