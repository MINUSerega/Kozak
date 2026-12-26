extends Control
class_name ShopWindow

## Сигнал закриття вікна торгівлі
signal closed

const SCENE_PATH: String = "res://ui/shop_window.tscn"
const TEX_SUBPANEL: String = "res://ui/sprites/subpanel_ink.png"
const TEX_SLOT_FRAME: String = "res://ui/sprites/slot_ink.png"
const ICON_GOLD_PATH: String = "res://ui/sprites/icons/icon_coin_gold.png"

var _current_npc: NpcBase = null
var _player: Player = null

var _title_label: Label = null
var _gold_label: Label = null
var _status_label: Label = null
var _tabs: TabContainer = null
var _buy_list: VBoxContainer = null
var _sell_list: VBoxContainer = null
var _btn_close: Button = null
var _btn_corner_close: Button = null

## Створює екземпляр вікна зі сцени .tscn (із резервом на програмне створення)
static func instantiate_scene() -> ShopWindow:
	if ResourceLoader.exists(SCENE_PATH):
		var packed: PackedScene = load(SCENE_PATH) as PackedScene
		if packed != null:
			return packed.instantiate() as ShopWindow
	return ShopWindow.new()

func _ready() -> void:
	name = "ShopWindow"
	if not _bind_scene_nodes():
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		_build_ui()
	apply_localization()
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)
	hide()

func _bind_scene_nodes() -> bool:
	_title_label = get_node_or_null("%TitleLabel") as Label
	_gold_label = get_node_or_null("%GoldLabel") as Label
	_status_label = get_node_or_null("%StatusLabel") as Label
	_tabs = get_node_or_null("%Tabs") as TabContainer
	_buy_list = get_node_or_null("%BuyList") as VBoxContainer
	_sell_list = get_node_or_null("%SellList") as VBoxContainer
	_btn_close = get_node_or_null("%BtnClose") as Button
	_btn_corner_close = get_node_or_null("%BtnCornerClose") as Button
	if _title_label == null or _tabs == null or _buy_list == null or _sell_list == null:
		return false
	if _btn_close != null and not _btn_close.pressed.is_connected(close_shop):
		_btn_close.pressed.connect(close_shop)
	if _btn_corner_close != null and not _btn_corner_close.pressed.is_connected(close_shop):
		_btn_corner_close.pressed.connect(close_shop)
	return true

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _on_language_changed(_locale: String) -> void:
	apply_localization()
	if visible:
		if _current_npc != null and is_instance_valid(_current_npc):
			_title_label.text = LocalizationManager.tf("SHOP_TITLE_FMT", [_current_npc.get_localized_name()])
		refresh_shop()

func apply_localization() -> void:
	if _tabs != null:
		_tabs.set_tab_title(0, LocalizationManager.t("SHOP_TAB_BUY"))
		_tabs.set_tab_title(1, LocalizationManager.t("SHOP_TAB_SELL"))
	if _btn_close != null:
		_btn_close.text = LocalizationManager.t("SHOP_CLOSE_BTN")
	if _btn_corner_close != null:
		_btn_corner_close.tooltip_text = LocalizationManager.t("SHOP_CLOSE_BTN")

func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(UIPalette.INK_DEEP, 0.68)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center_box: CenterContainer = CenterContainer.new()
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center_box)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(860.0, 620.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center_box.add_child(panel)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	panel.add_child(root_vbox)

	# Заголовок крамниці + Золото гравця з іконкою + хрестик-клинки
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vbox.add_child(header)

	_title_label = Label.new()
	_title_label.text = "КРАМНИЦЯ"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIPalette.style_window_title(_title_label)
	header.add_child(_title_label)

	var gold_box: HBoxContainer = HBoxContainer.new()
	gold_box.add_theme_constant_override("separation", 6)
	header.add_child(gold_box)

	if ResourceLoader.exists(ICON_GOLD_PATH):
		var gold_icon: TextureRect = TextureRect.new()
		gold_icon.texture = load(ICON_GOLD_PATH) as Texture2D
		gold_icon.custom_minimum_size = Vector2(20.0, 20.0)
		gold_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gold_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		gold_box.add_child(gold_icon)

	_gold_label = Label.new()
	_gold_label.text = "0"
	_gold_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_gold_label.add_theme_font_size_override("font_size", 18)
	_gold_label.add_theme_color_override("font_color", UIPalette.CURRENCY_GOLD)
	gold_box.add_child(_gold_label)

	var header_close_pad: Control = Control.new()
	header_close_pad.custom_minimum_size = Vector2(24.0, 0.0)
	header_close_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(header_close_pad)

	root_vbox.add_child(HSeparator.new())

	# Статусний рядок транзакції
	_status_label = Label.new()
	_status_label.text = "Оберіть товар для купівлі або продайте здобич з інвентарю."
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	root_vbox.add_child(_status_label)

	# Вкладки «Купити» та «Продати» (Ink-Wash вкладки з game_theme.tres)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(_tabs)

	_buy_list = _create_tab_list(_tabs, "BuyTab")
	_sell_list = _create_tab_list(_tabs, "SellTab")

	# Нижня кнопка виходу
	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	root_vbox.add_child(footer)

	_btn_close = Button.new()
	_btn_close.text = LocalizationManager.t("SHOP_CLOSE_BTN")
	_btn_close.custom_minimum_size = Vector2(200.0, 44.0)
	_btn_close.focus_mode = Control.FOCUS_NONE
	_btn_close.pressed.connect(close_shop)
	footer.add_child(_btn_close)

	_btn_corner_close = UIPalette.attach_corner_close_button(panel, close_shop, 26.0, 10.0, 10.0, LocalizationManager.t("SHOP_CLOSE_BTN"))

func _create_tab_list(tabs: TabContainer, tab_title: String) -> VBoxContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = tab_title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)

	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 8)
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
	apply_localization()
	_title_label.text = LocalizationManager.tf("SHOP_TITLE_FMT", [npc.get_localized_name()])
	_set_status(LocalizationManager.t("SHOP_DEFAULT_STATUS"), UIPalette.TEXT_SECONDARY)
	refresh_shop()
	show()
	UIPalette.animate_window_open(self)

func close_shop() -> void:
	hide()
	_current_npc = null
	closed.emit()

## Повне оновлення списків купівлі, продажу та балансу золота
func refresh_shop() -> void:
	if _current_npc == null or _player == null or not is_instance_valid(_player):
		return

	_gold_label.text = InventoryWindow.format_number(_player.gold)
	_populate_buy_list()
	_populate_sell_list()
	UIPalette.apply_current_text_scale(self)

func _populate_buy_list() -> void:
	_clear_children(_buy_list)
	var item_db: ItemDB = GameDB.items
	if item_db == null:
		return

	for item_id: String in _current_npc.shop_item_ids:
		var item: ItemData = item_db.get_template(item_id)
		if item == null:
			continue
		var buy_price: int = maxi(1, int(roundf(float(item.price) * _current_npc.buy_multiplier)))

		var row_panel: PanelContainer = _create_row_panel()
		_buy_list.add_child(row_panel)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row_panel.add_child(row)

		row.add_child(_create_item_icon_frame(item))

		var info_box: VBoxContainer = VBoxContainer.new()
		info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(info_box)

		var name_lbl: Label = Label.new()
		name_lbl.text = item.get_localized_name()
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.add_theme_color_override("font_color", ItemActionCard.get_rarity_color(item.rarity))
		info_box.add_child(name_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = _get_short_summary(item)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 15)
		desc_lbl.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
		info_box.add_child(desc_lbl)

		var btn_buy: Button = Button.new()
		btn_buy.text = LocalizationManager.tf("SHOP_BTN_BUY", [buy_price])
		btn_buy.custom_minimum_size = Vector2(174.0, 44.0)
		btn_buy.focus_mode = Control.FOCUS_NONE
		btn_buy.disabled = _player.gold < buy_price
		btn_buy.pressed.connect(_on_buy_item_pressed.bind(item_id, buy_price))
		row.add_child(btn_buy)

func _populate_sell_list() -> void:
	_clear_children(_sell_list)

	if _player.inventory.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = LocalizationManager.t("SHOP_EMPTY_BAG")
		empty_lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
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

		row.add_child(_create_item_icon_frame(item))

		var info_box: VBoxContainer = VBoxContainer.new()
		info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(info_box)

		var disp_name: String = (item as EquipmentData).get_display_name() if item is EquipmentData else item.get_localized_name()
		var name_lbl: Label = Label.new()
		name_lbl.text = disp_name if item.quantity <= 1 else ("%s x%d" % [disp_name, item.quantity])
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.add_theme_color_override("font_color", ItemActionCard.get_rarity_color(item.rarity))
		info_box.add_child(name_lbl)

		var price_lbl: Label = Label.new()
		price_lbl.text = LocalizationManager.tf("SHOP_SELL_UNIT_FMT", [unit_sell_price])
		price_lbl.add_theme_font_size_override("font_size", 15)
		price_lbl.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
		info_box.add_child(price_lbl)

		var btn_sell_one: Button = Button.new()
		btn_sell_one.text = LocalizationManager.tf("SHOP_BTN_SELL_ONE", [unit_sell_price])
		btn_sell_one.custom_minimum_size = Vector2(146.0, 44.0)
		btn_sell_one.focus_mode = Control.FOCUS_NONE
		btn_sell_one.pressed.connect(_on_sell_item_pressed.bind(i, 1, unit_sell_price))
		row.add_child(btn_sell_one)

		if item.quantity > 1:
			var btn_sell_all: Button = Button.new()
			btn_sell_all.text = LocalizationManager.tf("SHOP_BTN_SELL_ALL", [total_sell_price])
			btn_sell_all.custom_minimum_size = Vector2(128.0, 44.0)
			btn_sell_all.focus_mode = Control.FOCUS_NONE
			btn_sell_all.pressed.connect(_on_sell_item_pressed.bind(i, item.quantity, unit_sell_price))
			row.add_child(btn_sell_all)

func _on_buy_item_pressed(item_id: String, buy_price: int) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var item_db: ItemDB = GameDB.items
	if item_db == null:
		return
	var new_item: ItemData = item_db.create_item(item_id, 1)
	if new_item == null:
		return

	# Спочатку перевіряємо місце в сумці — щоб не списати золото за товар, який нікуди покласти
	var purchase_items: Array[ItemData] = [new_item]
	if not _player.can_fit_items(purchase_items):
		_set_status(LocalizationManager.t("INV_FULL_NOTICE"), UIPalette.STAT_NEGATIVE)
		return
	if not _player.spend_gold(buy_price):
		_set_status(LocalizationManager.t("SHOP_NO_GOLD"), UIPalette.STAT_NEGATIVE)
		return

	_player.add_item(new_item)
	AudioManager.play_sfx("gold_coin")
	_set_status(LocalizationManager.tf("SHOP_BOUGHT_FMT", [new_item.get_localized_name(), buy_price]), UIPalette.STAT_POSITIVE)
	refresh_shop()

func _on_sell_item_pressed(slot_index: int, qty_to_sell: int, unit_price: int) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if slot_index < 0 or slot_index >= _player.inventory.size():
		refresh_shop()
		return

	var item: ItemData = _player.inventory[slot_index]
	var actual_qty: int = clampi(qty_to_sell, 1, maxi(1, item.quantity))
	var item_name: String = (item as EquipmentData).get_display_name() if item is EquipmentData else item.get_localized_name()
	var earned_gold: int = unit_price * actual_qty

	item.quantity -= actual_qty
	if item.quantity <= 0:
		_player.inventory.remove_at(slot_index)

	_player.add_gold(earned_gold)
	_player.inventory_updated.emit()

	AudioManager.play_sfx("gold_coin")
	_set_status(LocalizationManager.tf("SHOP_SOLD_FMT", [item_name, actual_qty, earned_gold]), UIPalette.GOLD_BRIGHT)
	refresh_shop()

func _create_row_panel() -> PanelContainer:
	var row_panel: PanelContainer = PanelContainer.new()
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(TEX_SUBPANEL):
		st.texture = load(TEX_SUBPANEL) as Texture2D
	st.texture_margin_left = 14.0
	st.texture_margin_right = 14.0
	st.texture_margin_top = 10.0
	st.texture_margin_bottom = 10.0
	st.content_margin_left = 12.0
	st.content_margin_right = 12.0
	st.content_margin_top = 10.0
	st.content_margin_bottom = 10.0
	st.modulate_color = Color(0.95, 0.92, 0.88, 0.84)
	row_panel.add_theme_stylebox_override("panel", st)
	return row_panel

func _create_item_icon_frame(item: ItemData) -> PanelContainer:
	var frame: PanelContainer = PanelContainer.new()
	frame.custom_minimum_size = Vector2(50.0, 50.0)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var st: StyleBoxTexture = StyleBoxTexture.new()
	var rarity_tex: Texture2D = ItemData.get_rarity_slot_texture(item.rarity) if item != null else null
	if rarity_tex != null:
		st.texture = rarity_tex
		st.modulate_color = Color.WHITE
	elif ResourceLoader.exists(TEX_SLOT_FRAME):
		st.texture = load(TEX_SLOT_FRAME) as Texture2D
		if item != null:
			st.modulate_color = Color.WHITE.lerp(ItemData.get_rarity_border_color(item.rarity), 0.42)
	st.texture_margin_left = 5.0
	st.texture_margin_right = 5.0
	st.texture_margin_top = 5.0
	st.texture_margin_bottom = 5.0
	st.content_margin_left = 2.0
	st.content_margin_right = 2.0
	st.content_margin_top = 2.0
	st.content_margin_bottom = 2.0
	frame.add_theme_stylebox_override("panel", st)

	var icon: TextureRect = TextureRect.new()
	icon.texture = item.get_icon() if item != null else null
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(icon)
	return frame

func _get_short_summary(item: ItemData) -> String:
	var parts: Array[String] = []
	if item is EquipmentData:
		var eq: EquipmentData = item as EquipmentData
		if eq.damage > 0.0:
			parts.append(LocalizationManager.tf("SHOP_SHORT_DMG", [int(roundf(eq.damage))]))
		if eq.defense > 0.0:
			parts.append(LocalizationManager.tf("SHOP_SHORT_DEF", [int(roundf(eq.defense))]))
		if eq.bonus_strength != 0.0:
			parts.append(LocalizationManager.tf("SHOP_SHORT_STR", [int(roundf(eq.bonus_strength))]))
		if eq.bonus_speed != 0.0:
			parts.append(LocalizationManager.tf("SHOP_SHORT_SPD", [int(roundf(eq.bonus_speed))]))
	var loc_desc: String = item.get_localized_description()
	if not loc_desc.is_empty():
		parts.append(loc_desc)
	return " • ".join(parts)

func _set_status(msg: String, color: Color) -> void:
	if _status_label != null:
		_status_label.text = msg
		_status_label.add_theme_color_override("font_color", color)

func _clear_children(container: Node) -> void:
	for child: Node in container.get_children():
		child.queue_free()
