extends Control
class_name BlacksmithWindow

## Сигнал закриття вікна кузні
signal closed

const SCENE_PATH: String = "res://ui/blacksmith_window.tscn"
const TEX_SUBPANEL: String = "res://ui/sprites/subpanel_ink.png"
const TEX_SLOT_FRAME: String = "res://ui/sprites/slot_ink.png"
const ICON_GOLD_PATH: String = "res://ui/sprites/icons/icon_coin_gold.png"

var _current_npc: NpcBase = null
var _player: Player = null
var _workshop_mode: String = "blacksmith" # "blacksmith" | "alchemy" | "cooking"

var _title_label: Label = null
var _gold_label: Label = null
var _status_label: Label = null
var _tabs: TabContainer = null
var _craft_list: VBoxContainer = null
var _salvage_list: VBoxContainer = null
var _enchant_list: VBoxContainer = null
var _btn_close: Button = null
var _btn_corner_close: Button = null
var _confirm_dialog: ConfirmDialog = null

## Створює екземпляр вікна зі сцени .tscn (із резервом на програмне створення)
static func instantiate_scene() -> BlacksmithWindow:
	if ResourceLoader.exists(SCENE_PATH):
		var packed: PackedScene = load(SCENE_PATH) as PackedScene
		if packed != null:
			return packed.instantiate() as BlacksmithWindow
	return BlacksmithWindow.new()

func _ready() -> void:
	name = "BlacksmithWindow"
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
	_craft_list = get_node_or_null("%CraftList") as VBoxContainer
	_salvage_list = get_node_or_null("%SalvageList") as VBoxContainer
	_enchant_list = get_node_or_null("%EnchantList") as VBoxContainer
	_btn_close = get_node_or_null("%BtnClose") as Button
	_btn_corner_close = get_node_or_null("%BtnCornerClose") as Button
	_confirm_dialog = get_node_or_null("%ConfirmDialog") as ConfirmDialog
	if _title_label == null or _tabs == null or _craft_list == null or _salvage_list == null or _enchant_list == null:
		return false
	if _btn_close != null and not _btn_close.pressed.is_connected(close_workshop):
		_btn_close.pressed.connect(close_workshop)
	if _btn_corner_close != null and not _btn_corner_close.pressed.is_connected(close_workshop):
		_btn_corner_close.pressed.connect(close_workshop)
	if _confirm_dialog == null:
		_confirm_dialog = ConfirmDialog.instantiate_scene()
		add_child(_confirm_dialog)
	return true

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _on_language_changed(_locale: String) -> void:
	apply_localization()
	if visible:
		_update_workshop_header()
		refresh_all_tabs()

func apply_localization() -> void:
	if _tabs != null:
		if _workshop_mode == "alchemy":
			_tabs.set_tab_title(0, LocalizationManager.t("NPC_BTN_ALCHEMY"))
		elif _workshop_mode == "cooking":
			_tabs.set_tab_title(0, LocalizationManager.t("NPC_BTN_COOKING"))
		else:
			_tabs.set_tab_title(0, LocalizationManager.t("BS_TAB_CRAFT"))
		_tabs.set_tab_title(1, LocalizationManager.t("BS_TAB_SALVAGE"))
		_tabs.set_tab_title(2, LocalizationManager.t("BS_TAB_ENCHANT"))
	if _btn_close != null:
		_btn_close.text = LocalizationManager.t("BS_CLOSE_BTN")
	if _btn_corner_close != null:
		_btn_corner_close.tooltip_text = LocalizationManager.t("BS_CLOSE_BTN")

func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(UIPalette.INK_DEEP, 0.70)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center_box: CenterContainer = CenterContainer.new()
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center_box)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(900.0, 640.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center_box.add_child(panel)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	panel.add_child(root_vbox)

	# Заголовок кузні + баланс золота з іконкою + хрестик-клинки
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vbox.add_child(header)

	_title_label = Label.new()
	_title_label.text = "КУЗНЯ ТА ВЕРСТАТ"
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

	# Рядок статусу операцій (Крафт / Утилізація / Заточка)
	_status_label = Label.new()
	_status_label.text = "Оберіть вкладку: Крафт, Утилізація або Заточка спорядження."
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	root_vbox.add_child(_status_label)

	# 3 вкладки економіки (Ink-Wash вкладки з game_theme.tres)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(_tabs)

	_craft_list = _create_tab_list(_tabs, "CraftTab")
	_salvage_list = _create_tab_list(_tabs, "SalvageTab")
	_enchant_list = _create_tab_list(_tabs, "EnchantTab")

	# Нижня кнопка закриття
	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	root_vbox.add_child(footer)

	_btn_close = Button.new()
	_btn_close.text = LocalizationManager.t("BS_CLOSE_BTN")
	_btn_close.custom_minimum_size = Vector2(200.0, 44.0)
	_btn_close.focus_mode = Control.FOCUS_NONE
	_btn_close.pressed.connect(close_workshop)
	footer.add_child(_btn_close)

	_btn_corner_close = UIPalette.attach_corner_close_button(panel, close_workshop, 26.0, 10.0, 10.0, LocalizationManager.t("BS_CLOSE_BTN"))

	_confirm_dialog = ConfirmDialog.new()
	add_child(_confirm_dialog)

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

## Відкриття майстерні для гравця (Кузня Богдана / Алхімія Мольфара / Кулінарія Соломії)
func open_workshop(npc: NpcBase, player: Player) -> void:
	if player == null or not is_instance_valid(player):
		return
	_current_npc = npc
	_player = player
	if npc != null and npc.is_alchemist():
		_workshop_mode = "alchemy"
	elif npc != null and npc.is_cook():
		_workshop_mode = "cooking"
	else:
		_workshop_mode = "blacksmith"

	if _tabs != null and _tabs.get_tab_count() >= 3:
		var is_smithy: bool = _workshop_mode == "blacksmith"
		_tabs.set_tab_hidden(1, not is_smithy)
		_tabs.set_tab_hidden(2, not is_smithy)
		if not is_smithy:
			_tabs.current_tab = 0

	apply_localization()
	_update_workshop_header()
	if _workshop_mode == "alchemy":
		_set_status(LocalizationManager.t("ALCHEMY_DEFAULT_STATUS"), UIPalette.TEXT_SECONDARY)
	elif _workshop_mode == "cooking":
		_set_status(LocalizationManager.t("COOKING_DEFAULT_STATUS"), UIPalette.TEXT_SECONDARY)
	else:
		_set_status(LocalizationManager.t("BS_DEFAULT_STATUS"), UIPalette.TEXT_SECONDARY)
	refresh_all_tabs()
	show()
	UIPalette.animate_window_open(self)

func _update_workshop_header() -> void:
	if _title_label == null:
		return
	var npc_title: String = _current_npc.get_localized_name() if _current_npc != null and is_instance_valid(_current_npc) else LocalizationManager.t("BS_DEFAULT_TITLE")
	if _workshop_mode == "alchemy":
		_title_label.text = LocalizationManager.tf("ALCHEMY_TITLE_FMT", [npc_title])
	elif _workshop_mode == "cooking":
		_title_label.text = LocalizationManager.tf("COOKING_TITLE_FMT", [npc_title])
	else:
		_title_label.text = LocalizationManager.tf("BS_TITLE_FMT", [npc_title])

func _recipe_matches_station(recipe: RecipeData) -> bool:
	if recipe == null:
		return false
	var st_id: String = recipe.get_station_id()
	match _workshop_mode:
		"alchemy":
			return st_id == "alchemy"
		"cooking":
			return st_id == "cooking"
		_:
			return st_id == "blacksmith" or recipe.id == "rcp_0003" or recipe.id == "rcp_0004" or recipe.id == "rcp_0005"

func handle_cancel_input() -> bool:
	if _confirm_dialog != null and _confirm_dialog.visible:
		_confirm_dialog.close_dialog()
		return true
	return false

func close_workshop() -> void:
	if _confirm_dialog != null:
		_confirm_dialog.close_dialog()
	hide()
	_current_npc = null
	closed.emit()

func refresh_all_tabs() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	_gold_label.text = InventoryWindow.format_number(_player.gold)
	_populate_craft_tab()
	_populate_salvage_tab()
	_populate_enchant_tab()
	UIPalette.apply_current_text_scale(self)

# ==============================================================================
# ВКЛАДКА 1: БАГАТОШАРОВИЙ КРАФТ
# ==============================================================================
func _populate_craft_tab() -> void:
	_clear_children(_craft_list)
	var recipe_db: RecipeDB = GameDB.recipes
	var item_db: ItemDB = GameDB.items
	if recipe_db == null or item_db == null:
		return

	var recipes: Array[RecipeData] = recipe_db.get_all_recipes()
	for recipe: RecipeData in recipes:
		if not _recipe_matches_station(recipe):
			continue
		var res_item: ItemData = item_db.get_template(recipe.result_item_id)
		if res_item == null:
			continue

		var row_panel: PanelContainer = _create_row_panel()
		_craft_list.add_child(row_panel)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row_panel.add_child(row)

		row.add_child(_create_item_icon_frame(res_item))

		var info_box: VBoxContainer = VBoxContainer.new()
		info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(info_box)

		var title_lbl: Label = Label.new()
		var qty_suffix: String = (" x%d" % recipe.result_qty) if recipe.result_qty > 1 else ""
		title_lbl.text = "[%s] %s%s" % [LocalizationManager.recipe_category(recipe.category), res_item.get_localized_name(), qty_suffix]
		title_lbl.add_theme_font_size_override("font_size", 16)
		title_lbl.add_theme_color_override("font_color", ItemActionCard.get_rarity_color(res_item.rarity))
		info_box.add_child(title_lbl)

		var req_parts: Array[String] = []
		for ing: ItemQuantity in recipe.ingredients:
			var have_qty: int = _player.count_item_by_id(ing.item_id)
			var ing_name: String = item_db.get_localized_name(ing.item_id)
			req_parts.append("%s: %d/%d" % [ing_name, have_qty, ing.quantity])
		if recipe.gold_cost > 0:
			req_parts.append(LocalizationManager.tf("BS_GOLD_WORD", [recipe.gold_cost]))

		var req_lbl: Label = Label.new()
		req_lbl.text = LocalizationManager.tf("BS_REQ_FMT", ["  •  ".join(req_parts)])
		req_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		req_lbl.add_theme_font_size_override("font_size", 15)
		req_lbl.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
		info_box.add_child(req_lbl)

		var can_make: bool = CraftingSystem.can_craft(recipe.id, _player)
		var btn_craft: Button = Button.new()
		btn_craft.text = LocalizationManager.t("BS_BTN_CRAFT")
		btn_craft.custom_minimum_size = Vector2(150.0, 44.0)
		btn_craft.focus_mode = Control.FOCUS_NONE
		btn_craft.disabled = not can_make
		btn_craft.pressed.connect(_on_craft_pressed.bind(recipe.id))
		row.add_child(btn_craft)

func _on_craft_pressed(recipe_id: String) -> void:
	if _player == null:
		return
	if CraftingSystem.can_craft(recipe_id, _player) and not CraftingSystem.has_room_for_result(recipe_id, _player):
		_set_status(LocalizationManager.t("INV_FULL_NOTICE"), UIPalette.STAT_NEGATIVE)
		return
	var crafted: ItemData = CraftingSystem.craft_recipe(recipe_id, _player)
	if crafted != null:
		AudioManager.play_sfx("craft_ok")
		_set_status(LocalizationManager.tf("BS_CRAFTED_FMT", [crafted.get_localized_name(), crafted.quantity]), UIPalette.STAT_POSITIVE)
		refresh_all_tabs()
	else:
		_set_status(LocalizationManager.t("BS_CRAFT_FAIL"), UIPalette.STAT_NEGATIVE)

# ==============================================================================
# ВКЛАДКА 2: УТИЛІЗАЦІЯ (РОЗБИРАННЯ РЕЧЕЙ НА РЕСУРСИ)
# ==============================================================================
func _populate_salvage_tab() -> void:
	_clear_children(_salvage_list)
	var item_db: ItemDB = GameDB.items
	var found_any: bool = false

	for i: int in range(_player.inventory.size()):
		var item: ItemData = _player.inventory[i]
		if not (item is EquipmentData):
			continue
		found_any = true
		var eq: EquipmentData = item as EquipmentData
		var yields: Array[Dictionary] = _calculate_salvage_yield(eq)

		var row_panel: PanelContainer = _create_row_panel()
		_salvage_list.add_child(row_panel)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row_panel.add_child(row)

		row.add_child(_create_item_icon_frame(eq))

		var info_box: VBoxContainer = VBoxContainer.new()
		info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(info_box)

		var title_lbl: Label = Label.new()
		title_lbl.text = eq.get_display_name()
		title_lbl.add_theme_font_size_override("font_size", 16)
		title_lbl.add_theme_color_override("font_color", ItemActionCard.get_rarity_color(eq.rarity))
		info_box.add_child(title_lbl)

		var yield_texts: Array[String] = []
		for y: Dictionary in yields:
			yield_texts.append("%s x%d" % [_get_item_name(item_db, str(y["id"])), int(y["qty"])])

		var yield_lbl: Label = Label.new()
		yield_lbl.text = LocalizationManager.tf("BS_YIELD_FMT", [", ".join(yield_texts)])
		yield_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		yield_lbl.add_theme_font_size_override("font_size", 15)
		yield_lbl.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE)
		info_box.add_child(yield_lbl)

		var btn_salvage: Button = Button.new()
		btn_salvage.text = LocalizationManager.t("BS_BTN_SALVAGE")
		btn_salvage.custom_minimum_size = Vector2(150.0, 44.0)
		btn_salvage.focus_mode = Control.FOCUS_NONE
		btn_salvage.pressed.connect(_on_salvage_pressed.bind(i))
		row.add_child(btn_salvage)

	if not found_any:
		var empty_lbl: Label = Label.new()
		empty_lbl.text = LocalizationManager.t("BS_SALVAGE_EMPTY")
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
		_salvage_list.add_child(empty_lbl)

## Перевіряє, чи вмістяться ресурси з розбирання (слот самої розібраної речі звільняється до видачі)
func _salvage_fits(eq: EquipmentData) -> bool:
	if _player == null:
		return false
	var item_db: ItemDB = GameDB.items
	if item_db == null:
		return true
	var yield_items: Array[ItemData] = []
	for y: Dictionary in _calculate_salvage_yield(eq):
		var res_obj: ItemData = item_db.create_item(str(y["id"]), int(y["qty"]))
		if res_obj != null:
			yield_items.append(res_obj)
	return _player.can_fit_items(yield_items, 1)

func _calculate_salvage_yield(eq: EquipmentData) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var rarity_bonus: int = int(eq.rarity)
	var ench_bonus: int = maxi(0, eq.enchant_level)

	if eq.slot_type == EquipmentData.EquipmentSlot.WEAPON or eq.slot_type == EquipmentData.EquipmentSlot.OFFHAND:
		results.append({"id": "res_0004", "qty": 2 + rarity_bonus})
		results.append({"id": "res_0003", "qty": 1 + mini(2, rarity_bonus)})
	else:
		results.append({"id": "res_0001", "qty": 2 + rarity_bonus})
		results.append({"id": "res_0004", "qty": 1 + mini(2, rarity_bonus)})

	if rarity_bonus >= int(ItemData.Rarity.RARE) or ench_bonus > 0:
		results.append({"id": "res_0006", "qty": maxi(1, rarity_bonus - 1 + ench_bonus)})

	return results

func _on_salvage_pressed(slot_index: int) -> void:
	if _player == null or slot_index < 0 or slot_index >= _player.inventory.size():
		refresh_all_tabs()
		return
	var item: ItemData = _player.inventory[slot_index]
	if not (item is EquipmentData):
		return

	var eq: EquipmentData = item as EquipmentData
	if not _salvage_fits(eq):
		_set_status(LocalizationManager.t("INV_FULL_NOTICE"), UIPalette.STAT_NEGATIVE)
		return
	if _confirm_dialog != null:
		var item_db: ItemDB = GameDB.items
		var yields: Array[Dictionary] = _calculate_salvage_yield(eq)
		var yield_texts: Array[String] = []
		for y: Dictionary in yields:
			yield_texts.append("%s x%d" % [_get_item_name(item_db, str(y["id"])), int(y["qty"])])
		var warn_txt: String = ""
		if eq.rarity >= ItemData.Rarity.RARE or eq.enchant_level > 0:
			warn_txt = LocalizationManager.t("BS_SALVAGE_WARN")
		_confirm_dialog.open_confirm(
			LocalizationManager.t("BS_SALVAGE_TITLE"),
			LocalizationManager.tf("BS_SALVAGE_BODY", [eq.get_display_name(), ", ".join(yield_texts)]),
			LocalizationManager.t("BS_BTN_SALVAGE"),
			_execute_salvage.bind(slot_index),
			LocalizationManager.t("UI_CANCEL"),
			true,
			warn_txt
		)
		return
	_execute_salvage(slot_index)

func _execute_salvage(slot_index: int) -> void:
	if _player == null or slot_index < 0 or slot_index >= _player.inventory.size():
		refresh_all_tabs()
		return
	var item: ItemData = _player.inventory[slot_index]
	if not (item is EquipmentData):
		return

	var eq: EquipmentData = item as EquipmentData
	if not _salvage_fits(eq):
		_set_status(LocalizationManager.t("INV_FULL_NOTICE"), UIPalette.STAT_NEGATIVE)
		return
	var eq_name: String = eq.get_display_name()
	var yields: Array[Dictionary] = _calculate_salvage_yield(eq)

	_player.inventory.remove_at(slot_index)

	var item_db: ItemDB = GameDB.items
	var received_parts: Array[String] = []
	if item_db != null:
		for y: Dictionary in yields:
			var y_id: String = str(y["id"])
			var y_qty: int = int(y["qty"])
			var res_obj: ItemData = item_db.create_item(y_id, y_qty)
			if res_obj != null:
				_player.add_item(res_obj)
				received_parts.append("%s x%d" % [res_obj.get_localized_name(), y_qty])

	_player.inventory_updated.emit()
	if _player.achievements != null:
		_player.achievements.add_stat("items_salvaged", 1.0, _player)
	_set_status(LocalizationManager.tf("BS_SALVAGED_FMT", [eq_name, ", ".join(received_parts)]), UIPalette.GOLD_BRIGHT)
	refresh_all_tabs()

# ==============================================================================
# ВКЛАДКА 3: ЗАТОЧКА (ЕНЧАНТУВАННЯ +1..+15 У СТИЛІ LINEAGE 2)
# ==============================================================================
func _populate_enchant_tab() -> void:
	_clear_children(_enchant_list)
	var item_db: ItemDB = GameDB.items

	var scroll_wpn_qty: int = _player.count_item_by_id("con_0002")
	var scroll_arm_qty: int = _player.count_item_by_id("con_0003")

	var summary_panel: PanelContainer = _create_row_panel(Color(1.12, 1.02, 0.86, 0.72))
	_enchant_list.add_child(summary_panel)

	var summary_lbl: Label = Label.new()
	summary_lbl.text = LocalizationManager.tf("BS_SCROLLS_SUMMARY", [
		_get_item_name(item_db, "con_0002"),
		scroll_wpn_qty,
		_get_item_name(item_db, "con_0003"),
		scroll_arm_qty,
		EquipmentData.SAFE_ENCHANT_LEVEL
	])
	summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_lbl.add_theme_font_size_override("font_size", 14)
	summary_lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	summary_panel.add_child(summary_lbl)

	var found_any: bool = false

	# 1. Спочатку показуємо одягнені речі гравця
	for slot_key: Variant in _player.equipped_items.keys():
		var eq: EquipmentData = _player.equipped_items[slot_key] as EquipmentData
		if eq != null:
			found_any = true
			_add_enchant_row(item_db, eq, true, int(slot_key))

	# 2. Далі показуємо екіпірування із сумки
	for i: int in range(_player.inventory.size()):
		if _player.inventory[i] is EquipmentData:
			found_any = true
			_add_enchant_row(item_db, _player.inventory[i] as EquipmentData, false, i)

	if not found_any:
		var empty_lbl: Label = Label.new()
		empty_lbl.text = LocalizationManager.t("BS_ENCHANT_EMPTY")
		empty_lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
		_enchant_list.add_child(empty_lbl)

func _add_enchant_row(item_db: ItemDB, eq: EquipmentData, is_equipped: bool, ref_index: int) -> void:
	var row_panel: PanelContainer = _create_row_panel()
	_enchant_list.add_child(row_panel)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row_panel.add_child(row)

	row.add_child(_create_item_icon_frame(eq))

	var info_box: VBoxContainer = VBoxContainer.new()
	info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info_box)

	var tag: String = LocalizationManager.t("BS_TAG_EQUIPPED") if is_equipped else LocalizationManager.t("BS_TAG_BAG")
	var title_lbl: Label = Label.new()
	title_lbl.text = tag + eq.get_display_name()
	title_lbl.add_theme_font_size_override("font_size", 16)
	title_lbl.add_theme_color_override("font_color", ItemActionCard.get_rarity_color(eq.rarity))
	info_box.add_child(title_lbl)

	var is_max: bool = eq.enchant_level >= EquipmentData.MAX_ENCHANT_LEVEL
	var scroll_id: String = eq.get_required_scroll_id()
	var scroll_name: String = _get_item_name(item_db, scroll_id)
	var gold_cost: int = eq.get_enchant_gold_cost()
	var chance: float = eq.get_next_enchant_chance()
	var chance_pct: int = int(roundf(chance * 100.0))

	var details_lbl: Label = Label.new()
	if is_max:
		details_lbl.text = LocalizationManager.tf("BS_ENCHANT_MAX", [EquipmentData.MAX_ENCHANT_LEVEL])
		details_lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	else:
		var risk_note: String = LocalizationManager.t("BS_RISK_SAFE") if chance_pct >= 100 else LocalizationManager.t("BS_RISK_CRYSTAL")
		var stat_preview: String = _get_enchant_stat_preview(eq)
		details_lbl.text = LocalizationManager.tf("BS_ENCHANT_ROW_FMT", [stat_preview, chance_pct, risk_note, scroll_name, gold_cost])
		details_lbl.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE if chance_pct >= 100 else UIPalette.RARITY_LEGENDARY_TEXT)
	details_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details_lbl.add_theme_font_size_override("font_size", 15)
	info_box.add_child(details_lbl)

	var has_scroll: bool = _player.count_item_by_id(scroll_id) >= 1
	var has_gold: bool = _player.gold >= gold_cost

	var btn_ench: Button = Button.new()
	btn_ench.text = LocalizationManager.t("BS_BTN_MAX") if is_max else LocalizationManager.tf("BS_BTN_ENCHANT", [eq.enchant_level + 1])
	btn_ench.custom_minimum_size = Vector2(174.0, 44.0)
	btn_ench.focus_mode = Control.FOCUS_NONE
	btn_ench.disabled = is_max or not has_scroll or not has_gold
	btn_ench.pressed.connect(_on_enchant_pressed.bind(is_equipped, ref_index))
	row.add_child(btn_ench)

func _get_enchant_stat_preview(eq: EquipmentData) -> String:
	var next_lvl: int = eq.enchant_level + 1
	if eq.damage > 0.0:
		var cur_d: int = int(roundf(eq.get_effective_damage()))
		var next_d: int = int(roundf(eq.damage + float(next_lvl) * (eq.damage * 0.12 + 2.0)))
		return LocalizationManager.tf("BS_PREVIEW_DMG", [cur_d, next_d])
	if eq.defense > 0.0:
		var cur_a: int = int(roundf(eq.get_effective_defense()))
		var next_a: int = int(roundf(eq.defense + float(next_lvl) * (eq.defense * 0.12 + 1.5)))
		return LocalizationManager.tf("BS_PREVIEW_ARMOR", [cur_a, next_a])
	return LocalizationManager.t("BS_PREVIEW_BONUS")

func _on_enchant_pressed(is_equipped: bool, ref_index: int) -> void:
	if _player == null or not is_instance_valid(_player):
		return

	var eq: EquipmentData = null
	if is_equipped:
		eq = _player.equipped_items.get(ref_index) as EquipmentData
	elif ref_index >= 0 and ref_index < _player.inventory.size():
		eq = _player.inventory[ref_index] as EquipmentData

	if eq == null or eq.enchant_level >= EquipmentData.MAX_ENCHANT_LEVEL:
		refresh_all_tabs()
		return

	var scroll_id: String = eq.get_required_scroll_id()
	var gold_cost: int = eq.get_enchant_gold_cost()
	if _player.count_item_by_id(scroll_id) < 1 or _player.gold < gold_cost:
		_set_status(LocalizationManager.t("BS_NO_SCROLL_GOLD"), UIPalette.STAT_NEGATIVE)
		return

	var chance: float = eq.get_next_enchant_chance()

	# Якщо речі грозить поломка, кристали мають мати місце в сумці (слоти речі й останнього свитка звільняться)
	var item_db_check: ItemDB = GameDB.items
	if chance < 1.0 and item_db_check != null:
		var crystal_probe: ItemData = item_db_check.create_item("res_0006", maxi(1, eq.enchant_level))
		if crystal_probe != null:
			var freed_slots: int = (0 if is_equipped else 1) + (1 if _player.count_item_by_id(scroll_id) == 1 else 0)
			var crystal_items: Array[ItemData] = [crystal_probe]
			if not _player.can_fit_items(crystal_items, freed_slots):
				_set_status(LocalizationManager.t("INV_FULL_NOTICE"), UIPalette.STAT_NEGATIVE)
				return
	if chance < 1.0 and _confirm_dialog != null:
		var chance_pct: int = int(roundf(chance * 100.0))
		_confirm_dialog.open_confirm(
			LocalizationManager.tf("BS_RISKY_TITLE", [eq.enchant_level + 1]),
			LocalizationManager.tf("BS_RISKY_BODY", [eq.get_display_name(), eq.enchant_level + 1, chance_pct, gold_cost]),
			LocalizationManager.t("BS_RISKY_BTN"),
			_execute_enchant.bind(is_equipped, ref_index),
			LocalizationManager.t("UI_CANCEL"),
			true,
			LocalizationManager.t("BS_RISKY_WARN")
		)
		return
	_execute_enchant(is_equipped, ref_index)

func _execute_enchant(is_equipped: bool, ref_index: int) -> void:
	if _player == null or not is_instance_valid(_player):
		return

	var eq: EquipmentData = null
	if is_equipped:
		eq = _player.equipped_items.get(ref_index) as EquipmentData
	elif ref_index >= 0 and ref_index < _player.inventory.size():
		eq = _player.inventory[ref_index] as EquipmentData

	if eq == null or eq.enchant_level >= EquipmentData.MAX_ENCHANT_LEVEL:
		refresh_all_tabs()
		return

	var scroll_id: String = eq.get_required_scroll_id()
	var gold_cost: int = eq.get_enchant_gold_cost()
	if _player.count_item_by_id(scroll_id) < 1 or _player.gold < gold_cost:
		_set_status(LocalizationManager.t("BS_NO_SCROLL_GOLD"), UIPalette.STAT_NEGATIVE)
		return

	var chance: float = eq.get_next_enchant_chance()

	# Якщо речі грозить поломка, кристали мають мати місце в сумці (слоти речі й останнього свитка звільняться)
	var item_db_check: ItemDB = GameDB.items
	if chance < 1.0 and item_db_check != null:
		var crystal_probe: ItemData = item_db_check.create_item("res_0006", maxi(1, eq.enchant_level))
		if crystal_probe != null:
			var freed_slots: int = (0 if is_equipped else 1) + (1 if _player.count_item_by_id(scroll_id) == 1 else 0)
			var crystal_items: Array[ItemData] = [crystal_probe]
			if not _player.can_fit_items(crystal_items, freed_slots):
				_set_status(LocalizationManager.t("INV_FULL_NOTICE"), UIPalette.STAT_NEGATIVE)
				return
	_player.remove_item_by_id(scroll_id, 1)
	_player.spend_gold(gold_cost)

	var settings: GameSettings = GameSettings.get_instance()
	var save_mgr: SaveManager = SaveManager.get_instance()

	if randf() <= chance:
		eq.enchant_level += 1
		if is_equipped:
			_player.equip_item(eq)
		else:
			_player.inventory_updated.emit()

		if settings != null:
			settings.rumble_gamepad(0.45, 0.35, 0.16)
		if save_mgr != null:
			save_mgr.request_autosave(true)

		AudioManager.play_sfx("enchant_ok")
		if _player.achievements != null:
			_player.achievements.set_max_stat("max_enchant_level", float(eq.enchant_level), _player)
		_set_status(LocalizationManager.tf("BS_ENCHANT_OK", [eq.get_display_name()]), UIPalette.STAT_POSITIVE)
	else:
		var broken_name: String = eq.get_display_name()
		var crystals_qty: int = maxi(1, eq.enchant_level)

		if is_equipped:
			_player.unequip_slot(ref_index)
		else:
			_player.inventory.remove_at(ref_index)
			_player.inventory_updated.emit()

		var item_db: ItemDB = GameDB.items
		if item_db != null:
			var crystal_obj: ItemData = item_db.create_item("res_0006", crystals_qty)
			if crystal_obj != null:
				_player.add_item(crystal_obj)

		if settings != null:
			settings.rumble_gamepad(0.70, 0.80, 0.25)
		if save_mgr != null:
			save_mgr.request_autosave(true)

		var crystal_name: String = _get_item_name(item_db, "res_0006")
		AudioManager.play_sfx("enchant_fail")
		_set_status(LocalizationManager.tf("BS_ENCHANT_FAIL", [broken_name, crystal_name, crystals_qty]), UIPalette.STAT_NEGATIVE)

	refresh_all_tabs()

# ==============================================================================
# ДОПОМІЖНІ ФУНКЦІЇ UI (INK-WASH)
# ==============================================================================
func _create_row_panel(tint: Color = Color(0.95, 0.92, 0.88, 0.84)) -> PanelContainer:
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
	st.modulate_color = tint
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

func _get_item_name(item_db: ItemDB, item_id: String) -> String:
	if item_db != null:
		return item_db.get_localized_name(item_id)
	return LocalizationManager.item_name(item_id, item_id)

func _set_status(msg: String, color: Color) -> void:
	if _status_label != null:
		_status_label.text = msg
		_status_label.add_theme_color_override("font_color", color)

func _clear_children(container: Node) -> void:
	for child: Node in container.get_children():
		child.queue_free()
