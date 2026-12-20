extends TextureRect
class_name InventorySlotUI

## Сигнал кліку/тапу по слоту інвентарю (для відкриття картки предмета або вибору в режимі кошика)
signal slot_clicked(inventory_index: int)
## Сигнал швидкої дії: ПКМ або подвійний клік (одягнути спорядження / використати зілля)
signal slot_quick_action_requested(inventory_index: int)
## Сигнал швидкого мульти-вибору предмета (Ctrl + ЛКМ на ПК)
signal slot_ctrl_clicked(inventory_index: int)
## Сигнал обміну або переміщення предмета перетягуванням мишею
signal item_swap_requested(from_index: int, to_index: int)
## Сигнал зняття екіпірування перетягуванням зі слота персонажа в сумку
signal unequip_drop_requested(equip_slot_type: int)

const ICON_LOCK_PATH: String = "res://ui/sprites/icons/icon_lock.svg"
const DEFAULT_SLOT_FRAME_PATH: String = "res://ui/sprites/slot_ink.png"

var inventory_index: int = -1
var visual_slot_index: int = 0
var current_item: ItemData = null
var allow_reorder: bool = true
var is_selected: bool = false
var is_locked: bool = false
var is_marked_for_delete: bool = false

@onready var _icon_rect: TextureRect = get_node_or_null("Icon") as TextureRect
@onready var _amount_label: Label = get_node_or_null("AmountLabel") as Label
var _default_slot_tex: Texture2D = null
var _rarity_bg: ColorRect = null
var _rarity_border: Panel = null
var _rarity_border_style: StyleBoxFlat = null
var _lock_icon: TextureRect = null
var _trash_overlay: ColorRect = null
var _trash_badge: Label = null
var _enchant_label: Label = null

func _ready() -> void:
	# PASS дозволяє колесу миші прокручувати ScrollContainer інвентарю, не втрачаючи кліки й Drag & Drop
	mouse_filter = Control.MOUSE_FILTER_PASS
	_default_slot_tex = texture
	if _default_slot_tex == null and ResourceLoader.exists(DEFAULT_SLOT_FRAME_PATH):
		_default_slot_tex = load(DEFAULT_SLOT_FRAME_PATH) as Texture2D
		texture = _default_slot_tex
	if _amount_label != null:
		_amount_label.set_meta("ignore_text_scale", true)
	_ensure_visual_layers()

func _ensure_visual_layers() -> void:
	if _rarity_bg == null:
		_rarity_bg = ColorRect.new()
		_rarity_bg.name = "RarityBg"
		_rarity_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_rarity_bg.offset_left = 2.0
		_rarity_bg.offset_top = 2.0
		_rarity_bg.offset_right = -2.0
		_rarity_bg.offset_bottom = -2.0
		_rarity_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rarity_bg.visible = false
		add_child(_rarity_bg)
		# Підкладка рідкісності має бути позаду іконки предмета
		move_child(_rarity_bg, 0)

	if _rarity_border == null:
		_rarity_border = Panel.new()
		_rarity_border.name = "RarityBorder"
		_rarity_border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_rarity_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rarity_border_style = StyleBoxFlat.new()
		_rarity_border_style.draw_center = false
		_rarity_border_style.set_border_width_all(2)
		_rarity_border_style.set_corner_radius_all(2)
		_rarity_border.add_theme_stylebox_override("panel", _rarity_border_style)
		_rarity_border.visible = false
		add_child(_rarity_border)

	if _lock_icon == null:
		_lock_icon = TextureRect.new()
		_lock_icon.name = "LockIcon"
		_lock_icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		_lock_icon.offset_left = -11.0
		_lock_icon.offset_top = -11.0
		_lock_icon.offset_right = 11.0
		_lock_icon.offset_bottom = 11.0
		_lock_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_lock_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lock_icon.modulate = Color(1.0, 1.0, 1.0, 0.42)
		if ResourceLoader.exists(ICON_LOCK_PATH):
			_lock_icon.texture = load(ICON_LOCK_PATH) as Texture2D
		_lock_icon.visible = false
		add_child(_lock_icon)

	if _trash_overlay == null:
		_trash_overlay = ColorRect.new()
		_trash_overlay.name = "TrashOverlay"
		_trash_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_trash_overlay.offset_left = 2.0
		_trash_overlay.offset_top = 2.0
		_trash_overlay.offset_right = -2.0
		_trash_overlay.offset_bottom = -2.0
		_trash_overlay.color = Color(0.75, 0.14, 0.14, 0.34)
		_trash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_trash_overlay.visible = false
		add_child(_trash_overlay)

	if _trash_badge == null:
		_trash_badge = Label.new()
		_trash_badge.name = "TrashBadge"
		_trash_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_trash_badge.offset_left = -19.0
		_trash_badge.offset_top = 1.0
		_trash_badge.offset_right = -3.0
		_trash_badge.offset_bottom = 18.0
		_trash_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_trash_badge.text = "✓"
		_trash_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_trash_badge.add_theme_font_size_override("font_size", 13)
		_trash_badge.set_meta("ignore_text_scale", true)
		_trash_badge.add_theme_color_override("font_color", Color(1.0, 0.42, 0.38))
		_trash_badge.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.02))
		_trash_badge.add_theme_constant_override("outline_size", 3)
		_trash_badge.visible = false
		add_child(_trash_badge)

	if _enchant_label == null:
		_enchant_label = get_node_or_null("EnchantLabel") as Label
		if _enchant_label == null:
			_enchant_label = Label.new()
			_enchant_label.name = "EnchantLabel"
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

## Оновлення візуалу клітинки (предмет із кольором рідкісності, порожній слот або заблокований замочком)
func set_slot_data(
	real_inv_index: int,
	item: ItemData,
	selected: bool,
	can_reorder: bool,
	locked: bool = false,
	marked_for_delete: bool = false
) -> void:
	inventory_index = real_inv_index
	current_item = item
	is_selected = selected
	allow_reorder = can_reorder
	is_locked = locked
	is_marked_for_delete = marked_for_delete and (item != null) and (not locked)
	if _amount_label != null:
		_amount_label.set_meta("ignore_text_scale", true)
	_ensure_visual_layers()

	if is_locked:
		if _default_slot_tex != null:
			texture = _default_slot_tex
		if _icon_rect != null:
			_icon_rect.texture = null
		if _amount_label != null:
			_amount_label.hide()
		if _enchant_label != null:
			_enchant_label.hide()
		_rarity_bg.visible = false
		_rarity_border.visible = false
		_trash_overlay.visible = false
		_trash_badge.visible = false
		_lock_icon.visible = true
		tooltip_text = LocalizationManager.t("INV_LOCKED_SLOT_TIP")
		modulate = Color(0.60, 0.60, 0.64, 0.72)
		return

	_lock_icon.visible = false

	if item != null:
		if _icon_rect != null:
			_icon_rect.texture = item.get_icon()
		var disp_name: String = (item as EquipmentData).get_display_name() if item is EquipmentData else item.get_localized_name()
		tooltip_text = "%s (%s)" % [disp_name, ItemData.get_rarity_label_uk(item.rarity)]

		# Текстурована клітинка рідкісності з м'якою внутрішньою фаскою без різких векторних рамок
		var rarity_tex: Texture2D = ItemData.get_rarity_slot_texture(item.rarity)
		if rarity_tex != null:
			texture = rarity_tex
			_rarity_bg.visible = false
		else:
			if _default_slot_tex != null:
				texture = _default_slot_tex
			_rarity_bg.color = ItemData.get_rarity_bg_color(item.rarity)
			_rarity_bg.visible = true

		if is_marked_for_delete:
			_rarity_border_style.border_color = UIPalette.DANGER_BORDER
			_rarity_border.visible = true
			_trash_overlay.visible = true
			_trash_badge.visible = true
		elif selected:
			_rarity_border_style.border_color = UIPalette.GOLD_BRIGHT
			_rarity_border.visible = true
			_trash_overlay.visible = false
			_trash_badge.visible = false
		else:
			_rarity_border.visible = false
			_trash_overlay.visible = false
			_trash_badge.visible = false

		if _amount_label != null:
			if item.quantity > 1:
				_amount_label.text = str(item.quantity)
				_amount_label.show()
			else:
				_amount_label.hide()

		if _enchant_label != null:
			if item is EquipmentData and (item as EquipmentData).enchant_level > 0:
				_enchant_label.text = "+%d" % (item as EquipmentData).enchant_level
				_enchant_label.show()
			else:
				_enchant_label.hide()

		modulate = Color(1.06, 1.04, 1.0, 1.0) if selected else Color.WHITE
	else:
		if _default_slot_tex != null:
			texture = _default_slot_tex
		if _icon_rect != null:
			_icon_rect.texture = null
		tooltip_text = ""
		_rarity_bg.visible = false
		_rarity_border.visible = false
		_trash_overlay.visible = false
		_trash_badge.visible = false
		if _amount_label != null:
			_amount_label.hide()
		if _enchant_label != null:
			_enchant_label.hide()
		modulate = Color(0.88, 0.88, 0.90, 0.86)

func _gui_input(event: InputEvent) -> void:
	if is_locked:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_RIGHT and inventory_index >= 0:
				slot_quick_action_requested.emit(inventory_index)
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.ctrl_pressed and inventory_index >= 0:
					slot_ctrl_clicked.emit(inventory_index)
				elif mb.double_click and inventory_index >= 0:
					slot_quick_action_requested.emit(inventory_index)
					accept_event()
				else:
					slot_clicked.emit(inventory_index)
	elif event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			if touch.double_tap and inventory_index >= 0:
				slot_quick_action_requested.emit(inventory_index)
			else:
				slot_clicked.emit(inventory_index)
			accept_event()

func _get_drag_data(_at_position: Vector2) -> Variant:
	if is_locked or current_item == null or inventory_index < 0:
		return null

	set_drag_preview(UIPalette.create_item_drag_preview(current_item, 50.0))

	return {
		"source": "inventory",
		"inventory_index": inventory_index,
		"item": current_item
	}

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if is_locked or not (data is Dictionary):
		return false
	var payload: Dictionary = data as Dictionary
	var src: String = str(payload.get("source", ""))

	if src == "equipment":
		return true

	if src == "inventory" and allow_reorder:
		var from_idx: int = int(payload.get("inventory_index", -1))
		var target_idx: int = inventory_index if inventory_index >= 0 else visual_slot_index
		return from_idx >= 0 and from_idx != target_idx

	return false

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if is_locked or not (data is Dictionary):
		return
	var payload: Dictionary = data as Dictionary
	var src: String = str(payload.get("source", ""))

	if src == "equipment":
		var eq_slot: int = int(payload.get("slot_type", -1))
		if eq_slot >= 0:
			unequip_drop_requested.emit(eq_slot)
		return

	if src == "inventory" and allow_reorder:
		var from_idx: int = int(payload.get("inventory_index", -1))
		var target_idx: int = inventory_index if inventory_index >= 0 else visual_slot_index
		if from_idx >= 0 and target_idx >= 0 and from_idx != target_idx:
			item_swap_requested.emit(from_idx, target_idx)
