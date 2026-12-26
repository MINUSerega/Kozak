extends PanelContainer
class_name CharacterWindow

## Сигнал вибору слота спорядження для перегляду картки одягненого предмета
signal equip_slot_selected(slot_type: int)
## Сигнал зняття предмета зі слота екіпірування назад в інвентар
signal unequip_requested(slot_type: int)
## Сигнал одягання предмета перетягуванням з інвентарю на слот або панель гравця
signal equip_drop_requested(inventory_index: int, target_slot: int)
## Сигнал вкладання 1 вільного очка в обраний первинний атрибут
signal allocate_stat_requested(stat_name: String)
## Сигнал повернення 1 вкладеного очка з обраного первинного атрибуту
signal deallocate_stat_requested(stat_name: String)

const SCENE_PATH: String = "res://ui/character_window.tscn"
const ICON_BONUS_PATH: String = "res://ui/sprites/icons/icon_bonus.svg"
const TEX_EQUIP_ORNAMENT: String = "res://ui/sprites/equip_ornament_ring.png"
const EQUIP_ORNAMENT_ALPHA: float = 0.14
const TEX_SUBPANEL: String = "res://ui/sprites/subpanel_ink.png"

# 6 базових атрибутів у сітці 3×2 (Ряд 1: Фізичні СИЛ/СПР/ВИТ, Ряд 2: Магічні ІНТ/МУД/ДУХ)
const PRIMARY_ATTRIBUTES: Array[Dictionary] = [
	{"key": "strength",     "short_key": "ATTR_STR_SHORT", "full_key": "ATTR_STR_FULL", "tip_key": "ATTR_STR_TIP"},
	{"key": "dexterity",    "short_key": "ATTR_DEX_SHORT", "full_key": "ATTR_DEX_FULL", "tip_key": "ATTR_DEX_TIP"},
	{"key": "constitution", "short_key": "ATTR_CON_SHORT", "full_key": "ATTR_CON_FULL", "tip_key": "ATTR_CON_TIP"},
	{"key": "intelligence", "short_key": "ATTR_INT_SHORT", "full_key": "ATTR_INT_FULL", "tip_key": "ATTR_INT_TIP"},
	{"key": "wit",          "short_key": "ATTR_WIT_SHORT", "full_key": "ATTR_WIT_FULL", "tip_key": "ATTR_WIT_TIP"},
	{"key": "mentality",    "short_key": "ATTR_MEN_SHORT", "full_key": "ATTR_MEN_FULL", "tip_key": "ATTR_MEN_TIP"}
]

# Парна 2-колонкова таблиця PvE-характеристик (групи розділяються тонкою лінією)
const STAT_GROUPS: Array[Array] = [
	[
		{"key": "physical_damage",    "label_key": "STAT_PHYS_ATK"},
		{"key": "magic_damage",       "label_key": "STAT_MAG_ATK"},
		{"key": "armor",              "label_key": "STAT_ARMOR"},
		{"key": "magic_resistance",   "label_key": "STAT_MAG_DEF"},
		{"key": "attack_speed",       "label_key": "STAT_ATK_SPD"},
		{"key": "cooldown_reduction", "label_key": "STAT_CDR"}
	],
	[
		{"key": "health",              "label_key": "STAT_HEALTH"},
		{"key": "mana",                "label_key": "STAT_MANA"},
		{"key": "critical_chance",     "label_key": "STAT_CRIT_CHANCE"},
		{"key": "critical_multiplier", "label_key": "STAT_CRIT_MULT"},
		{"key": "evasion",             "label_key": "STAT_EVASION"},
		{"key": "movement_speed",      "label_key": "STAT_MOVE_SPD"},
		{"key": "life_steal",          "label_key": "STAT_LIFESTEAL"},
		{"key": "health_regeneration", "label_key": "STAT_HP_REGEN"}
	]
]

# Двокільцева схема екіпірування по центру (8 зовнішніх + 5 внутрішніх біжутерії; усі слоти 50x50)
const DOUBLE_RING_SLOTS: Array[Dictionary] = [
	{"slot": EquipmentData.EquipmentSlot.HEAD,      "label_key": "SLOT_HEAD",      "icon": "res://ui/sprites/slots/slot_head.png",      "pos": Vector2(135.0, 3.0)},
	{"slot": EquipmentData.EquipmentSlot.CHEST,     "label_key": "SLOT_CHEST",     "icon": "res://ui/sprites/slots/slot_chest.png",     "pos": Vector2(223.0, 39.0)},
	{"slot": EquipmentData.EquipmentSlot.OFFHAND,   "label_key": "SLOT_OFFHAND",   "icon": "res://ui/sprites/slots/slot_offhand.png",   "pos": Vector2(259.0, 127.0)},
	{"slot": EquipmentData.EquipmentSlot.BELT,      "label_key": "SLOT_BELT",      "icon": "res://ui/sprites/slots/slot_belt.png",      "pos": Vector2(223.0, 215.0)},
	{"slot": EquipmentData.EquipmentSlot.FEET,      "label_key": "SLOT_FEET",      "icon": "res://ui/sprites/slots/slot_feet.png",      "pos": Vector2(135.0, 251.0)},
	{"slot": EquipmentData.EquipmentSlot.LEGS,      "label_key": "SLOT_LEGS",      "icon": "res://ui/sprites/slots/slot_legs.png",      "pos": Vector2(47.0, 215.0)},
	{"slot": EquipmentData.EquipmentSlot.WEAPON,    "label_key": "SLOT_WEAPON",    "icon": "res://ui/sprites/slots/slot_weapon.png",    "pos": Vector2(11.0, 127.0)},
	{"slot": EquipmentData.EquipmentSlot.OUTERWEAR, "label_key": "SLOT_OUTERWEAR", "icon": "res://ui/sprites/slots/slot_outerwear.png", "pos": Vector2(47.0, 39.0)},
	{"slot": EquipmentData.EquipmentSlot.AMULET,    "label_key": "SLOT_AMULET",    "icon": "res://ui/sprites/slots/slot_amulet.png",    "pos": Vector2(135.0, 65.0)},
	{"slot": EquipmentData.EquipmentSlot.EARRING_1, "label_key": "SLOT_EARRING_1", "icon": "res://ui/sprites/slots/slot_earring.png",   "pos": Vector2(76.0, 108.0)},
	{"slot": EquipmentData.EquipmentSlot.EARRING_2, "label_key": "SLOT_EARRING_2", "icon": "res://ui/sprites/slots/slot_earring.png",   "pos": Vector2(194.0, 108.0)},
	{"slot": EquipmentData.EquipmentSlot.ACCESSORY, "label_key": "SLOT_RING_1",    "icon": "res://ui/sprites/slots/slot_ring.png",      "pos": Vector2(99.0, 177.0)},
	{"slot": EquipmentData.EquipmentSlot.RING_2,    "label_key": "SLOT_RING_2",    "icon": "res://ui/sprites/slots/slot_ring.png",      "pos": Vector2(171.0, 177.0)}
]

# Горизонтальний ряд із 4 слотів Рун під кільцем спорядження
const RUNE_SLOTS: Array[Dictionary] = [
	{"slot": EquipmentData.EquipmentSlot.RUNE_1, "label_key": "SLOT_RUNE"},
	{"slot": EquipmentData.EquipmentSlot.RUNE_2, "label_key": "SLOT_RUNE"},
	{"slot": EquipmentData.EquipmentSlot.RUNE_3, "label_key": "SLOT_RUNE"},
	{"slot": EquipmentData.EquipmentSlot.RUNE_4, "label_key": "SLOT_RUNE"}
]

var _header_label: Label = null
var _stats_title_label: Label = null
var _bonus_header_label: Label = null
var _attr_title_label: Label = null
var _free_points_text_label: Label = null
var _free_points_value_label: Label = null
var _bonuses_vbox: VBoxContainer = null
var _bonus_icon_tex: Texture2D = null
var _last_player_ref: Player = null
var _selected_equip_slot: int = -1

# Кеш квадратних слотів екіпірування: { EquipmentSlot (int): EquipmentSlotUI }
var _equip_slots: Dictionary = {}
# Кеш плиток первинних атрибутів: { stat_key (String): { "tile", "name", "value", "btn_minus", "btn_plus" } }
var _attr_rows: Dictionary = {}
# Кеш значень і назв бойових характеристик
var _combat_name_labels: Dictionary = {}
var _combat_value_labels: Dictionary = {}

## Створює екземпляр вікна зі сцени .tscn (із резервом на програмне створення)
static func instantiate_scene() -> CharacterWindow:
	if ResourceLoader.exists(SCENE_PATH):
		var packed: PackedScene = load(SCENE_PATH) as PackedScene
		if packed != null:
			return packed.instantiate() as CharacterWindow
	return CharacterWindow.new()

func _ready() -> void:
	name = "CharacterWindow"
	mouse_filter = Control.MOUSE_FILTER_STOP
	if ResourceLoader.exists(ICON_BONUS_PATH):
		_bonus_icon_tex = load(ICON_BONUS_PATH) as Texture2D
	if not _bind_scene_nodes():
		_build_layout()
	apply_localization()
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)

func _bind_scene_nodes() -> bool:
	_header_label = get_node_or_null("%HeaderLabel") as Label
	_stats_title_label = get_node_or_null("%StatsTitleLabel") as Label
	_bonus_header_label = get_node_or_null("%BonusHeaderLabel") as Label
	_attr_title_label = get_node_or_null("%AttrTitleLabel") as Label
	_free_points_text_label = get_node_or_null("%FreePointsTextLabel") as Label
	_free_points_value_label = get_node_or_null("%FreePointsValueLabel") as Label
	_bonuses_vbox = get_node_or_null("%BonusesVBox") as VBoxContainer
	var ring_canvas: Control = get_node_or_null("%RingCanvas") as Control
	var runes_row: Control = get_node_or_null("%RunesRow") as Control
	if _header_label == null or ring_canvas == null or runes_row == null or _bonuses_vbox == null:
		return false

	_equip_slots.clear()
	for holder: Control in [ring_canvas, runes_row]:
		for child: Node in holder.get_children():
			if child is EquipmentSlotUI:
				var slot_ui: EquipmentSlotUI = child as EquipmentSlotUI
				if not slot_ui.equip_drop_requested.is_connected(_on_equip_slot_drop):
					slot_ui.equip_drop_requested.connect(_on_equip_slot_drop)
				if not slot_ui.equip_slot_selected.is_connected(_on_equip_slot_selected):
					slot_ui.equip_slot_selected.connect(_on_equip_slot_selected)
				if not slot_ui.unequip_requested.is_connected(_on_equip_slot_unequip):
					slot_ui.unequip_requested.connect(_on_equip_slot_unequip)
				_equip_slots[slot_ui.slot_type] = slot_ui

	_combat_name_labels.clear()
	_combat_value_labels.clear()
	for group_arr: Array in STAT_GROUPS:
		for stat_var: Variant in group_arr:
			var stat_def: Dictionary = stat_var as Dictionary
			var s_key: String = str(stat_def["key"])
			var l_name: Label = get_node_or_null("%Name_" + s_key) as Label
			var l_val: Label = get_node_or_null("%Val_" + s_key) as Label
			if l_name != null:
				_combat_name_labels[s_key] = l_name
			if l_val != null:
				_combat_value_labels[s_key] = l_val

	_attr_rows.clear()
	for attr_def: Dictionary in PRIMARY_ATTRIBUTES:
		var stat_key: String = str(attr_def["key"])
		var tile: PanelContainer = get_node_or_null("%Tile_" + stat_key) as PanelContainer
		if tile == null:
			continue
		var name_lbl: Label = tile.get_node_or_null("VBox/Name") as Label
		var minus_btn: Button = tile.get_node_or_null("VBox/CtrlRow/BtnMinus") as Button
		var val_lbl: Label = tile.get_node_or_null("VBox/CtrlRow/Value") as Label
		var plus_btn: Button = tile.get_node_or_null("VBox/CtrlRow/BtnPlus") as Button
		if minus_btn != null:
			minus_btn.pressed.connect(func() -> void: deallocate_stat_requested.emit(stat_key))
		if plus_btn != null:
			plus_btn.pressed.connect(func() -> void: allocate_stat_requested.emit(stat_key))
		_attr_rows[stat_key] = {
			"tile": tile,
			"name": name_lbl,
			"value": val_lbl,
			"btn_minus": minus_btn,
			"btn_plus": plus_btn
		}
	return true

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _on_language_changed(_locale: String) -> void:
	apply_localization()
	if _last_player_ref != null and is_instance_valid(_last_player_ref):
		refresh_from_player(_last_player_ref, _selected_equip_slot)

func apply_localization() -> void:
	if _header_label != null:
		_header_label.text = LocalizationManager.t("CHAR_TITLE")
	if _stats_title_label != null:
		_stats_title_label.text = LocalizationManager.t("CHAR_STATS_TITLE")
	if _bonus_header_label != null:
		_bonus_header_label.text = LocalizationManager.t("CHAR_BONUSES_TITLE")
	if _attr_title_label != null:
		_attr_title_label.text = LocalizationManager.t("CHAR_ATTR_TITLE")
	if _free_points_text_label != null:
		_free_points_text_label.text = LocalizationManager.t("CHAR_FREE_POINTS_LABEL")

	for def: Dictionary in DOUBLE_RING_SLOTS:
		var slot_id: int = int(def["slot"])
		var slot_ui: EquipmentSlotUI = _equip_slots.get(slot_id) as EquipmentSlotUI
		if slot_ui != null:
			slot_ui.slot_caption = LocalizationManager.t(str(def["label_key"]))
	for r_def: Dictionary in RUNE_SLOTS:
		var r_slot_id: int = int(r_def["slot"])
		var r_slot_ui: EquipmentSlotUI = _equip_slots.get(r_slot_id) as EquipmentSlotUI
		if r_slot_ui != null:
			r_slot_ui.slot_caption = LocalizationManager.t(str(r_def["label_key"]))

	for group_arr: Array in STAT_GROUPS:
		for stat_var: Variant in group_arr:
			var stat_def: Dictionary = stat_var as Dictionary
			var s_key: String = str(stat_def["key"])
			var l_name: Label = _combat_name_labels.get(s_key) as Label
			if l_name != null:
				l_name.text = LocalizationManager.t(str(stat_def["label_key"]))

	for attr_def: Dictionary in PRIMARY_ATTRIBUTES:
		var stat_key: String = str(attr_def["key"])
		var row_data: Dictionary = _attr_rows.get(stat_key, {}) as Dictionary
		var short_txt: String = LocalizationManager.t(str(attr_def["short_key"]))
		var full_txt: String = LocalizationManager.t(str(attr_def["full_key"]))
		var bonus_tip: String = LocalizationManager.t(str(attr_def["tip_key"]))
		var tile: PanelContainer = row_data.get("tile") as PanelContainer
		var name_lbl: Label = row_data.get("name") as Label
		var minus_btn: Button = row_data.get("btn_minus") as Button
		var plus_btn: Button = row_data.get("btn_plus") as Button
		if tile != null:
			tile.tooltip_text = "%s\n%s" % [full_txt, bonus_tip]
		if name_lbl != null:
			name_lbl.text = short_txt
		if minus_btn != null:
			minus_btn.tooltip_text = "%s\n%s" % [LocalizationManager.tf("CHAR_DEALLOC_TIP", [full_txt]), bonus_tip]
		if plus_btn != null:
			plus_btn.tooltip_text = "%s\n%s" % [LocalizationManager.tf("CHAR_ALLOC_TIP", [full_txt]), bonus_tip]

func _build_layout() -> void:
	# Ширина під двокільцеве екіпірування та комфортні шрифти, стикується впритул до Інвентарю
	custom_minimum_size = Vector2(486.0, 0.0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	if String(ProjectSettings.get_setting("gui/theme/custom", "")).is_empty():
		var panel_style: StyleBoxFlat = StyleBoxFlat.new()
		panel_style.bg_color = Color(0.10, 0.105, 0.12, 0.96)
		panel_style.border_color = Color(0.824, 0.714, 0.506, 0.85)
		panel_style.set_border_width_all(2)
		panel_style.set_content_margin_all(18)
		add_theme_stylebox_override("panel", panel_style)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 6)
	add_child(root_vbox)

	# 1. Заголовок (просто "ГРАВЕЦЬ" — у єдиному стилі всіх заголовків вікон)
	var header_row: HBoxContainer = HBoxContainer.new()
	root_vbox.add_child(header_row)

	_header_label = Label.new()
	_header_label.text = "ГРАВЕЦЬ"
	_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIPalette.style_window_title(_header_label)
	header_row.add_child(_header_label)

	# 2. Двокільцева схема спорядження рівно по центру з ледве помітним вишиваним орнаментом позаду
	var ring_center: CenterContainer = CenterContainer.new()
	ring_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(ring_center)

	var ring_canvas: Control = Control.new()
	ring_canvas.custom_minimum_size = Vector2(320.0, 304.0)
	ring_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring_center.add_child(ring_canvas)

	if ResourceLoader.exists(TEX_EQUIP_ORNAMENT):
		var ornament_rect: TextureRect = TextureRect.new()
		ornament_rect.texture = load(TEX_EQUIP_ORNAMENT) as Texture2D
		ornament_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ornament_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ornament_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ornament_rect.position = Vector2(18.0, 10.0)
		ornament_rect.size = Vector2(284.0, 284.0)
		ornament_rect.custom_minimum_size = Vector2(284.0, 284.0)
		ornament_rect.modulate = Color(1.0, 1.0, 1.0, EQUIP_ORNAMENT_ALPHA)
		ring_canvas.add_child(ornament_rect)

	for def: Dictionary in DOUBLE_RING_SLOTS:
		var slot_id: int = int(def["slot"])
		var caption: String = LocalizationManager.t(str(def["label_key"]))
		var icon_p: String = str(def.get("icon", ""))
		var pos: Vector2 = def["pos"] as Vector2
		var slot_ui: EquipmentSlotUI = _create_equip_slot(slot_id, caption, icon_p)
		slot_ui.position = pos
		ring_canvas.add_child(slot_ui)

	# 2Б. Горизонтальний ряд із 4 слотів Рун по центру під кільцем спорядження (без зайвого заголовка)
	var runes_row: HBoxContainer = HBoxContainer.new()
	runes_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	runes_row.alignment = BoxContainer.ALIGNMENT_CENTER
	runes_row.add_theme_constant_override("separation", 12)
	root_vbox.add_child(runes_row)

	for r_def: Dictionary in RUNE_SLOTS:
		var r_slot_id: int = int(r_def["slot"])
		var r_caption: String = LocalizationManager.t(str(r_def["label_key"]))
		var r_slot_ui: EquipmentSlotUI = _create_equip_slot(r_slot_id, r_caption, "")
		runes_row.add_child(r_slot_ui)

	root_vbox.add_child(HSeparator.new())

	# 3. Прокручувана область: 2-колонкові PvE характеристики + Бонуси Персонажа + Плитки атрибутів
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(scroll)

	var stats_margin: MarginContainer = MarginContainer.new()
	stats_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_margin.add_theme_constant_override("margin_right", 6)
	scroll.add_child(stats_margin)

	var stats_vbox: VBoxContainer = VBoxContainer.new()
	stats_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_vbox.add_theme_constant_override("separation", 6)
	stats_margin.add_child(stats_vbox)

	_stats_title_label = Label.new()
	_stats_title_label.text = LocalizationManager.t("CHAR_STATS_TITLE")
	_stats_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIPalette.style_section_title(_stats_title_label)
	stats_vbox.add_child(_stats_title_label)

	# 2-колонкові групи характеристик
	for g_idx: int in range(STAT_GROUPS.size()):
		if g_idx > 0:
			stats_vbox.add_child(HSeparator.new())
		var grid: GridContainer = GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 18)
		grid.add_theme_constant_override("v_separation", 3)
		stats_vbox.add_child(grid)

		var group_arr: Array = STAT_GROUPS[g_idx]
		for stat_var: Variant in group_arr:
			var stat_def: Dictionary = stat_var as Dictionary
			var s_key: String = str(stat_def["key"])
			var s_lbl: String = LocalizationManager.t(str(stat_def["label_key"]))

			var s_row: HBoxContainer = HBoxContainer.new()
			s_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(s_row)

			var l_name: Label = Label.new()
			l_name.text = s_lbl
			l_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l_name.add_theme_font_size_override("font_size", 15)
			l_name.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
			s_row.add_child(l_name)
			_combat_name_labels[s_key] = l_name

			var l_val: Label = Label.new()
			l_val.text = "0"
			l_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			l_val.add_theme_font_size_override("font_size", 15)
			l_val.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
			s_row.add_child(l_val)
			_combat_value_labels[s_key] = l_val

	stats_vbox.add_child(HSeparator.new())

	# 4. Блок «Бонуси Персонажа» (заголовок по центру + м'яка рвана підкладка)
	_bonus_header_label = Label.new()
	_bonus_header_label.text = LocalizationManager.t("CHAR_BONUSES_TITLE")
	_bonus_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIPalette.style_section_title(_bonus_header_label)
	stats_vbox.add_child(_bonus_header_label)

	var bonus_box: PanelContainer = PanelContainer.new()
	var bonus_style: StyleBoxTexture = _make_ink_tex_style(TEX_SUBPANEL, 16.0, 12.0, 12.0, 8.0)
	bonus_box.add_theme_stylebox_override("panel", bonus_style)
	stats_vbox.add_child(bonus_box)

	_bonuses_vbox = VBoxContainer.new()
	_bonuses_vbox.add_theme_constant_override("separation", 4)
	bonus_box.add_child(_bonuses_vbox)

	stats_vbox.add_child(HSeparator.new())

	# 5. Заголовок «АТРИБУТИ», компактний рядок «Вільних очок: N» і 5 плиток (СИЛ / СПР / ІНТ / ВИТ / УДЧ)
	var attr_header_vbox: VBoxContainer = VBoxContainer.new()
	attr_header_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	attr_header_vbox.add_theme_constant_override("separation", 2)
	stats_vbox.add_child(attr_header_vbox)

	_attr_title_label = Label.new()
	_attr_title_label.text = LocalizationManager.t("CHAR_ATTR_TITLE")
	_attr_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIPalette.style_section_title(_attr_title_label)
	attr_header_vbox.add_child(_attr_title_label)

	var free_pts_row: HBoxContainer = HBoxContainer.new()
	free_pts_row.alignment = BoxContainer.ALIGNMENT_CENTER
	free_pts_row.add_theme_constant_override("separation", 6)
	attr_header_vbox.add_child(free_pts_row)

	var bold_font: Font = UIPalette.get_bold_font()

	_free_points_text_label = Label.new()
	_free_points_text_label.text = LocalizationManager.t("CHAR_FREE_POINTS_LABEL")
	_free_points_text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_free_points_text_label.add_theme_font_size_override("font_size", 14)
	_free_points_text_label.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	free_pts_row.add_child(_free_points_text_label)

	_free_points_value_label = Label.new()
	_free_points_value_label.text = "0"
	_free_points_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if bold_font != null:
		_free_points_value_label.add_theme_font_override("font", bold_font)
	_free_points_value_label.add_theme_font_size_override("font_size", 18)
	_free_points_value_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	free_pts_row.add_child(_free_points_value_label)

	var attr_bar: GridContainer = GridContainer.new()
	attr_bar.columns = 3
	attr_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	attr_bar.add_theme_constant_override("h_separation", 6)
	attr_bar.add_theme_constant_override("v_separation", 6)
	stats_vbox.add_child(attr_bar)

	var tile_style: StyleBoxTexture = _make_ink_tex_style(TEX_SUBPANEL, 12.0, 10.0, 4.0, 7.0)

	for attr_def: Dictionary in PRIMARY_ATTRIBUTES:
		var stat_key: String = str(attr_def["key"])
		var short_lbl: String = LocalizationManager.t(str(attr_def["short_key"]))
		var full_tip: String = LocalizationManager.t(str(attr_def["full_key"]))

		var tile: PanelContainer = PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.tooltip_text = full_tip
		tile.add_theme_stylebox_override("panel", tile_style)
		attr_bar.add_child(tile)

		var tile_vbox: VBoxContainer = VBoxContainer.new()
		tile_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		tile_vbox.add_theme_constant_override("separation", 4)
		tile.add_child(tile_vbox)

		var name_lbl: Label = Label.new()
		name_lbl.text = short_lbl
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 14)
		name_lbl.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
		tile_vbox.add_child(name_lbl)

		var ctrl_row: HBoxContainer = HBoxContainer.new()
		ctrl_row.alignment = BoxContainer.ALIGNMENT_CENTER
		ctrl_row.add_theme_constant_override("separation", 2)
		tile_vbox.add_child(ctrl_row)

		var minus_btn: Button = UIPalette.create_forged_icon_button(
			UIPalette.ICON_MINUS_PATH,
			"−",
			18.0,
			LocalizationManager.tf("CHAR_DEALLOC_TIP", [full_tip])
		)
		minus_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		minus_btn.disabled = true
		minus_btn.pressed.connect(func() -> void: deallocate_stat_requested.emit(stat_key))
		ctrl_row.add_child(minus_btn)

		var val_lbl: Label = Label.new()
		val_lbl.text = "0"
		val_lbl.custom_minimum_size = Vector2(24.0, 0.0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if bold_font != null:
			val_lbl.add_theme_font_override("font", bold_font)
		val_lbl.add_theme_font_size_override("font_size", 16)
		val_lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
		ctrl_row.add_child(val_lbl)

		var plus_btn: Button = UIPalette.create_forged_icon_button(
			UIPalette.ICON_PLUS_PATH,
			"+",
			18.0,
			LocalizationManager.tf("CHAR_ALLOC_TIP", [full_tip])
		)
		plus_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		plus_btn.disabled = true
		plus_btn.pressed.connect(func() -> void: allocate_stat_requested.emit(stat_key))
		ctrl_row.add_child(plus_btn)

		_attr_rows[stat_key] = {
			"tile": tile,
			"name": name_lbl,
			"value": val_lbl,
			"btn_minus": minus_btn,
			"btn_plus": plus_btn
		}

func _make_ink_tex_style(
	tex_path: String,
	margin_h: float,
	margin_v: float,
	pad_h: float,
	pad_v: float,
	tint: Color = Color.WHITE
) -> StyleBoxTexture:
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(tex_path):
		st.texture = load(tex_path) as Texture2D
	st.texture_margin_left = margin_h
	st.texture_margin_right = margin_h
	st.texture_margin_top = margin_v
	st.texture_margin_bottom = margin_v
	st.content_margin_left = pad_h
	st.content_margin_right = pad_h
	st.content_margin_top = pad_v
	st.content_margin_bottom = pad_v
	st.modulate_color = tint
	return st

func _create_equip_slot(slot_id: int, caption: String, icon_path: String = "") -> EquipmentSlotUI:
	var slot_ui: EquipmentSlotUI = EquipmentSlotUI.new()
	slot_ui.slot_type = slot_id
	slot_ui.slot_caption = caption
	slot_ui.empty_icon_path = icon_path
	slot_ui.equip_drop_requested.connect(_on_equip_slot_drop)
	slot_ui.equip_slot_selected.connect(_on_equip_slot_selected)
	slot_ui.unequip_requested.connect(_on_equip_slot_unequip)
	_equip_slots[slot_id] = slot_ui
	return slot_ui

func _on_equip_slot_drop(inventory_index: int, target_slot: int) -> void:
	equip_drop_requested.emit(inventory_index, target_slot)

func _on_equip_slot_selected(slot_type: int) -> void:
	equip_slot_selected.emit(slot_type)

func _on_equip_slot_unequip(slot_type: int) -> void:
	unequip_requested.emit(slot_type)

## Перетягування екіпірування на будь-яку частину вікна Персонажа автоматично одягає його у відповідний слот
func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary):
		return false
	var payload: Dictionary = data as Dictionary
	if str(payload.get("source", "")) != "inventory":
		return false
	return payload.get("item") is EquipmentData

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not (data is Dictionary):
		return
	var payload: Dictionary = data as Dictionary
	if str(payload.get("source", "")) != "inventory":
		return
	var inv_idx: int = int(payload.get("inventory_index", -1))
	if inv_idx >= 0:
		equip_drop_requested.emit(inv_idx, -1)

## Повне оновлення інтерфейсу персонажа з актуальних даних Player
func refresh_from_player(player: Player, selected_equip_slot: int = -1) -> void:
	if player == null or not is_instance_valid(player):
		return
	_last_player_ref = player
	_selected_equip_slot = selected_equip_slot

	var free_pts: int = player.experience.unspent_stat_points if player.experience != null else 0

	_header_label.text = LocalizationManager.t("CHAR_TITLE")

	# Оновлення всіх 17 слотів екіпірування (зовнішнє + внутрішнє кільця + 4 руни; підтримка 2H-зброї в обох руках)
	var two_handed_wpn: EquipmentData = player.get_two_handed_weapon()
	for slot_key: Variant in _equip_slots.keys():
		var slot_id: int = int(slot_key)
		var slot_ui: EquipmentSlotUI = _equip_slots[slot_id] as EquipmentSlotUI
		if slot_ui == null:
			continue
		if player.equipped_items.has(slot_id) and player.equipped_items[slot_id] is EquipmentData:
			var is_sel: bool = (selected_equip_slot >= 0 and slot_id == selected_equip_slot)
			slot_ui.refresh_slot(player.equipped_items[slot_id] as EquipmentData, false, is_sel)
		elif slot_id == EquipmentData.EquipmentSlot.OFFHAND and two_handed_wpn != null:
			var is_ghost_sel: bool = (selected_equip_slot == EquipmentData.EquipmentSlot.WEAPON)
			slot_ui.refresh_slot(two_handed_wpn, true, is_ghost_sel)
		else:
			slot_ui.refresh_slot(null, false, false)

	# Оновлення первинних атрибутів та лічильника вільних очок
	if _free_points_value_label != null:
		_free_points_value_label.text = str(free_pts)
		_free_points_value_label.add_theme_color_override(
			"font_color",
			UIPalette.GOLD_BRIGHT if free_pts > 0 else UIPalette.TEXT_MUTED
		)

	if player.stats != null:
		for attr_def: Dictionary in PRIMARY_ATTRIBUTES:
			var stat_key: String = str(attr_def["key"])
			var row_data: Dictionary = _attr_rows.get(stat_key, {}) as Dictionary
			var tile: PanelContainer = row_data.get("tile") as PanelContainer
			var val_lbl: Label = row_data.get("value") as Label
			var minus_btn: Button = row_data.get("btn_minus") as Button
			var plus_btn: Button = row_data.get("btn_plus") as Button
			var invested: int = player.experience.get_allocated_stat(stat_key) if player.experience != null else 0
			var total_val: int = int(roundf(player.stats.get_stat(stat_key)))
			if tile != null:
				var full_txt: String = LocalizationManager.t(str(attr_def["full_key"]))
				var bonus_tip: String = LocalizationManager.t(str(attr_def["tip_key"]))
				tile.tooltip_text = "%s (%d)\n%s" % [full_txt, total_val, bonus_tip]
			if val_lbl != null:
				val_lbl.text = str(invested)
				val_lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT if invested > 0 else UIPalette.TEXT_SECONDARY)
			if minus_btn != null:
				minus_btn.disabled = invested <= 0
				minus_btn.mouse_default_cursor_shape = Control.CURSOR_ARROW if minus_btn.disabled else Control.CURSOR_POINTING_HAND
			if plus_btn != null:
				plus_btn.disabled = free_pts <= 0
				plus_btn.mouse_default_cursor_shape = Control.CURSOR_ARROW if plus_btn.disabled else Control.CURSOR_POINTING_HAND

		# Оновлення 2-колонкової таблиці бойових PvE-характеристик
		var max_hp: int = int(roundf(player.stats.get_stat("max_health")))
		var cur_hp: int = int(roundf(player.health.current_health)) if player.health != null else max_hp
		var max_mp: int = int(roundf(player.stats.get_stat("max_mana")))
		var cur_mp: int = int(roundf(player.current_mana))
		var armor_val: float = player.stats.get_stat("armor")
		var armor_txt: String = str(int(roundf(armor_val))) if is_equal_approx(armor_val, roundf(armor_val)) else ("%.1f" % armor_val)

		_set_combat_val("health", "%d / %d" % [cur_hp, max_hp])
		_set_combat_val("mana", "%d / %d" % [cur_mp, max_mp])
		_set_combat_val("physical_damage", str(int(roundf(player.stats.get_stat("physical_damage")))))
		_set_combat_val("magic_damage", str(int(roundf(player.stats.get_stat("magic_damage")))))
		_set_combat_val("armor", armor_txt)
		_set_combat_val("magic_resistance", "%.1f%%" % (player.stats.get_stat("magic_resistance") * 100.0))
		_set_combat_val("attack_speed", "%.2f" % player.stats.get_stat("attack_speed"))
		_set_combat_val("cooldown_reduction", "%d%%" % int(roundf(player.stats.get_stat("cooldown_reduction") * 100.0)))
		_set_combat_val("critical_chance", "%.1f%%" % (player.stats.get_stat("critical_chance") * 100.0))
		_set_combat_val("critical_multiplier", "%d%%" % int(roundf(player.stats.get_stat("critical_multiplier") * 100.0)))
		_set_combat_val("evasion", "%.1f%%" % (player.stats.get_stat("evasion") * 100.0))
		_set_combat_val("movement_speed", str(int(roundf(player.stats.get_stat("movement_speed")))))
		_set_combat_val("life_steal", "%.1f%%" % (player.stats.get_stat("life_steal") * 100.0))
		_set_combat_val("health_regeneration", "%.2f" % player.stats.get_stat("health_regeneration"))

	_refresh_bonuses_block(player)

func _refresh_bonuses_block(player: Player) -> void:
	if _bonuses_vbox == null:
		return
	for child: Node in _bonuses_vbox.get_children():
		child.queue_free()

	var lines: Array[String] = []
	if player.codex != null:
		for b_lbl: String in player.codex.get_active_bonus_labels():
			if not b_lbl.is_empty():
				lines.append(LocalizationManager.tf("CHAR_BONUS_CODEX_PREFIX", [b_lbl]))

	var bag_bonus: int = player.get_bonus_inventory_slots()
	if bag_bonus > 0:
		lines.append(LocalizationManager.tf("CHAR_BONUS_SLOTS_FMT", [bag_bonus]))

	if lines.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = LocalizationManager.t("CHAR_BONUS_EMPTY")
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override("font_size", 14)
		empty_lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
		_bonuses_vbox.add_child(empty_lbl)
		UIPalette.apply_current_text_scale(_bonuses_vbox)
		return

	for text_line: String in lines:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_bonuses_vbox.add_child(row)

		if _bonus_icon_tex != null:
			var ic: TextureRect = TextureRect.new()
			ic.texture = _bonus_icon_tex
			ic.custom_minimum_size = Vector2(14.0, 14.0)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(ic)

		var lbl: Label = Label.new()
		lbl.text = text_line
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
		row.add_child(lbl)
	UIPalette.apply_current_text_scale(_bonuses_vbox)

func _set_combat_val(key: String, text_val: String) -> void:
	var lbl: Label = _combat_value_labels.get(key) as Label
	if lbl != null:
		lbl.text = text_val
