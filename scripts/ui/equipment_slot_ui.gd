extends TextureRect
class_name EquipmentSlotUI

## Сигнал одягання предмета перетягуванням з інвентарю на цей слот
signal equip_drop_requested(inventory_index: int, target_slot: int)
## Сигнал вибору одягненого предмета лівим кліком / тапом для перегляду картки
signal equip_slot_selected(slot_type: int)
## Сигнал зняття одягненого предмета правим кліком / подвійним кліком / подвійним тапом
signal unequip_requested(slot_type: int)

const SLOT_FRAME_PATH: String = "res://ui/sprites/slot_ink.png"
const SLOT_SIZE: Vector2 = Vector2(50.0, 50.0)

@export var slot_type: int = EquipmentData.EquipmentSlot.WEAPON
@export var slot_caption: String = "Зброя"
@export var empty_icon_path: String = ""
var equipped_item: EquipmentData = null
var is_selected: bool = false

var _default_slot_tex: Texture2D = null
var _rarity_bg: ColorRect = null
var _rarity_border: Panel = null
var _rarity_border_style: StyleBoxFlat = null
var _empty_icon_rect: TextureRect = null
var _icon_rect: TextureRect = null
var _empty_label: Label = null
var _enchant_label: Label = null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = SLOT_SIZE
	size = SLOT_SIZE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	if ResourceLoader.exists(SLOT_FRAME_PATH):
		_default_slot_tex = load(SLOT_FRAME_PATH) as Texture2D
		texture = _default_slot_tex

	_build_children()
	refresh_slot(null)

func _build_children() -> void:
	# Підкладка рідкісності позаду іконки (градієнт якості предмета)
	_rarity_bg = ColorRect.new()
	_rarity_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rarity_bg.offset_left = 2.0
	_rarity_bg.offset_top = 2.0
	_rarity_bg.offset_right = -2.0
	_rarity_bg.offset_bottom = -2.0
	_rarity_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rarity_bg.visible = false
	add_child(_rarity_bg)

	# Мінімальний відступ 2px (товщина рамки), щоб квадратна іконка щільно заповнювала слот 50x50
	_icon_rect = TextureRect.new()
	_icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_icon_rect.offset_left = 2.0
	_icon_rect.offset_top = 2.0
	_icon_rect.offset_right = -2.0
	_icon_rect.offset_bottom = -2.0
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon_rect)

	_rarity_border = Panel.new()
	_rarity_border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rarity_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rarity_border_style = StyleBoxFlat.new()
	_rarity_border_style.draw_center = false
	_rarity_border_style.set_border_width_all(2)
	_rarity_border_style.set_corner_radius_all(2)
	_rarity_border.add_theme_stylebox_override("panel", _rarity_border_style)
	_rarity_border.visible = false
	add_child(_rarity_border)

	# Вигравіювана іконка-силует для порожнього слота (замість тексту)
	_empty_icon_rect = TextureRect.new()
	_empty_icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_empty_icon_rect.offset_left = 5.0
	_empty_icon_rect.offset_top = 5.0
	_empty_icon_rect.offset_right = -5.0
	_empty_icon_rect.offset_bottom = -5.0
	_empty_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_empty_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_empty_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_empty_icon_rect.modulate = Color(0.95, 0.90, 0.80, 0.68)
	if not empty_icon_path.is_empty() and ResourceLoader.exists(empty_icon_path):
		_empty_icon_rect.texture = load(empty_icon_path) as Texture2D
	add_child(_empty_icon_rect)

	_empty_label = Label.new()
	_empty_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_empty_label.offset_left = 2.0
	_empty_label.offset_right = -2.0
	_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_empty_label.add_theme_font_size_override("font_size", 12)
	_empty_label.set_meta("ignore_text_scale", true)
	_empty_label.add_theme_color_override("font_color", Color(0.58, 0.53, 0.45, 0.72))
	add_child(_empty_label)

	_enchant_label = Label.new()
	_enchant_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_enchant_label.offset_left = 4.0
	_enchant_label.offset_right = 40.0
	_enchant_label.offset_top = 1.0
	_enchant_label.offset_bottom = 19.0
	_enchant_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_enchant_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enchant_label.add_theme_font_size_override("font_size", 13)
	_enchant_label.set_meta("ignore_text_scale", true)
	_enchant_label.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	_enchant_label.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
	_enchant_label.add_theme_constant_override("outline_size", 3)
	_enchant_label.hide()
	add_child(_enchant_label)

## Оновлення вигляду слота екіпірування (підтримує примарне відображення дворучної зброї у Лівій руці та підсвітку вибору)
func refresh_slot(item: EquipmentData, is_two_handed_ghost: bool = false, selected: bool = false) -> void:
	equipped_item = item
	is_selected = selected and (item != null)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if item != null else Control.CURSOR_ARROW
	if _empty_label == null or _icon_rect == null or _enchant_label == null:
		return

	if item != null:
		_icon_rect.texture = item.get_icon()
		_empty_label.hide()
		if _empty_icon_rect != null:
			_empty_icon_rect.hide()
		if is_two_handed_ghost:
			if _default_slot_tex != null:
				texture = _default_slot_tex
			_icon_rect.modulate = Color(0.76, 0.72, 0.66, 0.42)
			if _rarity_bg != null:
				_rarity_bg.visible = false
			if _rarity_border != null and _rarity_border_style != null:
				_rarity_border_style.border_color = UIPalette.GOLD_BRIGHT
				_rarity_border.visible = is_selected
			_enchant_label.hide()
			tooltip_text = LocalizationManager.tf("SLOT_TWO_HANDED_TIP", [item.get_display_name(), slot_caption])
			modulate = Color(1.04, 1.02, 0.98, 0.98) if is_selected else Color(0.92, 0.90, 0.86, 0.95)
			return

		_icon_rect.modulate = Color.WHITE
		var rarity_tex: Texture2D = ItemData.get_rarity_slot_texture(item.rarity)
		if rarity_tex != null:
			texture = rarity_tex
			if _rarity_bg != null:
				_rarity_bg.visible = false
			if _rarity_border != null and _rarity_border_style != null:
				if is_selected:
					_rarity_border_style.border_color = UIPalette.GOLD_BRIGHT
					_rarity_border.visible = true
				else:
					_rarity_border.visible = false
		else:
			if _default_slot_tex != null:
				texture = _default_slot_tex
			if _rarity_bg != null:
				_rarity_bg.color = ItemData.get_rarity_bg_color(item.rarity)
				_rarity_bg.visible = true
			if _rarity_border != null and _rarity_border_style != null:
				_rarity_border_style.border_color = UIPalette.GOLD_BRIGHT if is_selected else ItemData.get_rarity_border_color(item.rarity)
				_rarity_border.visible = true
		if item.enchant_level > 0:
			_enchant_label.text = "+%d" % item.enchant_level
			_enchant_label.show()
		else:
			_enchant_label.hide()
		tooltip_text = LocalizationManager.tf("SLOT_EQUIPPED_TIP", [
			item.get_display_name(),
			ItemData.get_rarity_label_uk(item.rarity),
			slot_caption
		])
		modulate = Color(1.06, 1.04, 1.0, 1.0) if is_selected else Color.WHITE
	else:
		if _default_slot_tex != null:
			texture = _default_slot_tex
		_icon_rect.texture = null
		_icon_rect.modulate = Color.WHITE
		if _rarity_bg != null:
			_rarity_bg.visible = false
		if _rarity_border != null:
			_rarity_border.visible = false
		var has_icon: bool = (_empty_icon_rect != null and _empty_icon_rect.texture != null)
		if _empty_icon_rect != null:
			_empty_icon_rect.visible = has_icon
		_empty_label.text = slot_caption
		_empty_label.visible = not has_icon
		_enchant_label.hide()
		tooltip_text = LocalizationManager.tf("SLOT_EMPTY_TIP", [slot_caption])
		modulate = Color(0.92, 0.90, 0.86, 0.92)

func _gui_input(event: InputEvent) -> void:
	if equipped_item == null:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_RIGHT or (mb.button_index == MOUSE_BUTTON_LEFT and mb.double_click):
				unequip_requested.emit(slot_type)
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				equip_slot_selected.emit(slot_type)
	elif event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			if touch.double_tap:
				unequip_requested.emit(slot_type)
				accept_event()
			else:
				equip_slot_selected.emit(slot_type)

func _get_drag_data(_at_position: Vector2) -> Variant:
	if equipped_item == null:
		return null

	set_drag_preview(UIPalette.create_item_drag_preview(equipped_item, 50.0))

	return {
		"source": "equipment",
		"slot_type": slot_type,
		"item": equipped_item
	}

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary):
		return false
	var payload: Dictionary = data as Dictionary
	if str(payload.get("source", "")) != "inventory":
		return false
	var raw_item: Variant = payload.get("item")
	if raw_item is EquipmentData:
		return (raw_item as EquipmentData).can_fit_in_slot(slot_type)
	return false

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not (data is Dictionary):
		return
	var payload: Dictionary = data as Dictionary
	if str(payload.get("source", "")) != "inventory":
		return
	var inv_idx: int = int(payload.get("inventory_index", -1))
	if inv_idx >= 0:
		equip_drop_requested.emit(inv_idx, slot_type)
