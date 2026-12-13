extends PanelContainer
class_name CharacterWindow

## Сигнал зняття предмета зі слота екіпірування назад в інвентар
signal unequip_requested(slot_type: int)
## Сигнал вкладання 1 вільного очка в обраний первинний атрибут
signal allocate_stat_requested(stat_name: String)
## Сигнал відкриття вікна Кодексу / Колекції
signal open_codex_requested

# Упорядкований перелік слотів екіпірування та їхніх підписів
const SLOT_DEFINITIONS: Array[Dictionary] = [
	{"slot": EquipmentData.EquipmentSlot.WEAPON, "label": "Зброя"},
	{"slot": EquipmentData.EquipmentSlot.OFFHAND, "label": "Ліва рука"},
	{"slot": EquipmentData.EquipmentSlot.HEAD, "label": "Шолом"},
	{"slot": EquipmentData.EquipmentSlot.CHEST, "label": "Броня"},
	{"slot": EquipmentData.EquipmentSlot.LEGS, "label": "Штани"},
	{"slot": EquipmentData.EquipmentSlot.FEET, "label": "Чоботи"},
	{"slot": EquipmentData.EquipmentSlot.ACCESSORY, "label": "Біжутерія"}
]

# Первинні атрибути для ручного розподілу очок рівня
const PRIMARY_ATTRIBUTES: Array[Dictionary] = [
	{"key": "strength", "label": "Сила"},
	{"key": "dexterity", "label": "Спритність"},
	{"key": "intelligence", "label": "Інтелект"},
	{"key": "constitution", "label": "Витривалість"},
	{"key": "luck", "label": "Удача"}
]

var _header_label: Label = null
var _gold_label: Label = null
var _xp_bar: ProgressBar = null
var _xp_label: Label = null
var _points_label: Label = null
var _combat_stats_label: Label = null

# Кеш кнопок слотів: { EquipmentSlot (int): Button }
var _slot_buttons: Dictionary = {}
# Кеш рядків первинних атрибутів: { stat_key (String): { "value": Label, "btn": Button } }
var _attr_rows: Dictionary = {}

func _ready() -> void:
	name = "CharacterWindow"
	_build_layout()

## Побудова вікна характеристик та екіпірування з адаптивними якорями
func _build_layout() -> void:
	set_anchors_preset(Control.PRESET_CENTER_LEFT)
	anchor_left = 0.0
	anchor_right = 0.0
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = 60.0
	offset_right = 500.0
	offset_top = -300.0
	offset_bottom = 300.0

	if String(ProjectSettings.get_setting("gui/theme/custom", "")).is_empty():
		var panel_style: StyleBoxFlat = StyleBoxFlat.new()
		panel_style.bg_color = Color(0.08, 0.08, 0.09, 0.93)
		panel_style.border_color = Color(0.76, 0.60, 0.28, 0.95)
		panel_style.set_border_width_all(2)
		panel_style.set_corner_radius_all(8)
		panel_style.set_content_margin_all(14)
		add_theme_stylebox_override("panel", panel_style)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(vbox)

	# 1. Заголовок (Рівень + Золото)
	var header_row: HBoxContainer = HBoxContainer.new()
	vbox.add_child(header_row)

	_header_label = Label.new()
	_header_label.text = "КОЗАК — Рівень 1"
	_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_label.add_theme_font_size_override("font_size", 19)
	_header_label.add_theme_color_override("font_color", Color(0.95, 0.80, 0.35))
	header_row.add_child(_header_label)

	_gold_label = Label.new()
	_gold_label.text = "Золото: 0"
	_gold_label.add_theme_font_size_override("font_size", 16)
	_gold_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.25))
	header_row.add_child(_gold_label)

	# 2. Смужка досвіду
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(0.0, 20.0)
	_xp_bar.show_percentage = false
	vbox.add_child(_xp_bar)

	_xp_label = Label.new()
	_xp_label.text = "XP: 0 / 100"
	_xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_xp_label.add_theme_font_size_override("font_size", 13)
	_xp_label.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	vbox.add_child(_xp_label)

	vbox.add_child(HSeparator.new())

	# 3. Слоти екіпірування (тап по зайнятому слоту знімає річ назад у сумку)
	var eq_title: Label = Label.new()
	eq_title.text = "Екіпірування (натисни, щоб зняти)"
	eq_title.add_theme_font_size_override("font_size", 15)
	eq_title.add_theme_color_override("font_color", Color(0.9, 0.82, 0.65))
	vbox.add_child(eq_title)

	var eq_grid: GridContainer = GridContainer.new()
	eq_grid.columns = 2
	eq_grid.add_theme_constant_override("h_separation", 8)
	eq_grid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(eq_grid)

	for def: Dictionary in SLOT_DEFINITIONS:
		var slot_id: int = int(def["slot"])
		var slot_caption: String = str(def["label"])
		var btn: Button = Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 44.0)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = slot_caption + ": —"
		btn.expand_icon = true
		btn.pressed.connect(func() -> void: unequip_requested.emit(slot_id))
		eq_grid.add_child(btn)
		_slot_buttons[slot_id] = btn

	vbox.add_child(HSeparator.new())

	# 4. Первинні атрибути та розподіл очок рівня
	_points_label = Label.new()
	_points_label.text = "Атрибути (вільних очок: 0)"
	_points_label.add_theme_font_size_override("font_size", 15)
	_points_label.add_theme_color_override("font_color", Color(0.9, 0.82, 0.65))
	vbox.add_child(_points_label)

	for attr_def: Dictionary in PRIMARY_ATTRIBUTES:
		var stat_key: String = str(attr_def["key"])
		var attr_label: String = str(attr_def["label"])

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		vbox.add_child(row)

		var name_lbl: Label = Label.new()
		name_lbl.text = attr_label
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_lbl)

		var val_lbl: Label = Label.new()
		val_lbl.text = "0"
		val_lbl.custom_minimum_size = Vector2(56.0, 0.0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(val_lbl)

		var plus_btn: Button = Button.new()
		plus_btn.text = "+"
		plus_btn.custom_minimum_size = Vector2(40.0, 34.0)
		plus_btn.disabled = true
		plus_btn.pressed.connect(func() -> void: allocate_stat_requested.emit(stat_key))
		row.add_child(plus_btn)

		_attr_rows[stat_key] = {
			"value": val_lbl,
			"btn": plus_btn
		}

	vbox.add_child(HSeparator.new())

	# 5. Похідні бойові характеристики
	var combat_title: Label = Label.new()
	combat_title.text = "Бойові показники"
	combat_title.add_theme_font_size_override("font_size", 15)
	combat_title.add_theme_color_override("font_color", Color(0.9, 0.82, 0.65))
	vbox.add_child(combat_title)

	_combat_stats_label = Label.new()
	_combat_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_combat_stats_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(_combat_stats_label)

	vbox.add_child(HSeparator.new())

	# Кнопка швидкого відкриття Кодексу / Колекції (зручно для ПК та Android / iOS)
	var btn_codex: Button = Button.new()
	btn_codex.text = "Кодекс / Колекція [K]"
	btn_codex.custom_minimum_size = Vector2(0.0, 42.0)
	btn_codex.pressed.connect(func() -> void: open_codex_requested.emit())
	vbox.add_child(btn_codex)

## Повне оновлення інтерфейсу персонажа з актуальних даних Player
func refresh_from_player(player: Player) -> void:
	if player == null or not is_instance_valid(player):
		return

	# Рівень, XP та золото
	var lvl: int = player.experience.current_level if player.experience != null else 1
	var xp_cur: int = player.experience.current_xp if player.experience != null else 0
	var xp_next: int = player.experience.get_xp_for_next_level() if player.experience != null else 100
	var free_pts: int = player.experience.unspent_stat_points if player.experience != null else 0

	_header_label.text = "КОЗАК — Рівень %d" % lvl
	_gold_label.text = "Золото: %d" % player.gold

	_xp_bar.max_value = float(maxi(1, xp_next))
	_xp_bar.value = float(xp_cur)
	_xp_label.text = "XP: %d / %d" % [xp_cur, xp_next] if xp_next > 0 else "XP: MAX"

	# Оновлення слотів екіпірування
	for def: Dictionary in SLOT_DEFINITIONS:
		var slot_id: int = int(def["slot"])
		var slot_caption: String = str(def["label"])
		var btn: Button = _slot_buttons.get(slot_id) as Button
		if btn == null:
			continue

		if player.equipped_items.has(slot_id) and player.equipped_items[slot_id] is EquipmentData:
			var eq: EquipmentData = player.equipped_items[slot_id] as EquipmentData
			btn.text = eq.get_display_name()
			btn.icon = eq.icon
			btn.disabled = false
			btn.add_theme_color_override("font_color", ItemActionCard.get_rarity_color(eq.rarity))
		else:
			btn.text = slot_caption + ": —"
			btn.icon = null
			btn.disabled = true
			btn.add_theme_color_override("font_color", Color(0.55, 0.55, 0.58))

	# Оновлення первинних атрибутів
	_points_label.text = "Атрибути (вільних очок: %d)" % free_pts
	_points_label.add_theme_color_override(
		"font_color",
		Color(0.45, 1.0, 0.55) if free_pts > 0 else Color(0.9, 0.82, 0.65)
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

		# Оновлення бойових показників
		var max_hp: int = int(roundf(player.stats.get_stat("max_health")))
		var cur_hp: int = int(roundf(player.health.current_health)) if player.health != null else max_hp
		var phys_dmg: int = int(roundf(player.stats.get_stat("physical_damage")))
		var mag_dmg: int = int(roundf(player.stats.get_stat("magic_damage")))
		var armor: int = int(roundf(player.stats.get_stat("armor")))
		var crit_pct: float = player.stats.get_stat("critical_chance") * 100.0
		var evade_pct: float = player.stats.get_stat("evasion") * 100.0
		var move_spd: int = int(roundf(player.stats.get_stat("movement_speed")))

		_combat_stats_label.text = (
			"Здоров'я: %d / %d\nФіз. шкода: %d   |   Маг. шкода: %d\nБроня: %d   |   Швидкість: %d\nШанс криту: %.1f%%   |   Ухилення: %.1f%%"
			% [cur_hp, max_hp, phys_dmg, mag_dmg, armor, move_spd, crit_pct, evade_pct]
		)
