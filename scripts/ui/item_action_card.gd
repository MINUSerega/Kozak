extends HBoxContainer
class_name ItemActionCard

## Сигнали дій гравця з вибраним предметом (універсальні для ПК та сенсорних екранів)
signal equip_requested(slot_index: int)
signal use_requested(slot_index: int)
signal drop_requested(slot_index: int)
signal card_closed

const TEX_BADGE_EQUIPPED: String = "res://ui/sprites/badge_equipped_ink.png"
const TEX_CARD_HEADER: String = "res://ui/sprites/card_header_ink.png"
const TEX_SLOT_FRAME: String = "res://ui/sprites/slot_ink.png"

var _current_slot_index: int = -1
var _current_item: ItemData = null

# Ліва картка порівняння ("Споряджено")
var _equipped_panel: PanelContainer = null
var _eq_header_panel: PanelContainer = null
var _eq_header_style: StyleBoxTexture = null
var _eq_icon_frame: PanelContainer = null
var _eq_icon_style: StyleBoxTexture = null
var _eq_icon_rect: TextureRect = null
var _eq_enchant_label: Label = null
var _eq_title_label: Label = null
var _eq_slot_label: Label = null
var _eq_rarity_label: Label = null
var _eq_stats_vbox: VBoxContainer = null
var _eq_price_label: Label = null
var _eq_desc_label: Label = null

# Права (основна) картка обраного предмета в інвентарі
var _main_panel: PanelContainer = null
var _main_header_panel: PanelContainer = null
var _main_header_style: StyleBoxTexture = null
var _main_icon_frame: PanelContainer = null
var _main_icon_style: StyleBoxTexture = null
var _icon_rect: TextureRect = null
var _main_enchant_label: Label = null
var _title_label: Label = null
var _slot_label: Label = null
var _rarity_label: Label = null
var _stats_vbox: VBoxContainer = null
var _price_label: Label = null
var _desc_label: Label = null
var _hint_label: Label = null
var _touch_actions_sep: HSeparator = null
var _touch_actions_box: VBoxContainer = null
var _btn_primary: Button = null
var _btn_drop: Button = null

func _ready() -> void:
	name = "ItemActionCard"
	# Сам контейнер прозорий для кліків, щоб порожня ліва частина (коли немає порівняння) не блокувала гру
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", 10)
	_build_layout()
	hide()

func _build_layout() -> void:
	_build_equipped_comparison_panel()
	_build_main_item_panel()

func _build_equipped_comparison_panel() -> void:
	_equipped_panel = PanelContainer.new()
	_equipped_panel.custom_minimum_size = Vector2(304.0, 0.0)
	_equipped_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_equipped_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_equipped_panel.visible = false
	add_child(_equipped_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_equipped_panel.add_child(vbox)

	# Рвана бронзова стрічка "✦ СПОРЯДЖЕНО" зверху картки порівняння
	var badge_panel: PanelContainer = PanelContainer.new()
	var badge_style: StyleBox = _make_badge_ribbon_style()
	badge_panel.add_theme_stylebox_override("panel", badge_style)
	vbox.add_child(badge_panel)

	var badge_lbl: Label = Label.new()
	badge_lbl.text = "✦ СПОРЯДЖЕНО"
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.add_theme_font_size_override("font_size", 14)
	badge_lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	badge_panel.add_child(badge_lbl)

	# Рвана акварельно-тушева шапка рідкісності
	_eq_header_panel = PanelContainer.new()
	_eq_header_style = _make_rarity_header_style(ItemData.Rarity.COMMON)
	_eq_header_panel.add_theme_stylebox_override("panel", _eq_header_style)
	vbox.add_child(_eq_header_panel)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	_eq_header_panel.add_child(header)

	_eq_icon_frame = PanelContainer.new()
	_eq_icon_frame.custom_minimum_size = Vector2(54.0, 54.0)
	_eq_icon_frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_eq_icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_eq_icon_style = _make_icon_frame_style(ItemData.Rarity.COMMON)
	_eq_icon_frame.add_theme_stylebox_override("panel", _eq_icon_style)
	header.add_child(_eq_icon_frame)

	var eq_icon_overlay: Control = Control.new()
	eq_icon_overlay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eq_icon_overlay.size_flags_vertical = Control.SIZE_EXPAND_FILL
	eq_icon_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eq_icon_frame.add_child(eq_icon_overlay)

	_eq_icon_rect = TextureRect.new()
	_eq_icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eq_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_eq_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_eq_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eq_icon_overlay.add_child(_eq_icon_rect)

	_eq_enchant_label = _create_enchant_badge_label()
	eq_icon_overlay.add_child(_eq_enchant_label)

	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_box.add_theme_constant_override("separation", 3)
	header.add_child(title_box)

	_eq_title_label = Label.new()
	_eq_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_eq_title_label.add_theme_font_size_override("font_size", 16)
	title_box.add_child(_eq_title_label)

	var sub_row: HBoxContainer = HBoxContainer.new()
	title_box.add_child(sub_row)

	_eq_slot_label = Label.new()
	_eq_slot_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eq_slot_label.add_theme_font_size_override("font_size", 12)
	_eq_slot_label.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	sub_row.add_child(_eq_slot_label)

	_eq_rarity_label = Label.new()
	_eq_rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_eq_rarity_label.add_theme_font_size_override("font_size", 12)
	sub_row.add_child(_eq_rarity_label)

	vbox.add_child(HSeparator.new())

	_eq_stats_vbox = VBoxContainer.new()
	_eq_stats_vbox.add_theme_constant_override("separation", 4)
	vbox.add_child(_eq_stats_vbox)

	vbox.add_child(HSeparator.new())

	_eq_price_label = Label.new()
	_eq_price_label.add_theme_font_size_override("font_size", 13)
	_eq_price_label.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	vbox.add_child(_eq_price_label)

	_eq_desc_label = Label.new()
	_eq_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_eq_desc_label.add_theme_font_size_override("font_size", 13)
	_eq_desc_label.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	vbox.add_child(_eq_desc_label)

func _build_main_item_panel() -> void:
	_main_panel = PanelContainer.new()
	_main_panel.custom_minimum_size = Vector2(312.0, 0.0)
	_main_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_main_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_main_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_main_panel.add_child(vbox)

	# Рвана шапка рідкісності з безрамковим хрестиком-клинками закриття
	_main_header_panel = PanelContainer.new()
	_main_header_style = _make_rarity_header_style(ItemData.Rarity.COMMON)
	_main_header_panel.add_theme_stylebox_override("panel", _main_header_style)
	vbox.add_child(_main_header_panel)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	_main_header_panel.add_child(header)

	_main_icon_frame = PanelContainer.new()
	_main_icon_frame.custom_minimum_size = Vector2(54.0, 54.0)
	_main_icon_frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_main_icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_main_icon_style = _make_icon_frame_style(ItemData.Rarity.COMMON)
	_main_icon_frame.add_theme_stylebox_override("panel", _main_icon_style)
	header.add_child(_main_icon_frame)

	var main_icon_overlay: Control = Control.new()
	main_icon_overlay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_icon_overlay.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_icon_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main_icon_frame.add_child(main_icon_overlay)

	_icon_rect = TextureRect.new()
	_icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_icon_overlay.add_child(_icon_rect)

	_main_enchant_label = _create_enchant_badge_label()
	main_icon_overlay.add_child(_main_enchant_label)

	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_box.add_theme_constant_override("separation", 3)
	header.add_child(title_box)

	var top_title_row: HBoxContainer = HBoxContainer.new()
	top_title_row.add_theme_constant_override("separation", 6)
	title_box.add_child(top_title_row)

	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.add_theme_font_size_override("font_size", 16)
	top_title_row.add_child(_title_label)

	# Невеликий правий запас, щоб довгі назви не наїжджали на кутовий хрестик закриття
	var title_right_pad: Control = Control.new()
	title_right_pad.custom_minimum_size = Vector2(18.0, 0.0)
	title_right_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_title_row.add_child(title_right_pad)

	var sub_row: HBoxContainer = HBoxContainer.new()
	title_box.add_child(sub_row)

	_slot_label = Label.new()
	_slot_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slot_label.add_theme_font_size_override("font_size", 12)
	_slot_label.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	sub_row.add_child(_slot_label)

	_rarity_label = Label.new()
	_rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rarity_label.add_theme_font_size_override("font_size", 12)
	sub_row.add_child(_rarity_label)

	vbox.add_child(HSeparator.new())

	# Таблиця характеристик із кольоровим порівнянням
	_stats_vbox = VBoxContainer.new()
	_stats_vbox.add_theme_constant_override("separation", 4)
	vbox.add_child(_stats_vbox)

	vbox.add_child(HSeparator.new())

	_price_label = Label.new()
	_price_label.add_theme_font_size_override("font_size", 13)
	_price_label.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	vbox.add_child(_price_label)

	_desc_label = Label.new()
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.add_theme_font_size_override("font_size", 13)
	_desc_label.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	vbox.add_child(_desc_label)

	_hint_label = Label.new()
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.add_theme_font_size_override("font_size", 11)
	_hint_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	vbox.add_child(_hint_label)

	# Кнопки дій показуються лише на сенсорних пристроях (Android / iOS), на ПК працюють ПКМ та Drag & Drop
	_touch_actions_sep = HSeparator.new()
	_touch_actions_sep.visible = false
	vbox.add_child(_touch_actions_sep)

	_touch_actions_box = VBoxContainer.new()
	_touch_actions_box.add_theme_constant_override("separation", 6)
	_touch_actions_box.visible = false
	vbox.add_child(_touch_actions_box)

	_btn_primary = Button.new()
	_btn_primary.custom_minimum_size = Vector2(0.0, 42.0)
	_btn_primary.focus_mode = Control.FOCUS_NONE
	_btn_primary.pressed.connect(_on_primary_pressed)
	_touch_actions_box.add_child(_btn_primary)

	_btn_drop = Button.new()
	_btn_drop.text = "Викинути на землю"
	_btn_drop.custom_minimum_size = Vector2(0.0, 38.0)
	_btn_drop.focus_mode = Control.FOCUS_NONE
	_btn_drop.pressed.connect(_on_drop_pressed)
	_touch_actions_box.add_child(_btn_drop)

	# Хрестик закриття впритул у верхньому правому куті картки
	UIPalette.attach_corner_close_button(_main_panel, _on_close_pressed, 24.0, 10.0, 10.0, "Закрити")

func _create_enchant_badge_label() -> Label:
	var lbl: Label = Label.new()
	lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	lbl.offset_left = 3.0
	lbl.offset_top = 0.0
	lbl.offset_right = 38.0
	lbl.offset_bottom = 18.0
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	lbl.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.hide()
	return lbl

## Відображення картки предмета + автоматичне парне порівняння з одягненим у той самий слот
func show_item(slot_index: int, item: ItemData, compared_equipped: EquipmentData = null) -> void:
	if item == null:
		close_card()
		return

	_current_slot_index = slot_index
	_current_item = item

	var eq_item: EquipmentData = item as EquipmentData if item is EquipmentData else null
	var has_compare: bool = (eq_item != null and compared_equipped != null)

	# 1. Заповнення основної (правої) картки обраного предмета
	_apply_rarity_header(_main_header_style, _main_icon_style, item.rarity)
	_icon_rect.texture = item.icon
	if _main_enchant_label != null:
		if eq_item != null and eq_item.enchant_level > 0:
			_main_enchant_label.text = "+%d" % eq_item.enchant_level
			_main_enchant_label.show()
		else:
			_main_enchant_label.hide()

	var base_title: String = eq_item.get_display_name() if eq_item != null else item.name
	_title_label.text = base_title if item.quantity <= 1 else (base_title + " x" + str(item.quantity))
	_title_label.add_theme_color_override("font_color", ItemData.get_rarity_text_color(item.rarity))

	_slot_label.text = _get_slot_label(eq_item.slot_type) if eq_item != null else _get_type_label(item.type)
	_rarity_label.text = ItemData.get_rarity_label_uk(item.rarity)
	_rarity_label.add_theme_color_override("font_color", ItemData.get_rarity_text_color(item.rarity))

	if item.quantity > 1:
		_price_label.text = "Ціна продажу: %d зол. (разом: %d зол.)" % [item.price, item.price * item.quantity]
	else:
		_price_label.text = "Ціна продажу: %d зол." % item.price
	_desc_label.text = item.description if not item.description.is_empty() else "Опис відсутній."

	var is_touch_ui: bool = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.force_touch_controls:
		is_touch_ui = true

	if _touch_actions_sep != null:
		_touch_actions_sep.visible = is_touch_ui
	if _touch_actions_box != null:
		_touch_actions_box.visible = is_touch_ui
	if _hint_label != null:
		_hint_label.visible = not is_touch_ui
		if eq_item != null:
			_hint_label.text = "ПКМ — одягнути  •  Перетягни на гравця або за вікно"
		elif item.type == ItemData.ItemType.CONSUMABLE:
			_hint_label.text = "ПКМ — використати  •  На кошик — видалити"
		else:
			_hint_label.text = "На кошик — видалити  •  За межі вікна — викинути"

	if eq_item != null:
		_btn_primary.text = "Замінити спорядження" if has_compare else "Одягнути"
		_btn_primary.show()
	elif item.type == ItemData.ItemType.CONSUMABLE:
		_btn_primary.text = "Використати"
		_btn_primary.show()
	else:
		_btn_primary.hide()

	# 2. Заповнення статів + парне порівняння з одягненою річчю
	if has_compare:
		_populate_comparison_stats(_eq_stats_vbox, compared_equipped, eq_item, false)
		_populate_comparison_stats(_stats_vbox, eq_item, compared_equipped, true)

		_apply_rarity_header(_eq_header_style, _eq_icon_style, compared_equipped.rarity)
		_eq_icon_rect.texture = compared_equipped.icon
		if _eq_enchant_label != null:
			if compared_equipped.enchant_level > 0:
				_eq_enchant_label.text = "+%d" % compared_equipped.enchant_level
				_eq_enchant_label.show()
			else:
				_eq_enchant_label.hide()

		_eq_title_label.text = compared_equipped.get_display_name()
		_eq_title_label.add_theme_color_override("font_color", ItemData.get_rarity_text_color(compared_equipped.rarity))
		_eq_slot_label.text = _get_slot_label(compared_equipped.slot_type)
		_eq_rarity_label.text = ItemData.get_rarity_label_uk(compared_equipped.rarity)
		_eq_rarity_label.add_theme_color_override("font_color", ItemData.get_rarity_text_color(compared_equipped.rarity))
		_eq_price_label.text = "Ціна продажу: %d зол." % compared_equipped.price
		_eq_desc_label.text = compared_equipped.description if not compared_equipped.description.is_empty() else "Опис відсутній."
		_equipped_panel.visible = true
	else:
		_equipped_panel.visible = false
		_populate_single_item_stats(_stats_vbox, item)

	show()

## Закриття картки та скидання вибору
func close_card() -> void:
	_current_slot_index = -1
	_current_item = null
	if _equipped_panel != null:
		_equipped_panel.visible = false
	hide()

func _populate_single_item_stats(container: VBoxContainer, item: ItemData) -> void:
	_clear_children(container)
	if item is EquipmentData:
		var eq: EquipmentData = item as EquipmentData
		var stats_list: Array[Dictionary] = _extract_equipment_metrics(eq)
		for m: Dictionary in stats_list:
			var val: float = float(m["val"])
			if not is_zero_approx(val):
				_add_stat_row(container, str(m["label"]), "+%d" % int(roundf(val)), UIPalette.STAT_POSITIVE)
	elif item.type == ItemData.ItemType.CONSUMABLE:
		_add_stat_row(container, "Ефект", "Відновлює здоров'я", UIPalette.STAT_POSITIVE)

	container.visible = container.get_child_count() > 0

## Побудова синхронізованих рядків порівняння з підсвіткою кращих (зелений) та гірших (червоний) параметрів
func _populate_comparison_stats(container: VBoxContainer, target_eq: EquipmentData, other_eq: EquipmentData, show_delta: bool) -> void:
	_clear_children(container)
	var m_self: Array[Dictionary] = _extract_equipment_metrics(target_eq)
	var m_other: Array[Dictionary] = _extract_equipment_metrics(other_eq)
	for i: int in range(m_self.size()):
		var v_self: float = float(m_self[i]["val"])
		var v_other: float = float(m_other[i]["val"])
		if is_zero_approx(v_self) and is_zero_approx(v_other):
			continue
		var diff: int = int(roundf(v_self)) - int(roundf(v_other))
		var val_col: Color = UIPalette.STAT_POSITIVE if diff > 0 else (UIPalette.STAT_NEGATIVE if diff < 0 else UIPalette.TEXT_PRIMARY)
		var val_str: String = str(int(roundf(v_self)))
		if show_delta and diff != 0:
			val_str += " (%+d)" % diff
		_add_stat_row(container, str(m_self[i]["label"]), val_str, val_col)

	container.visible = container.get_child_count() > 0

func _extract_equipment_metrics(eq: EquipmentData) -> Array[Dictionary]:
	return [
		{"label": "Фізична шкода",    "val": eq.get_effective_damage()},
		{"label": "Фізичний захист",  "val": eq.get_effective_defense()},
		{"label": "Сила",             "val": eq.get_effective_bonus_stat(eq.bonus_strength)},
		{"label": "Спритність",       "val": eq.get_effective_bonus_stat(eq.bonus_dexterity)},
		{"label": "Інтелект",         "val": eq.get_effective_bonus_stat(eq.bonus_intelligence)},
		{"label": "Витривалість",     "val": eq.get_effective_bonus_stat(eq.bonus_constitution)},
		{"label": "Швидкість руху",   "val": eq.get_effective_bonus_stat(eq.bonus_speed)},
		{"label": "Слоти інвентарю",  "val": float(eq.bonus_inventory_slots)}
	]

func _add_stat_row(container: VBoxContainer, label_text: String, value_text: String, value_color: Color) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	container.add_child(row)

	var l_name: Label = Label.new()
	l_name.text = label_text + ":"
	l_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_name.add_theme_font_size_override("font_size", 13)
	l_name.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	row.add_child(l_name)

	var l_val: Label = Label.new()
	l_val.text = value_text
	l_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l_val.add_theme_font_size_override("font_size", 13)
	l_val.add_theme_color_override("font_color", value_color)
	row.add_child(l_val)

func _apply_rarity_header(header_style: StyleBoxTexture, icon_style: StyleBoxTexture, rarity: ItemData.Rarity) -> void:
	if header_style != null:
		header_style.modulate_color = _get_rarity_header_tint(rarity)
	if icon_style != null:
		var border_col: Color = ItemData.get_rarity_border_color(rarity)
		icon_style.modulate_color = Color.WHITE.lerp(border_col, 0.45)

func _get_rarity_header_tint(rarity: ItemData.Rarity) -> Color:
	match rarity:
		ItemData.Rarity.UNCOMMON:
			return Color(0.18, 0.44, 0.28, 0.94)
		ItemData.Rarity.RARE:
			return Color(0.16, 0.36, 0.62, 0.94)
		ItemData.Rarity.EPIC:
			return Color(0.40, 0.21, 0.60, 0.94)
		ItemData.Rarity.LEGENDARY:
			return Color(0.62, 0.38, 0.14, 0.96)
		_:
			return Color(0.28, 0.26, 0.23, 0.90)

func _make_badge_ribbon_style() -> StyleBox:
	if ResourceLoader.exists(TEX_BADGE_EQUIPPED):
		var st: StyleBoxTexture = StyleBoxTexture.new()
		st.texture = load(TEX_BADGE_EQUIPPED) as Texture2D
		st.texture_margin_left = 24.0
		st.texture_margin_right = 24.0
		st.texture_margin_top = 6.0
		st.texture_margin_bottom = 6.0
		st.content_margin_left = 12.0
		st.content_margin_right = 12.0
		st.content_margin_top = 5.0
		st.content_margin_bottom = 5.0
		return st
	var fallback: StyleBoxFlat = StyleBoxFlat.new()
	fallback.bg_color = UIPalette.INK_WARM_GLOW
	fallback.content_margin_top = 4.0
	fallback.content_margin_bottom = 4.0
	return fallback

func _make_rarity_header_style(rarity: ItemData.Rarity) -> StyleBoxTexture:
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(TEX_CARD_HEADER):
		st.texture = load(TEX_CARD_HEADER) as Texture2D
	st.texture_margin_left = 20.0
	st.texture_margin_right = 20.0
	st.texture_margin_top = 14.0
	st.texture_margin_bottom = 14.0
	st.content_margin_left = 10.0
	st.content_margin_right = 10.0
	st.content_margin_top = 10.0
	st.content_margin_bottom = 10.0
	st.modulate_color = _get_rarity_header_tint(rarity)
	return st

func _make_icon_frame_style(rarity: ItemData.Rarity) -> StyleBoxTexture:
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(TEX_SLOT_FRAME):
		st.texture = load(TEX_SLOT_FRAME) as Texture2D
	st.texture_margin_left = 6.0
	st.texture_margin_right = 6.0
	st.texture_margin_top = 6.0
	st.texture_margin_bottom = 6.0
	st.content_margin_left = 3.0
	st.content_margin_right = 3.0
	st.content_margin_top = 3.0
	st.content_margin_bottom = 3.0
	st.modulate_color = Color.WHITE.lerp(ItemData.get_rarity_border_color(rarity), 0.45)
	return st

func _clear_children(node: Node) -> void:
	for child: Node in node.get_children():
		child.queue_free()

func _on_primary_pressed() -> void:
	if _current_item == null or _current_slot_index < 0:
		return
	if _current_item is EquipmentData:
		equip_requested.emit(_current_slot_index)
	elif _current_item.type == ItemData.ItemType.CONSUMABLE:
		use_requested.emit(_current_slot_index)

func _on_drop_pressed() -> void:
	if _current_slot_index >= 0:
		drop_requested.emit(_current_slot_index)

func _on_close_pressed() -> void:
	close_card()
	card_closed.emit()

## Колір назви предмета відповідно до рідкісності
static func get_rarity_color(rarity: ItemData.Rarity) -> Color:
	return ItemData.get_rarity_text_color(rarity)

func _get_slot_label(slot_type: EquipmentData.EquipmentSlot) -> String:
	match slot_type:
		EquipmentData.EquipmentSlot.WEAPON:
			return "Топірець / Зброя"
		EquipmentData.EquipmentSlot.OFFHAND:
			return "Магічна палиця"
		EquipmentData.EquipmentSlot.HEAD:
			return "Шолом / Капелюх"
		EquipmentData.EquipmentSlot.CHEST:
			return "Жупан / Сорочка"
		EquipmentData.EquipmentSlot.OUTERWEAR:
			return "Верхній одяг"
		EquipmentData.EquipmentSlot.LEGS:
			return "Штани"
		EquipmentData.EquipmentSlot.FEET:
			return "Чоботи"
		EquipmentData.EquipmentSlot.BELT:
			return "Пояс"
		EquipmentData.EquipmentSlot.AMULET:
			return "Намисто"
		EquipmentData.EquipmentSlot.ACCESSORY, EquipmentData.EquipmentSlot.RING_2:
			return "Перстень"
		EquipmentData.EquipmentSlot.KNIFE:
			return "Ніж"
		EquipmentData.EquipmentSlot.POUCH:
			return "Мішечок"
		EquipmentData.EquipmentSlot.RUNE_1, EquipmentData.EquipmentSlot.RUNE_2, EquipmentData.EquipmentSlot.RUNE_3, EquipmentData.EquipmentSlot.RUNE_4:
			return "Руна / Реліквія"
		_:
			return "Спорядження"

func _get_type_label(item_type: ItemData.ItemType) -> String:
	match item_type:
		ItemData.ItemType.WEAPON:
			return "Зброя"
		ItemData.ItemType.ARMOR:
			return "Броня"
		ItemData.ItemType.CONSUMABLE:
			return "Витратне"
		ItemData.ItemType.RESOURCE:
			return "Ресурс"
		ItemData.ItemType.QUEST:
			return "Квестове"
		_:
			return "Різне"
