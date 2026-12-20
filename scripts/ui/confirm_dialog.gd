extends Control
class_name ConfirmDialog

## Універсальне Ink-Wash модальне вікно підтвердження дій (2 або 3 кнопки, працює під час паузи)

const SCENE_PATH: String = "res://ui/confirm_dialog.tscn"
const TEX_BTN_SQ_DANGER: String = "res://ui/sprites/btn_ink_sq_danger.png"

var _title_label: Label = null
var _body_label: Label = null
var _warn_label: Label = null
var _btn_primary: Button = null
var _btn_secondary: Button = null
var _btn_cancel: Button = null
var _btn_corner_close: Button = null

var _on_primary: Callable = Callable()
var _on_secondary: Callable = Callable()
var _on_cancel: Callable = Callable()

## Створює екземпляр вікна зі сцени .tscn (із резервом на програмне створення)
static func instantiate_scene() -> ConfirmDialog:
	if ResourceLoader.exists(SCENE_PATH):
		var packed: PackedScene = load(SCENE_PATH) as PackedScene
		if packed != null:
			return packed.instantiate() as ConfirmDialog
	return ConfirmDialog.new()

func _ready() -> void:
	name = "ConfirmDialog"
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not _bind_scene_nodes():
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		z_index = 50
		_build_ui()
	hide()

func _bind_scene_nodes() -> bool:
	_title_label = get_node_or_null("%TitleLabel") as Label
	_body_label = get_node_or_null("%BodyLabel") as Label
	_warn_label = get_node_or_null("%WarnLabel") as Label
	_btn_cancel = get_node_or_null("%BtnCancel") as Button
	_btn_secondary = get_node_or_null("%BtnSecondary") as Button
	_btn_primary = get_node_or_null("%BtnPrimary") as Button
	_btn_corner_close = get_node_or_null("%BtnCornerClose") as Button
	if _title_label == null or _body_label == null or _btn_cancel == null or _btn_primary == null:
		return false
	if not _btn_cancel.pressed.is_connected(_handle_cancel):
		_btn_cancel.pressed.connect(_handle_cancel)
	if _btn_secondary != null and not _btn_secondary.pressed.is_connected(_handle_secondary):
		_btn_secondary.pressed.connect(_handle_secondary)
	if not _btn_primary.pressed.is_connected(_handle_primary):
		_btn_primary.pressed.connect(_handle_primary)
	if _btn_corner_close != null and not _btn_corner_close.pressed.is_connected(_handle_cancel):
		_btn_corner_close.pressed.connect(_handle_cancel)
	return true

func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(UIPalette.INK_DEEP, 0.74)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(480.0, 210.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	_title_label = Label.new()
	_title_label.text = "ПІДТВЕРДЖЕННЯ"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIPalette.style_window_title(_title_label)
	vbox.add_child(_title_label)

	vbox.add_child(HSeparator.new())

	_body_label = Label.new()
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body_label.custom_minimum_size = Vector2(420.0, 0.0)
	_body_label.add_theme_font_size_override("font_size", 15)
	_body_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	vbox.add_child(_body_label)

	_warn_label = Label.new()
	_warn_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warn_label.custom_minimum_size = Vector2(420.0, 0.0)
	_warn_label.add_theme_font_size_override("font_size", 14)
	_warn_label.add_theme_color_override("font_color", UIPalette.STAT_NEGATIVE)
	_warn_label.visible = false
	vbox.add_child(_warn_label)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	_btn_cancel = Button.new()
	_btn_cancel.text = "Скасувати"
	_btn_cancel.custom_minimum_size = Vector2(146.0, 44.0)
	_btn_cancel.focus_mode = Control.FOCUS_NONE
	_btn_cancel.pressed.connect(_handle_cancel)
	btn_row.add_child(_btn_cancel)

	_btn_secondary = Button.new()
	_btn_secondary.text = "Не зберігати"
	_btn_secondary.custom_minimum_size = Vector2(168.0, 44.0)
	_btn_secondary.focus_mode = Control.FOCUS_NONE
	_btn_secondary.visible = false
	_btn_secondary.pressed.connect(_handle_secondary)
	btn_row.add_child(_btn_secondary)

	_btn_primary = Button.new()
	_btn_primary.text = "Підтвердити"
	_btn_primary.custom_minimum_size = Vector2(168.0, 44.0)
	_btn_primary.focus_mode = Control.FOCUS_NONE
	_btn_primary.pressed.connect(_handle_primary)
	btn_row.add_child(_btn_primary)

	_btn_corner_close = UIPalette.attach_corner_close_button(panel, _handle_cancel, 24.0, 10.0, 10.0, LocalizationManager.t("UI_CANCEL_ESC"))

## Відкриває діалог підтвердження (2 кнопки або 3 кнопки, якщо задано secondary_text)
func open_confirm(
	title_text: String,
	body_text: String,
	primary_text: String,
	on_primary_cb: Callable,
	cancel_text: String = "Скасувати",
	is_danger: bool = false,
	warning_text: String = "",
	secondary_text: String = "",
	on_secondary_cb: Callable = Callable(),
	on_cancel_cb: Callable = Callable()
) -> void:
	_on_primary = on_primary_cb
	_on_secondary = on_secondary_cb
	_on_cancel = on_cancel_cb

	_title_label.text = title_text
	_title_label.add_theme_color_override("font_color", UIPalette.STAT_NEGATIVE if is_danger else UIPalette.GOLD_ANTIQUE)
	_body_label.text = body_text

	_warn_label.visible = not warning_text.is_empty()
	_warn_label.text = warning_text

	if _btn_corner_close != null:
		_btn_corner_close.tooltip_text = LocalizationManager.t("UI_CANCEL_ESC")
	_btn_cancel.text = cancel_text if not cancel_text.is_empty() else LocalizationManager.t("UI_CANCEL")
	_btn_primary.text = primary_text
	_apply_danger_tint(_btn_primary, is_danger)

	var has_secondary: bool = not secondary_text.is_empty()
	_btn_secondary.visible = has_secondary
	if has_secondary:
		_btn_secondary.text = secondary_text
		_apply_danger_tint(_btn_secondary, true)

	move_to_front()
	show()

## Закриває діалог без виконання дій
func close_dialog() -> void:
	hide()
	_on_primary = Callable()
	_on_secondary = Callable()
	_on_cancel = Callable()

func _apply_danger_tint(btn: Button, is_danger: bool) -> void:
	if is_danger:
		btn.add_theme_color_override("font_color", Color(1.0, 0.72, 0.68))
		btn.add_theme_color_override("font_hover_color", Color(1.0, 0.86, 0.82))
		if ResourceLoader.exists(TEX_BTN_SQ_DANGER):
			var st_norm: StyleBoxTexture = StyleBoxTexture.new()
			st_norm.texture = load(TEX_BTN_SQ_DANGER) as Texture2D
			st_norm.texture_margin_left = 10.0
			st_norm.texture_margin_right = 10.0
			st_norm.texture_margin_top = 8.0
			st_norm.texture_margin_bottom = 8.0
			st_norm.content_margin_left = 16.0
			st_norm.content_margin_right = 16.0
			st_norm.content_margin_top = 8.0
			st_norm.content_margin_bottom = 8.0
			var st_hov: StyleBoxTexture = st_norm.duplicate() as StyleBoxTexture
			st_hov.modulate_color = Color(1.22, 1.12, 1.10, 1.0)
			btn.add_theme_stylebox_override("normal", st_norm)
			btn.add_theme_stylebox_override("hover", st_hov)
			btn.add_theme_stylebox_override("pressed", st_norm)
			btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	else:
		btn.remove_theme_color_override("font_color")
		btn.remove_theme_color_override("font_hover_color")
		btn.remove_theme_stylebox_override("normal")
		btn.remove_theme_stylebox_override("hover")
		btn.remove_theme_stylebox_override("pressed")
		btn.remove_theme_stylebox_override("focus")

func _handle_primary() -> void:
	var cb: Callable = _on_primary
	close_dialog()
	if cb.is_valid():
		cb.call()

func _handle_secondary() -> void:
	var cb: Callable = _on_secondary
	close_dialog()
	if cb.is_valid():
		cb.call()

func _handle_cancel() -> void:
	var cb: Callable = _on_cancel
	close_dialog()
	if cb.is_valid():
		cb.call()
