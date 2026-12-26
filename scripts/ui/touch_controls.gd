extends Control
class_name TouchControls

## Сигнали сенсорних дій (підключаються до Player у GameUI)
signal move_axis_changed(axis: float)
signal attack_pressed
signal interact_pressed

const TEX_TOUCH_BTN_INK: String = "res://ui/sprites/touch_btn_ink.png"

var _left_held: bool = false
var _right_held: bool = false
var _force_enabled: bool = false
var _gameplay_active: bool = true

var _left_box: HBoxContainer = null
var _right_box: HBoxContainer = null
var _btn_interact: Button = null
var _btn_attack: Button = null

func _ready() -> void:
	name = "TouchControls"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_controls()
	_apply_safe_area_margins()
	_apply_localization()
	_refresh_visibility()
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _on_language_changed(_locale: String) -> void:
	_apply_localization()

func _apply_localization() -> void:
	if _btn_interact != null:
		_btn_interact.text = LocalizationManager.t("TOUCH_ACTION")
	if _btn_attack != null:
		_btn_attack.text = LocalizationManager.t("TOUCH_ATTACK")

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

	var btn_left: Button = _create_touch_button("◄", Vector2(96.0, 96.0), Color(0.92, 0.88, 0.82, 0.82), 32)
	btn_left.button_down.connect(_on_left_down)
	btn_left.button_up.connect(_on_left_up)
	_left_box.add_child(btn_left)

	var btn_right: Button = _create_touch_button("►", Vector2(96.0, 96.0), Color(0.92, 0.88, 0.82, 0.82), 32)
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

	_btn_interact = _create_touch_button("ДІЯ\n[E]", Vector2(88.0, 88.0), Color(0.76, 1.02, 0.80, 0.86), 18)
	_btn_interact.size_flags_vertical = Control.SIZE_SHRINK_END
	_btn_interact.pressed.connect(_on_interact_pressed)
	_right_box.add_child(_btn_interact)

	_btn_attack = _create_touch_button("АТАКА", Vector2(104.0, 104.0), Color(1.18, 0.68, 0.62, 0.90), 20)
	_btn_attack.size_flags_vertical = Control.SIZE_SHRINK_END
	_btn_attack.pressed.connect(_on_attack_pressed)
	_right_box.add_child(_btn_attack)

func _create_touch_button(caption: String, min_size: Vector2, tint_color: Color, font_size: int) -> Button:
	var btn: Button = Button.new()
	btn.text = caption
	btn.custom_minimum_size = min_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)

	var normal_style: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(TEX_TOUCH_BTN_INK):
		normal_style.texture = load(TEX_TOUCH_BTN_INK) as Texture2D
	normal_style.modulate_color = tint_color

	var pressed_style: StyleBoxTexture = normal_style.duplicate() as StyleBoxTexture
	pressed_style.modulate_color = Color(
		minf(1.35, tint_color.r * 1.18),
		minf(1.35, tint_color.g * 1.18),
		minf(1.35, tint_color.b * 1.18),
		minf(1.0, tint_color.a + 0.14)
	)

	btn.add_theme_stylebox_override("normal", normal_style)
	btn.add_theme_stylebox_override("hover", normal_style)
	btn.add_theme_stylebox_override("pressed", pressed_style)
	btn.add_theme_stylebox_override("focus", normal_style)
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
	# Контекстна сенсорна кнопка виконує лише 1 дію: якщо поруч є лут — підбирає лут, інакше взаємодіє з NPC/ресурсом
	var action_name: String = "interact"
	var p_node: Node = get_tree().get_first_node_in_group("Player") if get_tree() != null else null
	if p_node is Player and is_instance_valid(p_node):
		var player: Player = p_node as Player
		if player.is_busy_with_action():
			return
		if player.has_nearby_loot():
			action_name = "pickup_loot"

	var action_down: InputEventAction = InputEventAction.new()
	action_down.action = action_name
	action_down.pressed = true
	Input.parse_input_event(action_down)

	var action_up: InputEventAction = InputEventAction.new()
	action_up.action = action_name
	action_up.pressed = false
	Input.parse_input_event(action_up)
