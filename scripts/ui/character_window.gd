extends PanelContainer
class_name CharacterWindow

## Сигнал зняття предмета зі слота екіпірування назад в інвентар
signal unequip_requested(slot_type: int)
## Сигнал одягання предмета перетягуванням з інвентарю на слот або панель гравця
signal equip_drop_requested(inventory_index: int, target_slot: int)
## Сигнал вкладання 1 вільного очка в обраний первинний атрибут
signal allocate_stat_requested(stat_name: String)

const ICON_BONUS_PATH: String = "res://ui/sprites/icons/icon_bonus.svg"
const TEX_EQUIP_ORNAMENT: String = "res://ui/sprites/equip_ornament_ring.png"
const EQUIP_ORNAMENT_ALPHA: float = 0.14
const TEX_SUBPANEL: String = "res://ui/sprites/subpanel_ink.png"
const TEX_BTN_SQ_NORMAL: String = "res://ui/sprites/btn_ink_sq_normal.png"
const TEX_BTN_SQ_HOVER: String = "res://ui/sprites/btn_ink_sq_hover.png"

# Первинні атрибути у компактних вертикальних плитках внизу панелі
const PRIMARY_ATTRIBUTES: Array[Dictionary] = [
	{"key": "strength",     "short_key": "ATTR_STR_SHORT", "full_key": "ATTR_STR_FULL"},
	{"key": "dexterity",    "short_key": "ATTR_DEX_SHORT", "full_key": "ATTR_DEX_FULL"},
	{"key": "intelligence", "short_key": "ATTR_INT_SHORT", "full_key": "ATTR_INT_FULL"},
	{"key": "constitution", "short_key": "ATTR_CON_SHORT", "full_key": "ATTR_CON_FULL"},
	{"key": "luck",         "short_key": "ATTR_LCK_SHORT", "full_key": "ATTR_LCK_FULL"}
]

# Парна 2-колонкова таблиця PvE-характеристик (групи розділяються тонкою лінією)
const STAT_GROUPS: Array[Array] = [
	[
		{"key": "physical_damage", "label_key": "STAT_PHYS_ATK"},
		{"key": "magic_damage",    "label_key": "STAT_MAG_ATK"},
		{"key": "armor",           "label_key": "STAT_ARMOR"},
		{"key": "attack_speed",    "label_key": "STAT_ATK_SPD"}
	],
	[
		{"key": "health",              "label_key": "STAT_HEALTH"},
		{"key": "critical_chance",     "label_key": "STAT_CRIT_CHANCE"},
		{"key": "critical_multiplier", "label_key": "STAT_CRIT_MULT"},
		{"key": "evasion",             "label_key": "STAT_EVASION"},
		{"key": "movement_speed",      "label_key": "STAT_MOVE_SPD"},
		{"key": "life_steal",          "label_key": "STAT_LIFESTEAL"}
	]
]

# Двокільцева схема екіпірування по центру (8 зовнішніх + 5 внутрішніх з іконками-силуетами; усі слоти 50x50)
const DOUBLE_RING_SLOTS: Array[Dictionary] = [
	{"slot": EquipmentData.EquipmentSlot.HEAD,      "label_key": "SLOT_HEAD",      "icon": "res://ui/sprites/slots/slot_head.svg",      "pos": Vector2(135.0, 3.0)},
	{"slot": EquipmentData.EquipmentSlot.OUTERWEAR, "label_key": "SLOT_OUTERWEAR", "icon": "res://ui/sprites/slots/slot_outerwear.svg", "pos": Vector2(223.0, 39.0)},
	{"slot": EquipmentData.EquipmentSlot.OFFHAND,   "label_key": "SLOT_OFFHAND",   "icon": "res://ui/sprites/slots/slot_offhand.svg",   "pos": Vector2(259.0, 127.0)},
	{"slot": EquipmentData.EquipmentSlot.BELT,      "label_key": "SLOT_BELT",      "icon": "res://ui/sprites/slots/slot_belt.svg",      "pos": Vector2(223.0, 215.0)},
	{"slot": EquipmentData.EquipmentSlot.FEET,      "label_key": "SLOT_FEET",      "icon": "res://ui/sprites/slots/slot_feet.svg",      "pos": Vector2(135.0, 251.0)},
	{"slot": EquipmentData.EquipmentSlot.LEGS,      "label_key": "SLOT_LEGS",      "icon": "res://ui/sprites/slots/slot_legs.svg",      "pos": Vector2(47.0, 215.0)},
	{"slot": EquipmentData.EquipmentSlot.WEAPON,    "label_key": "SLOT_WEAPON",    "icon": "res://ui/sprites/slots/slot_weapon.svg",    "pos": Vector2(11.0, 127.0)},
	{"slot": EquipmentData.EquipmentSlot.CHEST,     "label_key": "SLOT_CHEST",     "icon": "res://ui/sprites/slots/slot_chest.svg",     "pos": Vector2(47.0, 39.0)},
	{"slot": EquipmentData.EquipmentSlot.AMULET,    "label_key": "SLOT_AMULET",    "icon": "res://ui/sprites/slots/slot_amulet.svg",    "pos": Vector2(135.0, 65.0)},
	{"slot": EquipmentData.EquipmentSlot.ACCESSORY, "label_key": "SLOT_RING_1",    "icon": "res://ui/sprites/slots/slot_ring.svg",      "pos": Vector2(76.0, 108.0)},
	{"slot": EquipmentData.EquipmentSlot.RING_2,    "label_key": "SLOT_RING_2",    "icon": "res://ui/sprites/slots/slot_ring.svg",      "pos": Vector2(194.0, 108.0)},
	{"slot": EquipmentData.EquipmentSlot.KNIFE,     "label_key": "SLOT_KNIFE",     "icon": "res://ui/sprites/slots/slot_knife.svg",     "pos": Vector2(99.0, 177.0)},
	{"slot": EquipmentData.EquipmentSlot.POUCH,     "label_key": "SLOT_POUCH",     "icon": "res://ui/sprites/slots/slot_pouch.svg",     "pos": Vector2(171.0, 177.0)}
]

# Горизонтальний ряд із 4 слотів Рун під кільцем спорядження
const RUNE_SLOTS: Array[Dictionary] = [
	{"slot": EquipmentData.EquipmentSlot.RUNE_1, "label_key": "SLOT_RUNE"},
	{"slot": EquipmentData.EquipmentSlot.RUNE_2, "label_key": "SLOT_RUNE"},
	{"slot": EquipmentData.EquipmentSlot.RUNE_3, "label_key": "SLOT_RUNE"},
	{"slot": EquipmentData.EquipmentSlot.RUNE_4, "label_key": "SLOT_RUNE"}
]

var _header_label: Label = null
var _runes_header_label: Label = null
var _stats_title_label: Label = null
var _bonus_header_label: Label = null
var _points_label: Label = null
var _bonuses_vbox: VBoxContainer = null
var _bonus_icon_tex: Texture2D = null
var _last_player_ref: Player = null

# Кеш квадратних слотів екіпірування: { EquipmentSlot (int): EquipmentSlotUI }
var _equip_slots: Dictionary = {}
# Кеш плиток первинних атрибутів: { stat_key (String): { "tile", "name", "value", "btn" } }
var _attr_rows: Dictionary = {}
# Кеш значень і назв бойових характеристик
var _combat_name_labels: Dictionary = {}
var _combat_value_labels: Dictionary = {}

func _ready() -> void:
	name = "CharacterWindow"
	mouse_filter = Control.MOUSE_FILTER_STOP
	if ResourceLoader.exists(ICON_BONUS_PATH):
		_bonus_icon_tex = load(ICON_BONUS_PATH) as Texture2D
	_build_layout()
	apply_localization()
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _on_language_changed(_locale: String) -> void:
	apply_localization()
	if _last_player_ref != null and is_instance_valid(_last_player_ref):
		refresh_from_player(_last_player_ref)

func apply_localization() -> void:
	if _header_label != null:
		_header_label.text = LocalizationManager.t("CHAR_TITLE")
	if _runes_header_label != null:
		_runes_header_label.text = LocalizationManager.t("CHAR_RUNES")
	if _stats_title_label != null:
		_stats_title_label.text = LocalizationManager.t("CHAR_STATS_TITLE")
	if _bonus_header_label != null:
		_bonus_header_label.text = LocalizationManager.t("CHAR_BONUSES_TITLE")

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
		var tile: PanelContainer = row_data.get("tile") as PanelContainer
		var name_lbl: Label = row_data.get("name") as Label
		var plus_btn: Button = row_data.get("btn") as Button
		if tile != null:
			tile.tooltip_text = full_txt
		if name_lbl != null:
			name_lbl.text = short_txt
		if plus_btn != null:
			plus_btn.tooltip_text = LocalizationManager.tf("CHAR_ALLOC_TIP", [full_txt])

func _build_layout() -> void:
	# Ширина під двокільцеве екіпірування + колонку рун, стикується впритул до Інвентарю
	custom_minimum_size = Vector2(464.0, 0.0)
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

	# 1. Заголовок (просто "ГРАВЕЦЬ" — без дублювання рівня)
	var header_row: HBoxContainer = HBoxContainer.new()
	root_vbox.add_child(header_row)

	_header_label = Label.new()
	_header_label.text = "ГРАВЕЦЬ"
	_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_label.add_theme_font_size_override("font_size", 19)
	_header_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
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

	# 2Б. Горизонтальний ряд із 4 слотів Рун по центру під кільцем спорядження
	var runes_vbox: VBoxContainer = VBoxContainer.new()
	runes_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	runes_vbox.add_theme_constant_override("separation", 4)
	root_vbox.add_child(runes_vbox)

	_runes_header_label = Label.new()
	_runes_header_label.text = LocalizationManager.t("CHAR_RUNES")
	_runes_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_runes_header_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_runes_header_label.add_theme_font_size_override("font_size", 13)
	_runes_header_label.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	runes_vbox.add_child(_runes_header_label)

	var runes_row: HBoxContainer = HBoxContainer.new()
	runes_row.alignment = BoxContainer.ALIGNMENT_CENTER
	runes_row.add_theme_constant_override("separation", 12)
	runes_vbox.add_child(runes_row)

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
	_stats_title_label.add_theme_font_size_override("font_size", 14)
	_stats_title_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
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
			l_name.add_theme_font_size_override("font_size", 13)
			l_name.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
			s_row.add_child(l_name)
			_combat_name_labels[s_key] = l_name

			var l_val: Label = Label.new()
			l_val.text = "0"
			l_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			l_val.add_theme_font_size_override("font_size", 13)
			l_val.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
			s_row.add_child(l_val)
			_combat_value_labels[s_key] = l_val

	stats_vbox.add_child(HSeparator.new())

	# 4. Блок «Бонуси Персонажа» (заголовок по центру + м'яка рвана підкладка)
	_bonus_header_label = Label.new()
	_bonus_header_label.text = LocalizationManager.t("CHAR_BONUSES_TITLE")
	_bonus_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bonus_header_label.add_theme_font_size_override("font_size", 13)
	_bonus_header_label.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	stats_vbox.add_child(_bonus_header_label)

	var bonus_box: PanelContainer = PanelContainer.new()
	var bonus_style: StyleBoxTexture = _make_ink_tex_style(TEX_SUBPANEL, 16.0, 12.0, 12.0, 8.0)
	bonus_box.add_theme_stylebox_override("panel", bonus_style)
	stats_vbox.add_child(bonus_box)

	_bonuses_vbox = VBoxContainer.new()
	_bonuses_vbox.add_theme_constant_override("separation", 4)
	bonus_box.add_child(_bonuses_vbox)

	stats_vbox.add_child(HSeparator.new())

	# 5. Компактний горизонтальний ряд первинних атрибутів (СИЛ / СПР / ІНТ / ВИТ / УДЧ)
	_points_label = Label.new()
	_points_label.text = "Атрибути · Вільних очок: 0"
	_points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_points_label.add_theme_font_size_override("font_size", 13)
	_points_label.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	stats_vbox.add_child(_points_label)

	var attr_bar: HBoxContainer = HBoxContainer.new()
	attr_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	attr_bar.add_theme_constant_override("separation", 6)
	stats_vbox.add_child(attr_bar)

	var tile_style: StyleBoxTexture = _make_ink_tex_style(TEX_SUBPANEL, 12.0, 10.0, 4.0, 6.0)
	var plus_normal: StyleBoxTexture = _make_ink_tex_style(TEX_BTN_SQ_NORMAL, 8.0, 6.0, 4.0, 2.0)
	var plus_hover: StyleBoxTexture = _make_ink_tex_style(TEX_BTN_SQ_HOVER, 8.0, 6.0, 4.0, 2.0)
	var plus_disabled: StyleBoxTexture = _make_ink_tex_style(TEX_BTN_SQ_NORMAL, 8.0, 6.0, 4.0, 2.0, Color(0.65, 0.65, 0.65, 0.42))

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
		tile_vbox.add_theme_constant_override("separation", 2)
		tile.add_child(tile_vbox)

		var val_lbl: Label = Label.new()
		val_lbl.text = "0"
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		val_lbl.add_theme_font_size_override("font_size", 16)
		val_lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
		tile_vbox.add_child(val_lbl)

		var name_lbl: Label = Label.new()
		name_lbl.text = short_lbl
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 11)
		name_lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
		tile_vbox.add_child(name_lbl)

		var plus_btn: Button = Button.new()
		plus_btn.text = "+"
		plus_btn.custom_minimum_size = Vector2(0.0, 22.0)
		plus_btn.disabled = true
		plus_btn.focus_mode = Control.FOCUS_NONE
		plus_btn.tooltip_text = LocalizationManager.tf("CHAR_ALLOC_TIP", [full_tip])
		plus_btn.add_theme_font_size_override("font_size", 13)
		plus_btn.add_theme_stylebox_override("normal", plus_normal)
		plus_btn.add_theme_stylebox_override("hover", plus_hover)
		plus_btn.add_theme_stylebox_override("pressed", plus_normal)
		plus_btn.add_theme_stylebox_override("focus", plus_hover)
		plus_btn.add_theme_stylebox_override("disabled", plus_disabled)
		plus_btn.pressed.connect(func() -> void: allocate_stat_requested.emit(stat_key))
		tile_vbox.add_child(plus_btn)

		_attr_rows[stat_key] = {
			"tile": tile,
			"name": name_lbl,
			"value": val_lbl,
			"btn": plus_btn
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
	slot_ui.unequip_requested.connect(_on_equip_slot_unequip)
	_equip_slots[slot_id] = slot_ui
	return slot_ui

func _on_equip_slot_drop(inventory_index: int, target_slot: int) -> void:
	equip_drop_requested.emit(inventory_index, target_slot)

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
func refresh_from_player(player: Player) -> void:
	if player == null or not is_instance_valid(player):
		return
	_last_player_ref = player

	var free_pts: int = player.experience.unspent_stat_points if player.experience != null else 0

	_header_label.text = LocalizationManager.t("CHAR_TITLE")

	# Оновлення всіх 17 слотів екіпірування (зовнішнє + внутрішнє кільця + 4 руни)
	for slot_key: Variant in _equip_slots.keys():
		var slot_id: int = int(slot_key)
		var slot_ui: EquipmentSlotUI = _equip_slots[slot_id] as EquipmentSlotUI
		if slot_ui == null:
			continue
		if player.equipped_items.has(slot_id) and player.equipped_items[slot_id] is EquipmentData:
			slot_ui.refresh_slot(player.equipped_items[slot_id] as EquipmentData)
		else:
			slot_ui.refresh_slot(null)

	# Оновлення первинних атрибутів
	_points_label.text = LocalizationManager.tf("CHAR_POINTS_FMT", [free_pts])
	_points_label.add_theme_color_override(
		"font_color",
		UIPalette.STAT_POSITIVE if free_pts > 0 else UIPalette.GOLD_ANTIQUE
	)

	if player.stats != null:
		for attr_def: Dictionary in PRIMARY_ATTRIBUTES:
			var stat_key: String = str(attr_def["key"])
			var row_data: Dictionary = _attr_rows.get(stat_key, {}) as Dictionary
			var val_lbl: Label = row_data.get("value") as Label
			var plus_btn: Button = row_data.get("btn") as Button
			if val_lbl != null:
				val_lbl.text = str(int(roundf(player.stats.get_stat(stat_key))))
			if plus_btn != null:
				plus_btn.disabled = free_pts <= 0

		# Оновлення 2-колонкової таблиці бойових PvE-характеристик
		var max_hp: int = int(roundf(player.stats.get_stat("max_health")))
		var cur_hp: int = int(roundf(player.health.current_health)) if player.health != null else max_hp
		_set_combat_val("health", "%d / %d" % [cur_hp, max_hp])
		_set_combat_val("physical_damage", str(int(roundf(player.stats.get_stat("physical_damage")))))
		_set_combat_val("magic_damage", str(int(roundf(player.stats.get_stat("magic_damage")))))
		_set_combat_val("attack_speed", "%.2f" % player.stats.get_stat("attack_speed"))
		_set_combat_val("armor", str(int(roundf(player.stats.get_stat("armor")))))
		_set_combat_val("critical_chance", "%.1f%%" % (player.stats.get_stat("critical_chance") * 100.0))
		_set_combat_val("critical_multiplier", "%d%%" % int(roundf(player.stats.get_stat("critical_multiplier") * 100.0)))
		_set_combat_val("evasion", "%.1f%%" % (player.stats.get_stat("evasion") * 100.0))
		_set_combat_val("movement_speed", str(int(roundf(player.stats.get_stat("movement_speed")))))
		_set_combat_val("life_steal", "%.1f%%" % (player.stats.get_stat("life_steal") * 100.0))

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
		empty_lbl.add_theme_font_size_override("font_size", 12)
		empty_lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
		_bonuses_vbox.add_child(empty_lbl)
		return

	for text_line: String in lines:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_bonuses_vbox.add_child(row)

		if _bonus_icon_tex != null:
			var ic: TextureRect = TextureRect.new()
			ic.texture = _bonus_icon_tex
			ic.custom_minimum_size = Vector2(12.0, 12.0)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(ic)

		var lbl: Label = Label.new()
		lbl.text = text_line
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
		row.add_child(lbl)

func _set_combat_val(key: String, text_val: String) -> void:
	var lbl: Label = _combat_value_labels.get(key) as Label
	if lbl != null:
		lbl.text = text_val
