extends Control
class_name TouchControls

## Сигнали сенсорних дій (підключаються до Player у GameUI)
signal move_axis_changed(axis: float)
signal attack_pressed
signal interact_pressed

var _left_held: bool = false
var _right_held: bool = false
var _force_enabled: bool = false
var _gameplay_active: bool = true

var _left_box: HBoxContainer = null
var _right_box: HBoxContainer = null

func _ready() -> void:
	name = "TouchControls"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_controls()
	_apply_safe_area_margins()
	_refresh_visibility()

## Чи має платформа активувати сенсорні кнопки за замовчуванням (Android / iOS / тачскрін)
func is_mobile_or_touch_device() -> bool:
	return (
		OS.has_feature("mobile")
		or OS.has_feature("android")
		or OS.has_feature("ios")
		or DisplayServer.is_touchscreen_available()
	)

## Примусове увімкнення/вимкнення сенсорних кнопок (для тестування на ПК через F1: touch on/off)
func set_force_enabled(enabled: bool) -> void:
	_force_enabled = enabled
	_refresh_visibility()

## Ховає сенсорне керування під час відкритого інвентарю, паузи чи екрана смерті
func set_gameplay_active(active: bool) -> void:
	_gameplay_active = active
	if not _gameplay_active:
		_reset_held_inputs()
	_refresh_visibility()

func _refresh_visibility() -> void:
	var should_show: bool = _gameplay_active and (_force_enabled or is_mobile_or_touch_device())
	visible = should_show
	if not visible:
		_reset_held_inputs()

func _reset_held_inputs() -> void:
	if _left_held or _right_held:
		_left_held = false
		_right_held = false
		move_axis_changed.emit(0.0)

func _build_controls() -> void:
	# Ліва зона великого пальця: рух вліво / вправо
	_left_box = HBoxContainer.new()
	_left_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_left_box.anchor_left = 0.0
	_left_box.anchor_right = 0.0
	_left_box.anchor_top = 1.0
	_left_box.anchor_bottom = 1.0
	_left_box.offset_left = 42.0
	_left_box.offset_right = 260.0
	_left_box.offset_top = -138.0
	_left_box.offset_bottom = -42.0
	_left_box.add_theme_constant_override("separation", 20)
	add_child(_left_box)

	var btn_left: Button = _create_touch_button("◄", Vector2(96.0, 96.0), Color(0.12, 0.14, 0.18, 0.62), Color(0.82, 0.68, 0.35, 0.85), 32)
	btn_left.button_down.connect(_on_left_down)
	btn_left.button_up.connect(_on_left_up)
	_left_box.add_child(btn_left)

	var btn_right: Button = _create_touch_button("►", Vector2(96.0, 96.0), Color(0.12, 0.14, 0.18, 0.62), Color(0.82, 0.68, 0.35, 0.85), 32)
	btn_right.button_down.connect(_on_right_down)
	btn_right.button_up.connect(_on_right_up)
	_left_box.add_child(btn_right)

	# Права зона великого пальця: Дія (E) та Атака (з відступом над кнопкою інвентарю в куті)
	_right_box = HBoxContainer.new()
	_right_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_right_box.anchor_left = 1.0
	_right_box.anchor_right = 1.0
	_right_box.anchor_top = 1.0
	_right_box.anchor_bottom = 1.0
	_right_box.offset_left = -268.0
	_right_box.offset_right = -48.0
	_right_box.offset_top = -180.0
	_right_box.offset_bottom = -76.0
	_right_box.add_theme_constant_override("separation", 18)
	_right_box.alignment = BoxContainer.ALIGNMENT_END
	add_child(_right_box)

	var btn_interact: Button = _create_touch_button("ДІЯ\n[E]", Vector2(88.0, 88.0), Color(0.10, 0.24, 0.16, 0.68), Color(0.45, 0.90, 0.55, 0.85), 18)
	btn_interact.size_flags_vertical = Control.SIZE_SHRINK_END
	btn_interact.pressed.connect(_on_interact_pressed)
	_right_box.add_child(btn_interact)

	var btn_attack: Button = _create_touch_button("АТАКА", Vector2(104.0, 104.0), Color(0.38, 0.10, 0.10, 0.72), Color(0.95, 0.55, 0.28, 0.90), 20)
	btn_attack.size_flags_vertical = Control.SIZE_SHRINK_END
	btn_attack.pressed.connect(_on_attack_pressed)
	_right_box.add_child(btn_attack)

func _create_touch_button(caption: String, min_size: Vector2, bg_color: Color, border_color: Color, font_size: int) -> Button:
	var btn: Button = Button.new()
	btn.text = caption
	btn.custom_minimum_size = min_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color(0.98, 0.96, 0.90))

	var normal_style: StyleBoxFlat = StyleBoxFlat.new()
	normal_style.bg_color = bg_color
	normal_style.border_color = border_color
	normal_style.set_border_width_all(3)
	normal_style.set_corner_radius_all(int(min_size.y * 0.35))

	var pressed_style: StyleBoxFlat = normal_style.duplicate() as StyleBoxFlat
	pressed_style.bg_color = Color(bg_color.r + 0.15, bg_color.g + 0.15, bg_color.b + 0.15, minf(0.92, bg_color.a + 0.2))

	btn.add_theme_stylebox_override("normal", normal_style)
	btn.add_theme_stylebox_override("hover", normal_style)
	btn.add_theme_stylebox_override("pressed", pressed_style)
	return btn

## Врахування Safe Area для вирізів екрана (iPhone Notch / Dynamic Island / Android gesture bar)
func _apply_safe_area_margins() -> void:
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	var safe_area: Rect2i = DisplayServer.get_display_safe_area()
	if screen_size.x <= 0 or screen_size.y <= 0:
		return

	var viewport_size: Vector2 = get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return

	var scale_x: float = viewport_size.x / float(screen_size.x)
	var scale_y: float = viewport_size.y / float(screen_size.y)

	var inset_left: float = maxf(0.0, float(safe_area.position.x) * scale_x)
	var inset_right: float = maxf(0.0, float(screen_size.x - (safe_area.position.x + safe_area.size.x)) * scale_x)
	var inset_bottom: float = maxf(0.0, float(screen_size.y - (safe_area.position.y + safe_area.size.y)) * scale_y)

	if _left_box != null:
		_left_box.offset_left += inset_left
		_left_box.offset_right += inset_left
		_left_box.offset_top -= inset_bottom
		_left_box.offset_bottom -= inset_bottom

	if _right_box != null:
		_right_box.offset_left -= inset_right
		_right_box.offset_right -= inset_right
		_right_box.offset_top -= inset_bottom
		_right_box.offset_bottom -= inset_bottom

func _on_left_down() -> void:
	_left_held = true
	_emit_move_axis()

func _on_left_up() -> void:
	_left_held = false
	_emit_move_axis()

func _on_right_down() -> void:
	_right_held = true
	_emit_move_axis()

func _on_right_up() -> void:
	_right_held = false
	_emit_move_axis()

func _emit_move_axis() -> void:
	var axis: float = 0.0
	if _right_held:
		axis += 1.0
	if _left_held:
		axis -= 1.0
	move_axis_changed.emit(axis)

func _on_attack_pressed() -> void:
	attack_pressed.emit()

func _on_interact_pressed() -> void:
	interact_pressed.emit()
	# Надсилаємо стандартну дію "interact", щоб працювали LootBag, NPC та об'єкти світу
	var action_down: InputEventAction = InputEventAction.new()
	action_down.action = "interact"
	action_down.pressed = true
	Input.parse_input_event(action_down)

	var action_up: InputEventAction = InputEventAction.new()
	action_up.action = "interact"
	action_up.pressed = false
	Input.parse_input_event(action_up)
