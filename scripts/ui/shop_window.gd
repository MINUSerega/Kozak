extends Control
class_name ShopWindow

## Сигнал закриття вікна торгівлі
signal closed

var _current_npc: NpcBase = null
var _player: Player = null

var _title_label: Label = null
var _gold_label: Label = null
var _status_label: Label = null
var _buy_list: VBoxContainer = null
var _sell_list: VBoxContainer = null

func _ready() -> void:
	name = "ShopWindow"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	hide()

func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.0, 0.0, 0.0, 0.58)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center_box: CenterContainer = CenterContainer.new()
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center_box)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(840.0, 600.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.11, 0.96)
	style.border_color = Color(0.84, 0.66, 0.28, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	center_box.add_child(panel)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	panel.add_child(root_vbox)

	# Заголовок крамниці + Золото гравця
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vbox.add_child(header)

	_title_label = Label.new()
	_title_label.text = "КРАМНИЦЯ"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_size_override("font_size", 21)
	_title_label.add_theme_color_override("font_color", Color(0.96, 0.82, 0.38))
	header.add_child(_title_label)

	_gold_label = Label.new()
	_gold_label.text = "Золото: 0"
	_gold_label.add_theme_font_size_override("font_size", 18)
	_gold_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28))
	header.add_child(_gold_label)

	var close_x: Button = Button.new()
	close_x.text = "X"
	close_x.custom_minimum_size = Vector2(40.0, 40.0)
	close_x.pressed.connect(close_shop)
	header.add_child(close_x)

	# Статусний рядок транзакції
	_status_label = Label.new()
	_status_label.text = "Оберіть товар для купівлі або продайте здобич з інвентарю."
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", Color(0.75, 0.85, 0.95))
	root_vbox.add_child(_status_label)

	# Вкладки «Купити» та «Продати» (зручно для ПК, смартфонів і планшетів)
	var tabs: TabContainer = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(tabs)

	_buy_list = _create_tab_list(tabs, "Купити у торговця")
	_sell_list = _create_tab_list(tabs, "Продати зі своєї сумки")

	# Нижня кнопка виходу
	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	root_vbox.add_child(footer)

	var btn_close: Button = Button.new()
	btn_close.text = "Закрити крамницю"
	btn_close.custom_minimum_size = Vector2(200.0, 44.0)
	btn_close.pressed.connect(close_shop)
	footer.add_child(btn_close)

func _create_tab_list(tabs: TabContainer, tab_title: String) -> VBoxContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = tab_title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)

	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	scroll.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)
	return vbox

## Відкриття крамниці для обраного NPC та гравця
func open_shop(npc: NpcBase, player: Player) -> void:
	if npc == null or player == null:
		return
	_current_npc = npc
	_player = player
	_title_label.text = "КРАМНИЦЯ — " + npc.display_name
	_set_status("Оберіть товар для купівлі або продайте здобич з інвентарю.", Color(0.75, 0.85, 0.95))
	refresh_shop()
	show()

func close_shop() -> void:
	hide()
	_current_npc = null
	closed.emit()

## Повне оновлення списків купівлі, продажу та балансу золота
func refresh_shop() -> void:
	if _current_npc == null or _player == null or not is_instance_valid(_player):
		return

	_gold_label.text = "Золото: %d" % _player.gold
	_populate_buy_list()
	_populate_sell_list()

func _populate_buy_list() -> void:
	_clear_children(_buy_list)
	var item_db: Node = get_node_or_null("/root/ItemDB")
	if item_db == null or not item_db.has_method("create_item"):
		return

	for item_id: String in _current_npc.shop_item_ids:
		var preview_var: Variant = item_db.call("create_item", item_id, 1)
		if not (preview_var is ItemData):
			continue
		var item: ItemData = preview_var as ItemData
		var buy_price: int = maxi(1, int(roundf(float(item.price) * _current_npc.buy_multiplier)))

		var row_panel: PanelContainer = _create_row_panel()
		_buy_list.add_child(row_panel)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row_panel.add_child(row)

		var icon: TextureRect = TextureRect.new()
		icon.texture = item.icon
		icon.custom_minimum_size = Vector2(46.0, 46.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)

		var info_box: VBoxContainer = VBoxContainer.new()
		info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_box)

		var name_lbl: Label = Label.new()
		name_lbl.text = item.name
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.add_theme_color_override("font_color", ItemActionCard.get_rarity_color(item.rarity))
		info_box.add_child(name_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = _get_short_summary(item)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 13)
		desc_lbl.add_theme_color_override("font_color", Color(0.78, 0.78, 0.80))
		info_box.add_child(desc_lbl)

		var btn_buy: Button = Button.new()
		btn_buy.text = "Купити (%d зол.)" % buy_price
		btn_buy.custom_minimum_size = Vector2(170.0, 44.0)
		btn_buy.disabled = _player.gold < buy_price
		btn_buy.pressed.connect(_on_buy_item_pressed.bind(item_id, buy_price))
		row.add_child(btn_buy)

func _populate_sell_list() -> void:
	_clear_children(_sell_list)

	if _player.inventory.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "У твоїй сумці зараз немає предметів для продажу."
		empty_lbl.add_theme_color_override("font_color", Color(0.68, 0.68, 0.72))
		_sell_list.add_child(empty_lbl)
		return

	for i: int in range(_player.inventory.size()):
		var item: ItemData = _player.inventory[i]
		if item == null:
			continue

		var unit_sell_price: int = maxi(1, int(roundf(float(item.price) * _current_npc.sell_multiplier)))
		var total_sell_price: int = unit_sell_price * maxi(1, item.quantity)

		var row_panel: PanelContainer = _create_row_panel()
		_sell_list.add_child(row_panel)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row_panel.add_child(row)

		var icon: TextureRect = TextureRect.new()
		icon.texture = item.icon
		icon.custom_minimum_size = Vector2(46.0, 46.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)

		var info_box: VBoxContainer = VBoxContainer.new()
		info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_box)

		var name_lbl: Label = Label.new()
		name_lbl.text = item.name if item.quantity <= 1 else ("%s x%d" % [item.name, item.quantity])
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.add_theme_color_override("font_color", ItemActionCard.get_rarity_color(item.rarity))
		info_box.add_child(name_lbl)

		var price_lbl: Label = Label.new()
		price_lbl.text = "Ціна продажу: %d зол. / шт." % unit_sell_price
		price_lbl.add_theme_font_size_override("font_size", 13)
		price_lbl.add_theme_color_override("font_color", Color(0.85, 0.80, 0.55))
		info_box.add_child(price_lbl)

		var btn_sell_one: Button = Button.new()
		btn_sell_one.text = "Продати (+%d)" % unit_sell_price
		btn_sell_one.custom_minimum_size = Vector2(140.0, 44.0)
		btn_sell_one.pressed.connect(_on_sell_item_pressed.bind(i, 1, unit_sell_price))
		row.add_child(btn_sell_one)

		if item.quantity > 1:
			var btn_sell_all: Button = Button.new()
			btn_sell_all.text = "Все (+%d)" % total_sell_price
			btn_sell_all.custom_minimum_size = Vector2(125.0, 44.0)
			btn_sell_all.pressed.connect(_on_sell_item_pressed.bind(i, item.quantity, unit_sell_price))
			row.add_child(btn_sell_all)

func _on_buy_item_pressed(item_id: String, buy_price: int) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if not _player.spend_gold(buy_price):
		_set_status("Недостатньо золота для купівлі!", Color(1.0, 0.45, 0.45))
		return

	var item_db: Node = get_node_or_null("/root/ItemDB")
	if item_db != null and item_db.has_method("create_item"):
		var created: Variant = item_db.call("create_item", item_id, 1)
		if created is ItemData:
			var new_item: ItemData = created as ItemData
			_player.add_item(new_item)
			_set_status("Куплено: %s (-%d зол.)" % [new_item.name, buy_price], Color(0.55, 1.0, 0.55))
			refresh_shop()

func _on_sell_item_pressed(slot_index: int, qty_to_sell: int, unit_price: int) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if slot_index < 0 or slot_index >= _player.inventory.size():
		refresh_shop()
		return

	var item: ItemData = _player.inventory[slot_index]
	var actual_qty: int = clampi(qty_to_sell, 1, maxi(1, item.quantity))
	var item_name: String = item.name
	var earned_gold: int = unit_price * actual_qty

	item.quantity -= actual_qty
	if item.quantity <= 0:
		_player.inventory.remove_at(slot_index)

	_player.add_gold(earned_gold)
	_player.inventory_updated.emit()

	_set_status("Продано: %s x%d (+%d зол.)" % [item_name, actual_qty, earned_gold], Color(1.0, 0.88, 0.35))
	refresh_shop()

func _create_row_panel() -> PanelContainer:
	var row_panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.14, 0.17, 0.90)
	style.border_color = Color(0.32, 0.30, 0.25, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	row_panel.add_theme_stylebox_override("panel", style)
	return row_panel

func _get_short_summary(item: ItemData) -> String:
	var parts: Array[String] = []
	if item is EquipmentData:
		var eq: EquipmentData = item as EquipmentData
		if eq.damage > 0.0:
			parts.append("+%d Шкода" % int(roundf(eq.damage)))
		if eq.defense > 0.0:
			parts.append("+%d Броня" % int(roundf(eq.defense)))
		if eq.bonus_strength != 0.0:
			parts.append("+%d Сила" % int(roundf(eq.bonus_strength)))
		if eq.bonus_speed != 0.0:
			parts.append("+%d Шв." % int(roundf(eq.bonus_speed)))
	if not item.description.is_empty():
		parts.append(item.description)
	return " • ".join(parts)

func _set_status(msg: String, color: Color) -> void:
	if _status_label != null:
		_status_label.text = msg
		_status_label.add_theme_color_override("font_color", color)

func _clear_children(container: Node) -> void:
	for child: Node in container.get_children():
		child.queue_free()
