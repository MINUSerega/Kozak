extends Control
class_name WorldDropZone

## Сигнал викидання предмета на землю при перетягуванні за межі вікна інвентарю
signal item_dropped_outside(inventory_index: int)

var _hint_panel: PanelContainer = null
var _hint_label: Label = null

func _ready() -> void:
	name = "WorldDropZone"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# За замовчуванням пропускаємо всі кліки крізь себе, щоб гравець міг атакувати поза UI
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hint()
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _on_language_changed(_locale: String) -> void:
	if _hint_label != null:
		_hint_label.text = LocalizationManager.t("INV_DROP_ZONE_HINT")

func _build_hint() -> void:
	_hint_panel = PanelContainer.new()
	_hint_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_panel.anchor_left = 0.5
	_hint_panel.anchor_right = 0.5
	_hint_panel.anchor_top = 1.0
	_hint_panel.anchor_bottom = 1.0
	_hint_panel.offset_left = -230.0
	_hint_panel.offset_right = 230.0
	_hint_panel.offset_top = -132.0
	_hint_panel.offset_bottom = -84.0
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists("res://ui/sprites/subpanel_ink.png"):
		style.texture = load("res://ui/sprites/subpanel_ink.png") as Texture2D
	style.texture_margin_left = 16.0
	style.texture_margin_right = 16.0
	style.texture_margin_top = 10.0
	style.texture_margin_bottom = 10.0
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	style.modulate_color = Color(1.05, 0.98, 0.88, 0.92)
	_hint_panel.add_theme_stylebox_override("panel", style)

	_hint_label = Label.new()
	_hint_label.text = LocalizationManager.t("INV_DROP_ZONE_HINT")
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_label.add_theme_font_size_override("font_size", 15)
	_hint_label.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	_hint_panel.add_child(_hint_label)

	_hint_panel.hide()
	add_child(_hint_panel)

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		var vp: Viewport = get_viewport()
		if vp == null:
			return
		var drag_data: Variant = vp.gui_get_drag_data()
		if drag_data is Dictionary and str((drag_data as Dictionary).get("source", "")) == "inventory":
			# Вмикаємо перехоплення скидання лише на час перетягування предмета
			mouse_filter = Control.MOUSE_FILTER_STOP
			if _hint_panel != null:
				_hint_panel.show()
	elif what == NOTIFICATION_DRAG_END:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _hint_panel != null:
			_hint_panel.hide()

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary):
		return false
	return str((data as Dictionary).get("source", "")) == "inventory"

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not (data is Dictionary):
		return
	var payload: Dictionary = data as Dictionary
	if str(payload.get("source", "")) == "inventory":
		var inv_idx: int = int(payload.get("inventory_index", -1))
		if inv_idx >= 0:
			item_dropped_outside.emit(inv_idx)
