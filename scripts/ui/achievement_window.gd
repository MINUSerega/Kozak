extends Control
class_name AchievementWindow

signal closed

const SCENE_PATH: String = "res://ui/achievement_window.tscn"
const TEX_SUBPANEL: String = "res://ui/sprites/subpanel_ink.png"
const ICON_MEDAL: String = "res://ui/sprites/icons/icon_medal_gold.png"
const ICON_TROPHY: String = "res://ui/sprites/icons/icon_achievements_gold.png"

var _player: Player = null
var _title_label: Label = null
var _progress_label: Label = null
var _tabs: TabContainer = null
var _achievements_list: VBoxContainer = null
var _stats_grid: GridContainer = null
var _btn_corner_close: Button = null

var _subpanel_tex: Texture2D = null
var _medal_tex: Texture2D = null
var _trophy_tex: Texture2D = null
var _bar_bg_style: StyleBoxFlat = null
var _bar_fill_locked: StyleBoxFlat = null
var _bar_fill_unlocked: StyleBoxFlat = null

static func instantiate_scene() -> AchievementWindow:
	if ResourceLoader.exists(SCENE_PATH):
		var packed: PackedScene = load(SCENE_PATH) as PackedScene
		if packed != null:
			return packed.instantiate() as AchievementWindow
	return AchievementWindow.new()

func _ready() -> void:
	name = "AchievementWindow"
	_init_cached_styles()
	_bind_scene_nodes()
	apply_localization()
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)
	hide()

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _init_cached_styles() -> void:
	if ResourceLoader.exists(TEX_SUBPANEL):
		_subpanel_tex = load(TEX_SUBPANEL) as Texture2D
	if ResourceLoader.exists(ICON_MEDAL):
		_medal_tex = load(ICON_MEDAL) as Texture2D
	if ResourceLoader.exists(ICON_TROPHY):
		_trophy_tex = load(ICON_TROPHY) as Texture2D

	_bar_bg_style = StyleBoxFlat.new()
	_bar_bg_style.bg_color = Color(0.05, 0.048, 0.045, 0.85)
	_bar_bg_style.border_color = Color(UIPalette.BRONZE_MUTED, 0.55)
	_bar_bg_style.border_width_left = 1
	_bar_bg_style.border_width_top = 1
	_bar_bg_style.border_width_right = 1
	_bar_bg_style.border_width_bottom = 1
	_bar_bg_style.corner_radius_top_left = 3
	_bar_bg_style.corner_radius_top_right = 3
	_bar_bg_style.corner_radius_bottom_right = 3
	_bar_bg_style.corner_radius_bottom_left = 3

	_bar_fill_locked = StyleBoxFlat.new()
	_bar_fill_locked.bg_color = UIPalette.GOLD_ANTIQUE
	_bar_fill_locked.corner_radius_top_left = 3
	_bar_fill_locked.corner_radius_top_right = 3
	_bar_fill_locked.corner_radius_bottom_right = 3
	_bar_fill_locked.corner_radius_bottom_left = 3

	_bar_fill_unlocked = StyleBoxFlat.new()
	_bar_fill_unlocked.bg_color = UIPalette.STAT_POSITIVE
	_bar_fill_unlocked.corner_radius_top_left = 3
	_bar_fill_unlocked.corner_radius_top_right = 3
	_bar_fill_unlocked.corner_radius_bottom_right = 3
	_bar_fill_unlocked.corner_radius_bottom_left = 3

func _bind_scene_nodes() -> void:
	_title_label = get_node_or_null("%TitleLabel") as Label
	_progress_label = get_node_or_null("%ProgressLabel") as Label
	_tabs = get_node_or_null("%Tabs") as TabContainer
	_achievements_list = get_node_or_null("%AchievementsList") as VBoxContainer
	_stats_grid = get_node_or_null("%StatsGrid") as GridContainer
	_btn_corner_close = get_node_or_null("%BtnCornerClose") as Button
	if _btn_corner_close != null and not _btn_corner_close.pressed.is_connected(close_achievements):
		_btn_corner_close.pressed.connect(close_achievements)

func _on_language_changed(_locale: String) -> void:
	apply_localization()
	if visible:
		refresh_all()

func apply_localization() -> void:
	if _title_label != null:
		_title_label.text = LocalizationManager.t("ACH_WINDOW_TITLE")
	if _tabs != null and _tabs.get_tab_count() >= 2:
		_tabs.set_tab_title(0, LocalizationManager.t("ACH_TAB_LIST"))
		_tabs.set_tab_title(1, LocalizationManager.t("ACH_TAB_STATS"))
	if _btn_corner_close != null:
		_btn_corner_close.tooltip_text = LocalizationManager.t("UI_CLOSE")

func open_achievements(player: Player) -> void:
	if player == null or not is_instance_valid(player):
		return
	_player = player
	apply_localization()
	refresh_all()
	show()
	UIPalette.animate_window_open(self)

func close_achievements() -> void:
	hide()
	closed.emit()

func refresh_all() -> void:
	if _player == null or not is_instance_valid(_player) or _player.achievements == null:
		return
	var db: AchievementDB = GameDB.achievements
	if db == null:
		return

	var all_achs: Array[AchievementData] = db.get_all_achievements()
	var unlocked_cnt: int = _player.achievements.get_valid_unlocked_count()
	if _progress_label != null:
		_progress_label.text = LocalizationManager.tf("ACH_PROGRESS_COUNTER", [unlocked_cnt, all_achs.size()])

	_populate_achievements_tab(all_achs)
	_populate_stats_tab(unlocked_cnt, all_achs.size())
	UIPalette.apply_current_text_scale(self)

func _populate_achievements_tab(all_achs: Array[AchievementData]) -> void:
	_clear_children(_achievements_list)
	if all_achs.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = LocalizationManager.t("ACH_EMPTY_LIST")
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_lbl.custom_minimum_size = Vector2(0.0, 64.0)
		empty_lbl.add_theme_font_size_override("font_size", 16)
		empty_lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
		_achievements_list.add_child(empty_lbl)
		return

	# Спочатку показуємо відкриті трофеї, далі — у процесі (від найбільшого % виконання)
	var unlocked_list: Array[AchievementData] = []
	var locked_list: Array[AchievementData] = []
	for ach: AchievementData in all_achs:
		if _player.achievements.is_unlocked(ach.id):
			unlocked_list.append(ach)
		else:
			locked_list.append(ach)

	locked_list.sort_custom(func(a: AchievementData, b: AchievementData) -> bool:
		var pa: float = float(_player.achievements.get_stat_int(a.stat_key)) / float(maxi(1, a.target_value))
		var pb: float = float(_player.achievements.get_stat_int(b.stat_key)) / float(maxi(1, b.target_value))
		return pa > pb
	)

	for ach: AchievementData in unlocked_list:
		_achievements_list.add_child(_build_achievement_card(ach, true))
	for ach: AchievementData in locked_list:
		_achievements_list.add_child(_build_achievement_card(ach, false))

func _build_achievement_card(ach: AchievementData, unlocked: bool) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if _subpanel_tex != null:
		st.texture = _subpanel_tex
	st.texture_margin_left = 14.0
	st.texture_margin_right = 14.0
	st.texture_margin_top = 10.0
	st.texture_margin_bottom = 10.0
	st.content_margin_left = 14.0
	st.content_margin_right = 16.0
	st.content_margin_top = 12.0
	st.content_margin_bottom = 12.0
	st.modulate_color = Color(1.06, 0.99, 0.85, 0.90) if unlocked else Color(0.92, 0.90, 0.86, 0.78)
	card.add_theme_stylebox_override("panel", st)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	card.add_child(hbox)

	# 1. Іконка досягнення
	var badge_box: PanelContainer = PanelContainer.new()
	badge_box.custom_minimum_size = Vector2(52.0, 52.0)
	badge_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var badge_st: StyleBoxFlat = StyleBoxFlat.new()
	badge_st.bg_color = Color(0.11, 0.10, 0.08, 0.88)
	badge_st.border_color = UIPalette.GOLD_BRIGHT if unlocked else Color(UIPalette.BRONZE_MUTED, 0.55)
	badge_st.border_width_left = 1
	badge_st.border_width_top = 1
	badge_st.border_width_right = 1
	badge_st.border_width_bottom = 1
	badge_st.corner_radius_top_left = 6
	badge_st.corner_radius_top_right = 6
	badge_st.corner_radius_bottom_right = 6
	badge_st.corner_radius_bottom_left = 6
	badge_st.content_margin_left = 8.0
	badge_st.content_margin_right = 8.0
	badge_st.content_margin_top = 8.0
	badge_st.content_margin_bottom = 8.0
	badge_box.add_theme_stylebox_override("panel", badge_st)
	hbox.add_child(badge_box)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture = _medal_tex if (unlocked and _medal_tex != null) else _trophy_tex
	icon_rect.modulate = Color(1.08, 1.02, 0.88, 1.0) if unlocked else Color(0.60, 0.58, 0.54, 0.68)
	badge_box.add_child(icon_rect)

	# 2. Текст, прогрес-бар і нагорода
	var info_vbox: VBoxContainer = VBoxContainer.new()
	info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vbox.add_theme_constant_override("separation", 5)
	hbox.add_child(info_vbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	info_vbox.add_child(top_row)

	var title_lbl: Label = Label.new()
	title_lbl.text = ach.title
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 17)
	title_lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT if unlocked else UIPalette.TEXT_PRIMARY)
	top_row.add_child(title_lbl)

	var cur_val: int = ach.target_value if unlocked else mini(ach.target_value, _player.achievements.get_stat_int(ach.stat_key))
	var status_lbl: Label = Label.new()
	status_lbl.add_theme_font_size_override("font_size", 14)
	if unlocked:
		status_lbl.text = "✓ " + LocalizationManager.t("ACH_STATUS_UNLOCKED")
		status_lbl.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE)
	else:
		status_lbl.text = "%s / %s" % [InventoryWindow.format_number(cur_val), InventoryWindow.format_number(ach.target_value)]
		status_lbl.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	top_row.add_child(status_lbl)

	if not ach.description.is_empty():
		var desc_lbl: Label = Label.new()
		desc_lbl.text = ach.description
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 14)
		desc_lbl.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
		info_vbox.add_child(desc_lbl)

	var prog_bar: ProgressBar = ProgressBar.new()
	prog_bar.custom_minimum_size = Vector2(0.0, 8.0)
	prog_bar.show_percentage = false
	prog_bar.min_value = 0.0
	prog_bar.max_value = float(maxi(1, ach.target_value))
	prog_bar.value = float(cur_val)
	prog_bar.add_theme_stylebox_override("background", _bar_bg_style)
	prog_bar.add_theme_stylebox_override("fill", _bar_fill_unlocked if unlocked else _bar_fill_locked)
	info_vbox.add_child(prog_bar)

	var rew_text: String = ach.get_reward_summary()
	if not rew_text.is_empty():
		var rew_lbl: Label = Label.new()
		rew_lbl.text = "%s:  %s" % [LocalizationManager.t("QST_LABEL_REWARD"), rew_text]
		rew_lbl.add_theme_font_size_override("font_size", 13)
		rew_lbl.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE if unlocked else UIPalette.TEXT_MUTED)
		info_vbox.add_child(rew_lbl)

	return card

func _populate_stats_tab(unlocked_cnt: int, total_cnt: int) -> void:
	_clear_children(_stats_grid)
	var ac: AchievementComponent = _player.achievements

	var dist_m: float = ac.get_stat("distance_walked_m")
	var dist_str: String = ("%.2f %s" % [dist_m / 1000.0, LocalizationManager.t("ACH_UNIT_KM")]) if dist_m >= 1000.0 else ("%s %s" % [InventoryWindow.format_number(int(floor(dist_m))), LocalizationManager.t("ACH_UNIT_M")])

	var rows: Array[Dictionary] = [
		{"key": "ACH_STAT_KILLS", "val": InventoryWindow.format_number(ac.get_stat_int("enemies_killed")), "col": UIPalette.TEXT_PRIMARY},
		{"key": "ACH_STAT_DISTANCE", "val": dist_str, "col": UIPalette.GOLD_BRIGHT},
		{"key": "ACH_STAT_RESOURCES", "val": InventoryWindow.format_number(ac.get_stat_int("resources_gathered")), "col": UIPalette.STAT_POSITIVE},
		{"key": "ACH_STAT_MAX_ENCHANT", "val": "+%d" % ac.get_stat_int("max_enchant_level"), "col": UIPalette.GOLD_BRIGHT},
		{"key": "ACH_STAT_GOLD", "val": InventoryWindow.format_number(ac.get_stat_int("gold_earned")), "col": UIPalette.CURRENCY_GOLD},
		{"key": "ACH_STAT_QUESTS", "val": InventoryWindow.format_number(ac.get_stat_int("quests_completed")), "col": UIPalette.TEXT_PRIMARY},
		{"key": "ACH_STAT_CRAFTED", "val": InventoryWindow.format_number(ac.get_stat_int("items_crafted")), "col": UIPalette.TEXT_PRIMARY},
		{"key": "ACH_STAT_SALVAGED", "val": InventoryWindow.format_number(ac.get_stat_int("items_salvaged")), "col": UIPalette.TEXT_PRIMARY},
		{"key": "ACH_STAT_PLAYTIME", "val": AchievementComponent.format_play_time(ac.get_stat("play_time_seconds")), "col": UIPalette.GOLD_ANTIQUE},
		{"key": "ACH_STAT_UNLOCKED", "val": "%d / %d" % [unlocked_cnt, total_cnt], "col": UIPalette.STAT_POSITIVE}
	]

	for entry: Dictionary in rows:
		_stats_grid.add_child(_build_stat_tile(
			LocalizationManager.t(str(entry["key"])),
			str(entry["val"]),
			entry["col"] as Color
		))

func _build_stat_tile(label_text: String, value_text: String, value_color: Color) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if _subpanel_tex != null:
		st.texture = _subpanel_tex
	st.texture_margin_left = 14.0
	st.texture_margin_right = 14.0
	st.texture_margin_top = 10.0
	st.texture_margin_bottom = 10.0
	st.content_margin_left = 16.0
	st.content_margin_right = 16.0
	st.content_margin_top = 12.0
	st.content_margin_bottom = 12.0
	st.modulate_color = Color(0.95, 0.92, 0.88, 0.84)
	panel.add_theme_stylebox_override("panel", st)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)

	var name_lbl: Label = Label.new()
	name_lbl.text = label_text
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 15)
	name_lbl.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	row.add_child(name_lbl)

	var val_lbl: Label = Label.new()
	val_lbl.text = value_text
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val_lbl.add_theme_font_size_override("font_size", 18)
	val_lbl.add_theme_color_override("font_color", value_color)
	row.add_child(val_lbl)

	return panel

func _clear_children(container: Node) -> void:
	if container == null:
		return
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()
