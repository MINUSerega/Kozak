extends PanelContainer
class_name ItemActionCard

## Сигнали дій гравця з вибраним предметом (універсальні для ПК та сенсорних екранів)
signal equip_requested(slot_index: int)
signal use_requested(slot_index: int)
signal drop_requested(slot_index: int)
signal card_closed

var _current_slot_index: int = -1
var _current_item: ItemData = null

var _icon_rect: TextureRect = null
var _title_label: Label = null
var _meta_label: Label = null
var _stats_label: Label = null
var _desc_label: Label = null
var _btn_primary: Button = null
var _btn_drop: Button = null

func _ready() -> void:
	name = "ItemActionCard"
	_build_layout()
	hide()

## Побудова адаптивної картки предмета, зручної для натискання пальцем і мишею
func _build_layout() -> void:
	set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -760.0
	offset_right = -476.0
	offset_top = -220.0
	offset_bottom = 220.0

	if String(ProjectSettings.get_setting("gui/theme/custom", "")).is_empty():
		var panel_style: StyleBoxFlat = StyleBoxFlat.new()
		panel_style.bg_color = Color(0.09, 0.08, 0.08, 0.94)
		panel_style.border_color = Color(0.76, 0.60, 0.28, 0.95)
		panel_style.set_border_width_all(2)
		panel_style.set_corner_radius_all(8)
		panel_style.set_content_margin_all(14)
		add_theme_stylebox_override("panel", panel_style)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)

	# Заголовок із іконкою та кнопкою закриття
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)

	_icon_rect = TextureRect.new()
	_icon_rect.custom_minimum_size = Vector2(48.0, 48.0)
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(_icon_rect)

	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_box)

	_title_label = Label.new()
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.add_theme_font_size_override("font_size", 18)
	title_box.add_child(_title_label)

	_meta_label = Label.new()
	_meta_label.add_theme_font_size_override("font_size", 13)
	_meta_label.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	title_box.add_child(_meta_label)

	var close_btn: Button = Button.new()
	close_btn.text = "×"
	close_btn.custom_minimum_size = Vector2(36.0, 36.0)
	close_btn.add_theme_font_size_override("font_size", 22)
	close_btn.add_theme_color_override("font_color", Color(0.894, 0.839, 0.733))
	close_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.88))
	var close_normal: StyleBoxFlat = StyleBoxFlat.new()
	close_normal.bg_color = Color(0.14, 0.14, 0.17, 0.9)
	close_normal.border_color = Color(0.824, 0.714, 0.506, 0.65)
	close_normal.set_border_width_all(1)
	var close_hover: StyleBoxFlat = StyleBoxFlat.new()
	close_hover.bg_color = Color(0.28, 0.22, 0.14, 0.95)
	close_hover.border_color = Color(0.894, 0.839, 0.733, 1.0)
	close_hover.set_border_width_all(1)
	close_btn.add_theme_stylebox_override("normal", close_normal)
	close_btn.add_theme_stylebox_override("hover", close_hover)
	close_btn.add_theme_stylebox_override("pressed", close_normal)
	close_btn.add_theme_stylebox_override("focus", close_hover)
	close_btn.pressed.connect(_on_close_pressed)
	header.add_child(close_btn)

	vbox.add_child(HSeparator.new())

	# Характеристики предмета (для зброї та броні)
	_stats_label = Label.new()
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_label.add_theme_font_size_override("font_size", 14)
	_stats_label.add_theme_color_override("font_color", Color(0.55, 0.95, 0.60))
	vbox.add_child(_stats_label)

	# Опис предмета
	_desc_label = Label.new()
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_desc_label.add_theme_font_size_override("font_size", 14)
	_desc_label.add_theme_color_override("font_color", Color(0.88, 0.86, 0.82))
	vbox.add_child(_desc_label)

	vbox.add_child(HSeparator.new())

	# Кнопки дій (збільшена висота для комфортного натискання пальцем на Android / iOS)
	var actions_box: VBoxContainer = VBoxContainer.new()
	actions_box.add_theme_constant_override("separation", 8)
	vbox.add_child(actions_box)

	_btn_primary = Button.new()
	_btn_primary.custom_minimum_size = Vector2(0.0, 44.0)
	_btn_primary.pressed.connect(_on_primary_pressed)
	actions_box.add_child(_btn_primary)

	_btn_drop = Button.new()
	_btn_drop.text = "Викинути"
	_btn_drop.custom_minimum_size = Vector2(0.0, 40.0)
	_btn_drop.pressed.connect(_on_drop_pressed)
	actions_box.add_child(_btn_drop)

## Відображення картки для конкретного предмета в інвентарі
func show_item(slot_index: int, item: ItemData) -> void:
	if item == null:
		close_card()
		return

	_current_slot_index = slot_index
	_current_item = item

	_icon_rect.texture = item.icon
	var base_title: String = (item as EquipmentData).get_display_name() if item is EquipmentData else item.name
	_title_label.text = base_title if item.quantity <= 1 else (base_title + " x" + str(item.quantity))
	_title_label.add_theme_color_override("font_color", get_rarity_color(item.rarity))

	_meta_label.text = "%s • %s • %d зол." % [
		_get_type_label(item.type),
		_get_rarity_label(item.rarity),
		item.price
	]

	var stats_text: String = _build_stats_text(item)
	_stats_label.text = stats_text
	_stats_label.visible = not stats_text.is_empty()

	_desc_label.text = item.description if not item.description.is_empty() else "Опис відсутній."

	if item is EquipmentData:
		_btn_primary.text = "Одягнути"
		_btn_primary.show()
	elif item.type == ItemData.ItemType.CONSUMABLE:
		_btn_primary.text = "Використати"
		_btn_primary.show()
	else:
		_btn_primary.hide()

	show()

## Закриття картки та скидання вибору
func close_card() -> void:
	_current_slot_index = -1
	_current_item = null
	hide()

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

func _build_stats_text(item: ItemData) -> String:
	var lines: Array[String] = []
	if item is EquipmentData:
		var eq: EquipmentData = item as EquipmentData
		if eq.enchant_level > 0:
			lines.append("Заточка: +%d / +%d" % [eq.enchant_level, EquipmentData.MAX_ENCHANT_LEVEL])
		var eff_dmg: float = eq.get_effective_damage()
		var eff_def: float = eq.get_effective_defense()
		if eff_dmg > 0.0:
			lines.append("+%d Фіз. шкода" % int(roundf(eff_dmg)))
		if eff_def > 0.0:
			lines.append("+%d Броня" % int(roundf(eff_def)))
		if eq.bonus_strength != 0.0:
			lines.append("+%d Сила" % int(roundf(eq.get_effective_bonus_stat(eq.bonus_strength))))
		if eq.bonus_dexterity != 0.0:
			lines.append("+%d Спритність" % int(roundf(eq.get_effective_bonus_stat(eq.bonus_dexterity))))
		if eq.bonus_intelligence != 0.0:
			lines.append("+%d Інтелект" % int(roundf(eq.get_effective_bonus_stat(eq.bonus_intelligence))))
		if eq.bonus_constitution != 0.0:
			lines.append("+%d Витривалість" % int(roundf(eq.get_effective_bonus_stat(eq.bonus_constitution))))
		if eq.bonus_speed != 0.0:
			lines.append("+%d Швидкість руху" % int(roundf(eq.get_effective_bonus_stat(eq.bonus_speed))))
	elif item.type == ItemData.ItemType.CONSUMABLE:
		lines.append("Відновлює здоров'я у бою")

	return "\n".join(lines)

## Колір назви предмета відповідно до рідкісності
static func get_rarity_color(rarity: ItemData.Rarity) -> Color:
	match rarity:
		ItemData.Rarity.UNCOMMON:
			return Color(0.35, 0.90, 0.42)
		ItemData.Rarity.RARE:
			return Color(0.35, 0.65, 1.0)
		ItemData.Rarity.EPIC:
			return Color(0.78, 0.42, 1.0)
		ItemData.Rarity.LEGENDARY:
			return Color(1.0, 0.65, 0.18)
		_:
			return Color(0.92, 0.92, 0.92)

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

func _get_rarity_label(rarity: ItemData.Rarity) -> String:
	match rarity:
		ItemData.Rarity.UNCOMMON:
			return "Незвичне"
		ItemData.Rarity.RARE:
			return "Рідкісне"
		ItemData.Rarity.EPIC:
			return "Епічне"
		ItemData.Rarity.LEGENDARY:
			return "Легендарне"
		_:
			return "Звичайне"
