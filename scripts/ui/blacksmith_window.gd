extends Control
class_name BlacksmithWindow

## Сигнал закриття вікна кузні
signal closed

var _current_npc: NpcBase = null
var _player: Player = null

var _title_label: Label = null
var _gold_label: Label = null
var _status_label: Label = null
var _craft_list: VBoxContainer = null
var _salvage_list: VBoxContainer = null
var _enchant_list: VBoxContainer = null

func _ready() -> void:
	name = "BlacksmithWindow"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	hide()

func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.0, 0.0, 0.0, 0.62)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center_box: CenterContainer = CenterContainer.new()
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center_box)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(880.0, 620.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.10, 0.96)
	style.border_color = Color(0.86, 0.56, 0.24, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	center_box.add_child(panel)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	panel.add_child(root_vbox)

	# Заголовок кузні + баланс золота
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vbox.add_child(header)

	_title_label = Label.new()
	_title_label.text = "КУЗНЯ ТА ВЕРСТАТ"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_size_override("font_size", 21)
	_title_label.add_theme_color_override("font_color", Color(0.98, 0.76, 0.34))
	header.add_child(_title_label)

	_gold_label = Label.new()
	_gold_label.text = "Золото: 0"
	_gold_label.add_theme_font_size_override("font_size", 18)
	_gold_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28))
	header.add_child(_gold_label)

	var close_x: Button = Button.new()
	close_x.text = "X"
	close_x.custom_minimum_size = Vector2(40.0, 40.0)
	close_x.pressed.connect(close_workshop)
	header.add_child(close_x)

	# Рядок статусу операцій (Крафт / Утилізація / Заточка)
	_status_label = Label.new()
	_status_label.text = "Оберіть вкладку: Крафт, Утилізація або Заточка спорядження."
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", Color(0.78, 0.86, 0.96))
	root_vbox.add_child(_status_label)

	# 3 вкладки економіки Lineage 2
	var tabs: TabContainer = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(tabs)

	_craft_list = _create_tab_list(tabs, "Крафт")
	_salvage_list = _create_tab_list(tabs, "Утилізація")
	_enchant_list = _create_tab_list(tabs, "Заточка (+1..+15)")

	# Нижня кнопка закриття
	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	root_vbox.add_child(footer)

	var btn_close: Button = Button.new()
	btn_close.text = "Вийти з кузні"
	btn_close.custom_minimum_size = Vector2(200.0, 44.0)
	btn_close.pressed.connect(close_workshop)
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

## Відкриття майстерні для гравця
func open_workshop(npc: NpcBase, player: Player) -> void:
	if player == null or not is_instance_valid(player):
		return
	_current_npc = npc
	_player = player
	var npc_title: String = npc.display_name if npc != null else "Майстерня"
	_title_label.text = "КУЗНЯ — " + npc_title
	_set_status("Крафть матеріали й спорядження, розбирай зайві речі або заточуй клинки (до +3 безпечно!).", Color(0.78, 0.86, 0.96))
	refresh_all_tabs()
	show()

func close_workshop() -> void:
	hide()
	_current_npc = null
	closed.emit()

func refresh_all_tabs() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	_gold_label.text = "Золото: %d" % _player.gold
	_populate_craft_tab()
	_populate_salvage_tab()
	_populate_enchant_tab()

# ==============================================================================
# ВКЛАДКА 1: БАГАТОШАРОВИЙ КРАФТ
# ==============================================================================
func _populate_craft_tab() -> void:
	_clear_children(_craft_list)
	var recipe_db: RecipeDB = RecipeDB.get_instance()
	var item_db: Node = get_node_or_null("/root/ItemDB")
	if recipe_db == null or item_db == null:
		return

	var recipes: Array[Dictionary] = recipe_db.get_all_recipes()
	for recipe: Dictionary in recipes:
		var recipe_id: String = str(recipe.get("id", ""))
		var category: String = str(recipe.get("category", ""))
		var res_id: String = str(recipe.get("result_item_id", ""))
		var res_qty: int = int(recipe.get("result_qty", 1))
		var gold_cost: int = int(recipe.get("gold_cost", 0))

		var preview_var: Variant = item_db.call("create_item", res_id, res_qty)
		if not (preview_var is ItemData):
			continue
		var res_item: ItemData = preview_var as ItemData

		var row_panel: PanelContainer = _create_row_panel()
		_craft_list.add_child(row_panel)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row_panel.add_child(row)

		var icon: TextureRect = TextureRect.new()
		icon.texture = res_item.icon
		icon.custom_minimum_size = Vector2(46.0, 46.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)

		var info_box: VBoxContainer = VBoxContainer.new()
		info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_box)

		var title_lbl: Label = Label.new()
		var qty_suffix: String = (" x%d" % res_qty) if res_qty > 1 else ""
		title_lbl.text = "[%s] %s%s" % [category, res_item.name, qty_suffix]
		title_lbl.add_theme_font_size_override("font_size", 16)
		title_lbl.add_theme_color_override("font_color", ItemActionCard.get_rarity_color(res_item.rarity))
		info_box.add_child(title_lbl)

		var req_parts: Array[String] = []
		var ingredients: Array = recipe.get("ingredients", []) as Array
		for ing_var: Variant in ingredients:
			if ing_var is Dictionary:
				var ing: Dictionary = ing_var as Dictionary
				var ing_id: String = str(ing.get("item_id", ""))
				var need_qty: int = int(ing.get("qty", 1))
				var have_qty: int = _player.count_item_by_id(ing_id)
				var ing_name: String = _get_item_name(item_db, ing_id)
				req_parts.append("%s: %d/%d" % [ing_name, have_qty, need_qty])
		if gold_cost > 0:
			req_parts.append("Золото: %d" % gold_cost)

		var req_lbl: Label = Label.new()
		req_lbl.text = "Потрібно: " + "  •  ".join(req_parts)
		req_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		req_lbl.add_theme_font_size_override("font_size", 13)
		req_lbl.add_theme_color_override("font_color", Color(0.82, 0.82, 0.85))
		info_box.add_child(req_lbl)

		var can_make: bool = recipe_db.can_craft(recipe_id, _player)
		var btn_craft: Button = Button.new()
		btn_craft.text = "Скрафтити"
		btn_craft.custom_minimum_size = Vector2(150.0, 44.0)
		btn_craft.disabled = not can_make
		btn_craft.pressed.connect(_on_craft_pressed.bind(recipe_id))
		row.add_child(btn_craft)

func _on_craft_pressed(recipe_id: String) -> void:
	var recipe_db: RecipeDB = RecipeDB.get_instance()
	if recipe_db == null or _player == null:
		return
	var crafted: ItemData = recipe_db.craft_recipe(recipe_id, _player)
	if crafted != null:
		_set_status("Скрафчено: %s x%d!" % [crafted.name, crafted.quantity], Color(0.50, 1.0, 0.58))
		refresh_all_tabs()
	else:
		_set_status("Недостатньо ресурсів або золота для крафту.", Color(1.0, 0.45, 0.45))

# ==============================================================================
# ВКЛАДКА 2: УТИЛІЗАЦІЯ (РОЗБИРАННЯ РЕЧЕЙ НА РЕСУРСИ)
# ==============================================================================
func _populate_salvage_tab() -> void:
	_clear_children(_salvage_list)
	var item_db: Node = get_node_or_null("/root/ItemDB")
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

		var icon: TextureRect = TextureRect.new()
		icon.texture = eq.icon
		icon.custom_minimum_size = Vector2(46.0, 46.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)

		var info_box: VBoxContainer = VBoxContainer.new()
		info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
		yield_lbl.text = "Отримаєш: " + ", ".join(yield_texts)
		yield_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		yield_lbl.add_theme_font_size_override("font_size", 13)
		yield_lbl.add_theme_color_override("font_color", Color(0.65, 0.92, 0.72))
		info_box.add_child(yield_lbl)

		var btn_salvage: Button = Button.new()
		btn_salvage.text = "Розібрати"
		btn_salvage.custom_minimum_size = Vector2(150.0, 44.0)
		btn_salvage.pressed.connect(_on_salvage_pressed.bind(i))
		row.add_child(btn_salvage)

	if not found_any:
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "У сумці немає зайвого спорядження для утилізації (одягнені речі спершу зніми)."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_color_override("font_color", Color(0.68, 0.68, 0.72))
		_salvage_list.add_child(empty_lbl)

func _calculate_salvage_yield(eq: EquipmentData) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var rarity_bonus: int = int(eq.rarity)
	var ench_bonus: int = maxi(0, eq.enchant_level)

	if eq.slot_type == EquipmentData.EquipmentSlot.WEAPON or eq.slot_type == EquipmentData.EquipmentSlot.OFFHAND:
		results.append({"id": "res_0004", "qty": 2 + rarity_bonus}) # Залізна Руда
		results.append({"id": "res_0003", "qty": 1 + mini(2, rarity_bonus)}) # Деревина
	else:
		results.append({"id": "res_0001", "qty": 2 + rarity_bonus}) # Вовча Шкура
		results.append({"id": "res_0004", "qty": 1 + mini(2, rarity_bonus)})

	# Рідкісні або заточені речі дають Магічні Кристали для майбутніх сувоїв заточки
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
	var eq_name: String = eq.get_display_name()
	var yields: Array[Dictionary] = _calculate_salvage_yield(eq)

	_player.inventory.remove_at(slot_index)

	var item_db: Node = get_node_or_null("/root/ItemDB")
	var received_parts: Array[String] = []
	if item_db != null and item_db.has_method("create_item"):
		for y: Dictionary in yields:
			var y_id: String = str(y["id"])
			var y_qty: int = int(y["qty"])
			var created: Variant = item_db.call("create_item", y_id, y_qty)
			if created is ItemData:
				var res_obj: ItemData = created as ItemData
				_player.add_item(res_obj)
				received_parts.append("%s x%d" % [res_obj.name, y_qty])

	_player.inventory_updated.emit()
	_set_status("Утилізовано %s → %s" % [eq_name, ", ".join(received_parts)], Color(1.0, 0.88, 0.42))
	refresh_all_tabs()

# ==============================================================================
# ВКЛАДКА 3: ЗАТОЧКА (ЕНЧАНТУВАННЯ +1..+15 У СТИЛІ LINEAGE 2)
# ==============================================================================
func _populate_enchant_tab() -> void:
	_clear_children(_enchant_list)
	var item_db: Node = get_node_or_null("/root/ItemDB")

	var scroll_wpn_qty: int = _player.count_item_by_id("con_0002")
	var scroll_arm_qty: int = _player.count_item_by_id("con_0003")

	var summary_lbl: Label = Label.new()
	summary_lbl.text = "Твої сувої:  Сувій Заточки Зброї: %d шт.   |   Сувій Заточки Броні: %d шт.   (до +%d безпечно 100%%!)" % [
		scroll_wpn_qty, scroll_arm_qty, EquipmentData.SAFE_ENCHANT_LEVEL
	]
	summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_lbl.add_theme_font_size_override("font_size", 14)
	summary_lbl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.48))
	_enchant_list.add_child(summary_lbl)

	var found_any: bool = false

	# 1. Спочатку показуємо одягнені речі гравця (найзручніше точити прямо на собі!)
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
		empty_lbl.text = "У тебе немає зброї, броні чи біжутерії для заточки."
		empty_lbl.add_theme_color_override("font_color", Color(0.68, 0.68, 0.72))
		_enchant_list.add_child(empty_lbl)

func _add_enchant_row(item_db: Node, eq: EquipmentData, is_equipped: bool, ref_index: int) -> void:
	var row_panel: PanelContainer = _create_row_panel()
	_enchant_list.add_child(row_panel)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row_panel.add_child(row)

	var icon: TextureRect = TextureRect.new()
	icon.texture = eq.icon
	icon.custom_minimum_size = Vector2(46.0, 46.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)

	var info_box: VBoxContainer = VBoxContainer.new()
	info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info_box)

	var tag: String = "[На тобі] " if is_equipped else "[У сумці] "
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
		details_lbl.text = "Досягнуто максимальний рівень заточки (+%d)!" % EquipmentData.MAX_ENCHANT_LEVEL
		details_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.25))
	else:
		var risk_note: String = "Безпечно" if chance_pct >= 100 else "Ризик кристалізації!"
		var stat_preview: String = _get_enchant_stat_preview(eq)
		details_lbl.text = "%s • Шанс: %d%% (%s) • %s + %d зол." % [stat_preview, chance_pct, risk_note, scroll_name, gold_cost]
		details_lbl.add_theme_color_override("font_color", Color(0.62, 0.96, 0.68) if chance_pct >= 100 else Color(1.0, 0.76, 0.45))
	details_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details_lbl.add_theme_font_size_override("font_size", 13)
	info_box.add_child(details_lbl)

	var has_scroll: bool = _player.count_item_by_id(scroll_id) >= 1
	var has_gold: bool = _player.gold >= gold_cost

	var btn_ench: Button = Button.new()
	btn_ench.text = "МАКС" if is_max else ("Заточити → +%d" % (eq.enchant_level + 1))
	btn_ench.custom_minimum_size = Vector2(170.0, 44.0)
	btn_ench.disabled = is_max or not has_scroll or not has_gold
	btn_ench.pressed.connect(_on_enchant_pressed.bind(is_equipped, ref_index))
	row.add_child(btn_ench)

func _get_enchant_stat_preview(eq: EquipmentData) -> String:
	var next_lvl: int = eq.enchant_level + 1
	if eq.damage > 0.0:
		var cur_d: int = int(roundf(eq.get_effective_damage()))
		var next_d: int = int(roundf(eq.damage + float(next_lvl) * (eq.damage * 0.12 + 2.0)))
		return "Шкода: %d → %d" % [cur_d, next_d]
	if eq.defense > 0.0:
		var cur_a: int = int(roundf(eq.get_effective_defense()))
		var next_a: int = int(roundf(eq.defense + float(next_lvl) * (eq.defense * 0.12 + 1.5)))
		return "Броня: %d → %d" % [cur_a, next_a]
	return "Бонуси атрибутів зростуть (+8%)"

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
		_set_status("Недостатньо сувоїв заточки або золота!", Color(1.0, 0.45, 0.45))
		return

	var chance: float = eq.get_next_enchant_chance()
	_player.remove_item_by_id(scroll_id, 1)
	_player.spend_gold(gold_cost)

	var settings: GameSettings = GameSettings.get_instance()
	var save_mgr: SaveManager = SaveManager.get_instance()

	if randf() <= chance:
		# УСПІШНА ЗАТОЧКА!
		eq.enchant_level += 1
		if is_equipped:
			_player.equip_item(eq)
		else:
			_player.inventory_updated.emit()

		if settings != null:
			settings.rumble_gamepad(0.45, 0.35, 0.16)
		if save_mgr != null:
			save_mgr.request_autosave(true)

		_set_status("УСПІХ! Предмет загартовано до %s!" % eq.get_display_name(), Color(0.45, 1.0, 0.55))
	else:
		# КЛАСИЧНА КРИСТАЛІЗАЦІЯ LINEAGE 2 ПРИ НЕВДАЧІ ВИЩЕ +3
		var broken_name: String = eq.get_display_name()
		var crystals_qty: int = maxi(1, eq.enchant_level)

		if is_equipped:
			_player.unequip_slot(ref_index)
		else:
			_player.inventory.remove_at(ref_index)
			_player.inventory_updated.emit()

		var item_db: Node = get_node_or_null("/root/ItemDB")
		if item_db != null and item_db.has_method("create_item"):
			var crystal_var: Variant = item_db.call("create_item", "res_0006", crystals_qty)
			if crystal_var is ItemData:
				_player.add_item(crystal_var as ItemData)

		if settings != null:
			settings.rumble_gamepad(0.70, 0.80, 0.25)
		if save_mgr != null:
			save_mgr.request_autosave(true)

		_set_status("ЗЛАМ! %s не витримав заточки й розсипався на Магічний Кристал x%d." % [broken_name, crystals_qty], Color(1.0, 0.40, 0.40))

	refresh_all_tabs()

# ==============================================================================
# ДОПОМІЖНІ ФУНКЦІЇ UI
# ==============================================================================
func _create_row_panel() -> PanelContainer:
	var row_panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.13, 0.16, 0.92)
	style.border_color = Color(0.36, 0.30, 0.24, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	row_panel.add_theme_stylebox_override("panel", style)
	return row_panel

func _get_item_name(item_db: Node, item_id: String) -> String:
	if item_db != null and item_db.has_method("get_item_info"):
		var info: Dictionary = item_db.call("get_item_info", item_id) as Dictionary
		if info.has("name"):
			return str(info["name"])
	return item_id

func _set_status(msg: String, color: Color) -> void:
	if _status_label != null:
		_status_label.text = msg
		_status_label.add_theme_color_override("font_color", color)

func _clear_children(container: Node) -> void:
	for child: Node in container.get_children():
		child.queue_free()
