extends Control
class_name SideMenuDrawer

## Сигнали вибору пунктів бокового меню
signal inventory_requested
signal character_requested
signal codex_requested
signal coming_soon_requested(feature_title_key: String)
signal settings_requested
signal save_game_requested
signal main_menu_requested
signal exit_game_requested
signal closed

const SCENE_PATH: String = "res://ui/side_menu_drawer.tscn"
# Повна ширина шару (включає плавний градієнтний шлейф прозорості ліворуч)
const BACKDROP_TOTAL_WIDTH: float = 650.0
# Ширина інтерактивної зони меню (основна колонка + вузька права панель іконок)
const INTERACTIVE_WIDTH: float = 460.0
const RIGHT_RAIL_WIDTH: float = 56.0
const SLIDE_IN_DURATION: float = 0.20
const SLIDE_OUT_DURATION: float = 0.15

const TEX_SUBPANEL: String = "res://ui/sprites/subpanel_ink.png"
const TEX_LEVEL_DIAMOND: String = "res://ui/sprites/hud_level_diamond.png"
const TEX_BTN_SQ_NORMAL: String = "res://ui/sprites/btn_ink_sq_normal.png"
const TEX_BTN_SQ_HOVER: String = "res://ui/sprites/btn_ink_sq_hover.png"
const TEX_BTN_SQ_ACTIVE: String = "res://ui/sprites/btn_ink_sq_active.png"
const TEX_BTN_SQ_DANGER: String = "res://ui/sprites/btn_ink_sq_danger.png"

const ICON_BAG: String = "res://ui/sprites/icons/icon_inventory_gold.png"
const ICON_CHARACTER: String = "res://ui/sprites/icons/icon_helmet_gold.png"
const ICON_CODEX: String = "res://ui/sprites/icons/icon_codex_gold.png"
const ICON_QUEST: String = "res://ui/sprites/icons/icon_quest_gold.png"
const ICON_SKILLS: String = "res://ui/sprites/icons/icon_skills_gold.png"
const ICON_DAILY: String = "res://ui/sprites/icons/icon_daily_gold.png"
const ICON_SETTINGS: String = "res://ui/sprites/icons/icon_settings_gold.png"
const ICON_SAVE: String = "res://ui/sprites/icons/icon_save.svg"
const ICON_HOME: String = "res://ui/sprites/icons/icon_home.svg"
const ICON_EXIT: String = "res://ui/sprites/icons/icon_exit.svg"
const ICON_GOLD: String = "res://ui/sprites/icons/icon_coin_gold.png"
const ICON_PREMIUM: String = "res://ui/sprites/icons/icon_gem_gold.png"

var _outside_catcher: Control = null
var _slide_container: Control = null
var _slide_tween: Tween = null
var _is_open: bool = false
var _last_player: Player = null

# Елементи картки героя
var _level_label: Label = null
var _hero_name_label: Label = null
var _stat_points_label: Label = null
var _time_label: Label = null
var _gold_label: Label = null
var _premium_label: Label = null

# Локалізовані елементи та підпис збереження
var _save_tile_sub_label: Label = null
var _localized_labels: Array[Dictionary] = []
var _localized_tooltips: Array[Dictionary] = []

# Кешовані Ink-Wash стилі плиток
var _tile_style_normal: StyleBoxTexture = null
var _tile_style_hover: StyleBoxTexture = null
var _tile_style_pressed: StyleBoxTexture = null
var _tile_style_danger_hover: StyleBoxTexture = null

## Створює екземпляр бокового меню зі сцени .tscn (із резервом на програмне створення)
static func instantiate_scene() -> SideMenuDrawer:
	if ResourceLoader.exists(SCENE_PATH):
		var packed: PackedScene = load(SCENE_PATH) as PackedScene
		if packed != null:
			return packed.instantiate() as SideMenuDrawer
	return SideMenuDrawer.new()

func _ready() -> void:
	name = "SideMenuDrawer"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_init_tile_styles()
	if not _bind_scene_nodes():
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_build_ui()
	visible = false
	apply_localization()

	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)

func _bind_scene_nodes() -> bool:
	_outside_catcher = get_node_or_null("%OutsideClickCatcher") as Control
	_slide_container = get_node_or_null("%DrawerSlideRoot") as Control
	_level_label = get_node_or_null("%LevelLabel") as Label
	_hero_name_label = get_node_or_null("%HeroNameLabel") as Label
	_stat_points_label = get_node_or_null("%StatPointsLabel") as Label
	_time_label = get_node_or_null("%TimeLabel") as Label
	_gold_label = get_node_or_null("%GoldLabel") as Label
	_premium_label = get_node_or_null("%PremiumLabel") as Label
	var sec_hdr: Label = get_node_or_null("%SectionsHeader") as Label
	var sys_hdr: Label = get_node_or_null("%SystemHeader") as Label
	var sections_grid: GridContainer = get_node_or_null("%SectionsGrid") as GridContainer
	var sys_grid: GridContainer = get_node_or_null("%SystemGrid") as GridContainer
	if _outside_catcher == null or _slide_container == null or sections_grid == null or sys_grid == null:
		return false

	_outside_catcher.gui_input.connect(_on_outside_gui_input)
	# У редакторі DrawerSlideRoot відкритий для зручного перегляду; при старті гри ховаємо за правий край
	_slide_container.offset_left = 0.0
	_slide_container.offset_right = BACKDROP_TOTAL_WIDTH

	if sec_hdr != null:
		_reg_lbl(sec_hdr, "SM_SEC_SECTIONS")
	if sys_hdr != null:
		_reg_lbl(sys_hdr, "SM_SEC_SYSTEM")

	if sections_grid.get_child_count() == 0:
		sections_grid.add_child(_create_compact_tile("SM_INVENTORY", "SM_INV_SUB", "I", ICON_BAG, false, func() -> void: inventory_requested.emit())["button"] as Button)
		sections_grid.add_child(_create_compact_tile("SM_EQUIP_TITLE", "SM_EQUIP_SUB", "", ICON_CHARACTER, false, func() -> void: character_requested.emit())["button"] as Button)
		sections_grid.add_child(_create_compact_tile("SM_CODEX", "SM_CODEX_SUB", "K", ICON_CODEX, false, func() -> void: codex_requested.emit())["button"] as Button)
		sections_grid.add_child(_create_compact_tile("SM_QUESTS_TITLE", "UI_COMING_SOON", "", ICON_QUEST, false, func() -> void: coming_soon_requested.emit("SM_QUESTS_TITLE"))["button"] as Button)
		sections_grid.add_child(_create_compact_tile("SM_SKILLS_TITLE", "UI_COMING_SOON", "", ICON_SKILLS, false, func() -> void: coming_soon_requested.emit("SM_SKILLS_TITLE"))["button"] as Button)
		sections_grid.add_child(_create_compact_tile("SM_DAILY_TITLE", "UI_COMING_SOON", "", ICON_DAILY, false, func() -> void: coming_soon_requested.emit("SM_DAILY_TITLE"))["button"] as Button)

	if sys_grid.get_child_count() == 0:
		sys_grid.add_child(_create_compact_tile("SM_SETTINGS_TITLE", "SM_SETTINGS_SUB", "", ICON_SETTINGS, false, func() -> void: settings_requested.emit())["button"] as Button)
		var save_tile: Dictionary = _create_compact_tile("SM_SAVE_TITLE", "SM_SAVE_SUB", "", ICON_SAVE, false, func() -> void: save_game_requested.emit())
		sys_grid.add_child(save_tile["button"] as Button)
		_save_tile_sub_label = save_tile["subtitle"] as Label
		sys_grid.add_child(_create_compact_tile("SM_HOME_TITLE", "SM_HOME_SUB", "", ICON_HOME, false, func() -> void: main_menu_requested.emit())["button"] as Button)
		if OS.get_name() != "iOS":
			sys_grid.add_child(_create_compact_tile("SM_EXIT_TITLE", "SM_EXIT_SUB", "", ICON_EXIT, true, func() -> void: exit_game_requested.emit())["button"] as Button)

	var btn_close: Button = get_node_or_null("%BtnCloseRail") as Button
	if btn_close != null:
		btn_close.pressed.connect(func() -> void: close_menu())
		_reg_tip(btn_close, "SM_CLOSE_TIP")
	var btn_r_set: Button = get_node_or_null("%BtnRailSettings") as Button
	if btn_r_set != null:
		btn_r_set.pressed.connect(func() -> void: settings_requested.emit())
		_reg_tip(btn_r_set, "SM_SETTINGS_TITLE")
	var btn_r_save: Button = get_node_or_null("%BtnRailSave") as Button
	if btn_r_save != null:
		btn_r_save.pressed.connect(func() -> void: save_game_requested.emit())
		_reg_tip(btn_r_save, "SM_SAVE_TITLE")
	var btn_r_home: Button = get_node_or_null("%BtnRailHome") as Button
	if btn_r_home != null:
		btn_r_home.pressed.connect(func() -> void: main_menu_requested.emit())
		_reg_tip(btn_r_home, "SM_HOME_TITLE")
	var btn_r_exit: Button = get_node_or_null("%BtnRailExit") as Button
	if btn_r_exit != null:
		if OS.get_name() == "iOS":
			btn_r_exit.hide()
		else:
			btn_r_exit.pressed.connect(func() -> void: exit_game_requested.emit())
			_reg_tip(btn_r_exit, "SM_EXIT_TITLE")
	return true

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _on_language_changed(_locale: String) -> void:
	apply_localization()
	if _last_player != null and is_instance_valid(_last_player):
		refresh_from_player(_last_player)
	else:
		refresh_clock()

func _init_tile_styles() -> void:
	_tile_style_normal = _make_tile_style(TEX_BTN_SQ_NORMAL)
	_tile_style_hover = _make_tile_style(TEX_BTN_SQ_HOVER)
	_tile_style_pressed = _make_tile_style(TEX_BTN_SQ_ACTIVE)
	_tile_style_danger_hover = _make_tile_style(TEX_BTN_SQ_DANGER)

func _make_tile_style(tex_path: String) -> StyleBoxTexture:
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(tex_path):
		st.texture = load(tex_path) as Texture2D
	st.texture_margin_left = 12.0
	st.texture_margin_right = 12.0
	st.texture_margin_top = 10.0
	st.texture_margin_bottom = 10.0
	st.content_margin_left = 8.0
	st.content_margin_right = 8.0
	st.content_margin_top = 6.0
	st.content_margin_bottom = 6.0
	return st

func _make_subpanel_style() -> StyleBoxTexture:
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(TEX_SUBPANEL):
		st.texture = load(TEX_SUBPANEL) as Texture2D
	st.texture_margin_left = 14.0
	st.texture_margin_right = 14.0
	st.texture_margin_top = 12.0
	st.texture_margin_bottom = 12.0
	st.content_margin_left = 14.0
	st.content_margin_right = 14.0
	st.content_margin_top = 12.0
	st.content_margin_bottom = 12.0
	return st

## Створює плавний горизонтальний градієнт від повної прозорості ліворуч до глибокої туші праворуч
func _create_fade_gradient_texture() -> GradientTexture2D:
	var grad: Gradient = Gradient.new()
	grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	grad.offsets = PackedFloat32Array([0.0, 0.18, 0.36, 0.54, 1.0])
	grad.colors = PackedColorArray([
		Color(UIPalette.INK_DEEP, 0.0),
		Color(UIPalette.INK_DEEP, 0.24),
		Color(UIPalette.INK_DEEP, 0.72),
		Color(UIPalette.INK_DEEP, 0.92),
		Color(UIPalette.INK_DEEP, 0.97)
	])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 512
	tex.height = 4
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.0, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex

func _reg_lbl(lbl: Label, loc_key: String) -> void:
	_localized_labels.append({"node": lbl, "key": loc_key})

func _reg_tip(ctrl: Control, loc_key: String) -> void:
	_localized_tooltips.append({"node": ctrl, "key": loc_key})

## Миттєве оновлення всіх написів і підказок бокового меню
func apply_localization() -> void:
	for item: Dictionary in _localized_labels:
		var lbl: Label = item["node"] as Label
		if lbl != null and is_instance_valid(lbl):
			lbl.text = LocalizationManager.t(str(item["key"]))
	for item: Dictionary in _localized_tooltips:
		var ctrl: Control = item["node"] as Control
		if ctrl != null and is_instance_valid(ctrl):
			ctrl.tooltip_text = LocalizationManager.t(str(item["key"]))

func _build_ui() -> void:
	# Прозорий перехоплювач кліків поза боковим меню: закриває меню і блокує випадковий удар мечем
	_outside_catcher = Control.new()
	_outside_catcher.name = "OutsideClickCatcher"
	_outside_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_outside_catcher.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outside_catcher.gui_input.connect(_on_outside_gui_input)
	add_child(_outside_catcher)

	# Контейнер на всю висоту екрана, притиснутий впритул до правого, верхнього та нижнього країв
	_slide_container = Control.new()
	_slide_container.name = "DrawerSlideRoot"
	_slide_container.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_slide_container.anchor_left = 1.0
	_slide_container.anchor_right = 1.0
	_slide_container.anchor_top = 0.0
	_slide_container.anchor_bottom = 1.0
	_slide_container.offset_left = 0.0
	_slide_container.offset_right = BACKDROP_TOTAL_WIDTH
	_slide_container.offset_top = 0.0
	_slide_container.offset_bottom = 0.0
	_slide_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_slide_container)

	# 1. Плавний тушевий градієнт, що розчиняється у прозорість ліворуч
	var fade_bg: TextureRect = TextureRect.new()
	fade_bg.name = "FadeBackdrop"
	fade_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_bg.texture = _create_fade_gradient_texture()
	fade_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade_bg.stretch_mode = TextureRect.STRETCH_SCALE
	fade_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slide_container.add_child(fade_bg)

	# 2. Інтерактивна зона меню
	var content_hbox: HBoxContainer = HBoxContainer.new()
	content_hbox.name = "DrawerContentLayout"
	content_hbox.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	content_hbox.anchor_left = 1.0
	content_hbox.anchor_right = 1.0
	content_hbox.anchor_top = 0.0
	content_hbox.anchor_bottom = 1.0
	content_hbox.offset_left = -INTERACTIVE_WIDTH
	content_hbox.offset_right = 0.0
	content_hbox.offset_top = 0.0
	content_hbox.offset_bottom = 0.0
	content_hbox.add_theme_constant_override("separation", 0)
	content_hbox.mouse_filter = Control.MOUSE_FILTER_STOP
	_slide_container.add_child(content_hbox)

	# --- ОСНОВНА КОЛОНКА МЕНЮ ---
	var main_margin: MarginContainer = MarginContainer.new()
	main_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_margin.add_theme_constant_override("margin_left", 16)
	main_margin.add_theme_constant_override("margin_right", 14)
	main_margin.add_theme_constant_override("margin_top", 16)
	main_margin.add_theme_constant_override("margin_bottom", 18)
	main_margin.mouse_filter = Control.MOUSE_FILTER_STOP
	content_hbox.add_child(main_margin)

	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 14)
	main_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.mouse_filter = Control.MOUSE_FILTER_STOP
	main_margin.add_child(main_vbox)

	# 2А. КАРТКА ГЕРОЯ (відкриває бокове меню без дублювання верхніх кнопок)
	var profile_panel: PanelContainer = PanelContainer.new()
	profile_panel.add_theme_stylebox_override("panel", _make_subpanel_style())
	profile_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	main_vbox.add_child(profile_panel)

	var profile_hbox: HBoxContainer = HBoxContainer.new()
	profile_hbox.add_theme_constant_override("separation", 14)
	profile_panel.add_child(profile_hbox)

	var diamond_box: Control = Control.new()
	diamond_box.custom_minimum_size = Vector2(54.0, 54.0)
	diamond_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	diamond_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	profile_hbox.add_child(diamond_box)

	if ResourceLoader.exists(TEX_LEVEL_DIAMOND):
		var diamond_tex: TextureRect = TextureRect.new()
		diamond_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		diamond_tex.texture = load(TEX_LEVEL_DIAMOND) as Texture2D
		diamond_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		diamond_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		diamond_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		diamond_box.add_child(diamond_tex)

	_level_label = Label.new()
	_level_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_level_label.offset_top = -3.0
	_level_label.offset_bottom = -1.0
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_level_label.text = "1"
	_level_label.add_theme_font_size_override("font_size", 20)
	_level_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	_level_label.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
	_level_label.add_theme_constant_override("outline_size", 3)
	_level_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diamond_box.add_child(_level_label)

	var profile_info: VBoxContainer = VBoxContainer.new()
	profile_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	profile_info.add_theme_constant_override("separation", 4)
	profile_hbox.add_child(profile_info)

	var name_row: HBoxContainer = HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	profile_info.add_child(name_row)

	_hero_name_label = Label.new()
	_hero_name_label.text = LocalizationManager.t("HUD_HERO_DEFAULT")
	_hero_name_label.add_theme_font_size_override("font_size", 18)
	_hero_name_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	name_row.add_child(_hero_name_label)

	_stat_points_label = Label.new()
	_stat_points_label.text = ""
	_stat_points_label.visible = false
	_stat_points_label.add_theme_font_size_override("font_size", 15)
	_stat_points_label.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE)
	name_row.add_child(_stat_points_label)

	_time_label = Label.new()
	_time_label.add_theme_font_size_override("font_size", 14)
	_time_label.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	profile_info.add_child(_time_label)

	var currency_row: HBoxContainer = HBoxContainer.new()
	currency_row.add_theme_constant_override("separation", 16)
	profile_info.add_child(currency_row)

	_gold_label = _add_currency_badge(currency_row, ICON_GOLD, "0", UIPalette.CURRENCY_GOLD)
	_premium_label = _add_currency_badge(currency_row, ICON_PREMIUM, "0", UIPalette.CURRENCY_PREM)

	# 2В. СЕКЦІЯ: РОЗДІЛИ ГРИ
	main_vbox.add_child(_make_section_header("SM_SEC_SECTIONS"))

	var sections_grid: GridContainer = GridContainer.new()
	sections_grid.columns = 2
	sections_grid.add_theme_constant_override("h_separation", 8)
	sections_grid.add_theme_constant_override("v_separation", 8)
	main_vbox.add_child(sections_grid)

	var inv_row_tile: Dictionary = _create_compact_tile("SM_INVENTORY", "SM_INV_SUB", "I", ICON_BAG, false, func() -> void: inventory_requested.emit())
	sections_grid.add_child(inv_row_tile["button"] as Button)

	var char_row_tile: Dictionary = _create_compact_tile("SM_EQUIP_TITLE", "SM_EQUIP_SUB", "", ICON_CHARACTER, false, func() -> void: character_requested.emit())
	sections_grid.add_child(char_row_tile["button"] as Button)

	var codex_row_tile: Dictionary = _create_compact_tile("SM_CODEX", "SM_CODEX_SUB", "K", ICON_CODEX, false, func() -> void: codex_requested.emit())
	sections_grid.add_child(codex_row_tile["button"] as Button)

	var quests_row_tile: Dictionary = _create_compact_tile("SM_QUESTS_TITLE", "UI_COMING_SOON", "", ICON_QUEST, false, func() -> void: coming_soon_requested.emit("SM_QUESTS_TITLE"))
	sections_grid.add_child(quests_row_tile["button"] as Button)

	var skills_row_tile: Dictionary = _create_compact_tile("SM_SKILLS_TITLE", "UI_COMING_SOON", "", ICON_SKILLS, false, func() -> void: coming_soon_requested.emit("SM_SKILLS_TITLE"))
	sections_grid.add_child(skills_row_tile["button"] as Button)

	var daily_row_tile: Dictionary = _create_compact_tile("SM_DAILY_TITLE", "UI_COMING_SOON", "", ICON_DAILY, false, func() -> void: coming_soon_requested.emit("SM_DAILY_TITLE"))
	sections_grid.add_child(daily_row_tile["button"] as Button)

	# 2Г. СЕКЦІЯ: СИСТЕМА
	main_vbox.add_child(_make_section_header("SM_SEC_SYSTEM"))

	var sys_grid: GridContainer = GridContainer.new()
	sys_grid.columns = 2
	sys_grid.add_theme_constant_override("h_separation", 8)
	sys_grid.add_theme_constant_override("v_separation", 8)
	main_vbox.add_child(sys_grid)

	var settings_tile: Dictionary = _create_compact_tile("SM_SETTINGS_TITLE", "SM_SETTINGS_SUB", "", ICON_SETTINGS, false, func() -> void: settings_requested.emit())
	sys_grid.add_child(settings_tile["button"] as Button)

	var save_tile: Dictionary = _create_compact_tile("SM_SAVE_TITLE", "SM_SAVE_SUB", "", ICON_SAVE, false, func() -> void: save_game_requested.emit())
	sys_grid.add_child(save_tile["button"] as Button)
	_save_tile_sub_label = save_tile["subtitle"] as Label

	var home_tile: Dictionary = _create_compact_tile("SM_HOME_TITLE", "SM_HOME_SUB", "", ICON_HOME, false, func() -> void: main_menu_requested.emit())
	sys_grid.add_child(home_tile["button"] as Button)

	if OS.get_name() != "iOS":
		var exit_tile: Dictionary = _create_compact_tile("SM_EXIT_TITLE", "SM_EXIT_SUB", "", ICON_EXIT, true, func() -> void: exit_game_requested.emit())
		sys_grid.add_child(exit_tile["button"] as Button)

	var bottom_spacer: Control = Control.new()
	bottom_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vbox.add_child(bottom_spacer)

	# --- ВУЗЬКА ПРАВА ПАНЕЛЬ ШВИДКИХ ІКОНОК ---
	var right_rail: Control = Control.new()
	right_rail.name = "RightUtilityRail"
	right_rail.custom_minimum_size = Vector2(RIGHT_RAIL_WIDTH, 0.0)
	right_rail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_rail.mouse_filter = Control.MOUSE_FILTER_STOP
	content_hbox.add_child(right_rail)

	var rail_bg: ColorRect = ColorRect.new()
	rail_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rail_bg.color = Color(0.03, 0.028, 0.026, 0.42)
	rail_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_rail.add_child(rail_bg)

	var rail_margin: MarginContainer = MarginContainer.new()
	rail_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rail_margin.add_theme_constant_override("margin_top", 16)
	rail_margin.add_theme_constant_override("margin_bottom", 18)
	rail_margin.add_theme_constant_override("margin_left", 6)
	rail_margin.add_theme_constant_override("margin_right", 6)
	rail_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_rail.add_child(rail_margin)

	var rail_vbox: VBoxContainer = VBoxContainer.new()
	rail_vbox.add_theme_constant_override("separation", 12)
	rail_vbox.alignment = BoxContainer.ALIGNMENT_BEGIN
	rail_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rail_margin.add_child(rail_vbox)

	var btn_close: Button = UIPalette.create_close_button(28.0, "")
	btn_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_close.pressed.connect(func() -> void: close_menu())
	_reg_tip(btn_close, "SM_CLOSE_TIP")
	rail_vbox.add_child(btn_close)

	var rail_spacer: Control = Control.new()
	rail_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rail_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rail_vbox.add_child(rail_spacer)

	rail_vbox.add_child(_create_rail_icon_button(ICON_SETTINGS, "SM_SETTINGS_TITLE", false, func() -> void: settings_requested.emit()))
	rail_vbox.add_child(_create_rail_icon_button(ICON_SAVE, "SM_SAVE_TITLE", false, func() -> void: save_game_requested.emit()))
	rail_vbox.add_child(_create_rail_icon_button(ICON_HOME, "SM_HOME_TITLE", false, func() -> void: main_menu_requested.emit()))
	if OS.get_name() != "iOS":
		rail_vbox.add_child(_create_rail_icon_button(ICON_EXIT, "SM_EXIT_TITLE", true, func() -> void: exit_game_requested.emit()))

func _make_section_header(loc_key: String) -> Label:
	var lbl: Label = Label.new()
	UIPalette.style_section_title(lbl)
	_reg_lbl(lbl, loc_key)
	return lbl

func _add_currency_badge(parent: HBoxContainer, icon_path: String, initial_text: String, text_color: Color) -> Label:
	var box: HBoxContainer = HBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)

	if ResourceLoader.exists(icon_path):
		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(18.0, 18.0)
		icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon_rect.texture = load(icon_path) as Texture2D
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(icon_rect)

	var lbl: Label = Label.new()
	lbl.text = initial_text
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", text_color)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(lbl)
	return lbl

func _create_compact_tile(
	title_key: String,
	subtitle_key: String,
	hotkey: String,
	icon_path: String,
	is_danger: bool,
	on_pressed: Callable
) -> Dictionary:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(0.0, 58.0)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.add_theme_stylebox_override("normal", _tile_style_normal)
	btn.add_theme_stylebox_override("hover", _tile_style_danger_hover if is_danger else _tile_style_hover)
	btn.add_theme_stylebox_override("pressed", _tile_style_pressed)
	btn.add_theme_stylebox_override("focus", _tile_style_danger_hover if is_danger else _tile_style_hover)
	btn.pressed.connect(on_pressed)

	if not hotkey.is_empty():
		var hk_lbl: Label = Label.new()
		hk_lbl.text = hotkey
		hk_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		hk_lbl.anchor_left = 1.0
		hk_lbl.anchor_right = 1.0
		hk_lbl.offset_left = -28.0
		hk_lbl.offset_right = -7.0
		hk_lbl.offset_top = 4.0
		hk_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hk_lbl.add_theme_font_size_override("font_size", 12)
		hk_lbl.set_meta("ignore_text_scale", true)
		hk_lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
		hk_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(hk_lbl)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_bottom", 5)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(margin)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(hbox)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(26.0, 26.0)
	icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(icon_path):
		icon_rect.texture = load(icon_path) as Texture2D
	if is_danger:
		icon_rect.modulate = Color(0.96, 0.72, 0.68)
	hbox.add_child(icon_rect)

	var text_col: VBoxContainer = VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_col.add_theme_constant_override("separation", 0)
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(text_col)

	var title_lbl: Label = Label.new()
	title_lbl.clip_text = true
	title_lbl.add_theme_font_size_override("font_size", 16)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.74, 0.68) if is_danger else UIPalette.TEXT_PRIMARY)
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reg_lbl(title_lbl, title_key)
	text_col.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.clip_text = true
	sub_lbl.add_theme_font_size_override("font_size", 13)
	sub_lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reg_lbl(sub_lbl, subtitle_key)
	text_col.add_child(sub_lbl)

	return {
		"button": btn,
		"subtitle": sub_lbl
	}

func _create_rail_icon_button(icon_path: String, tooltip_key: String, is_danger: bool, on_pressed: Callable) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(38.0, 38.0)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.expand_icon = true
	_reg_tip(btn, tooltip_key)
	if ResourceLoader.exists(icon_path):
		btn.icon = load(icon_path) as Texture2D

	var empty_st: StyleBoxEmpty = StyleBoxEmpty.new()
	empty_st.content_margin_left = 7.0
	empty_st.content_margin_right = 7.0
	empty_st.content_margin_top = 7.0
	empty_st.content_margin_bottom = 7.0
	btn.add_theme_stylebox_override("normal", empty_st)
	btn.add_theme_stylebox_override("hover", empty_st)
	btn.add_theme_stylebox_override("pressed", empty_st)
	btn.add_theme_stylebox_override("focus", empty_st)

	btn.add_theme_color_override("icon_normal_color", Color(0.84, 0.80, 0.73, 0.82))
	btn.add_theme_color_override("icon_hover_color", Color(1.0, 0.56, 0.50, 1.0) if is_danger else Color(1.22, 1.14, 0.96, 1.0))
	btn.add_theme_color_override("icon_pressed_color", Color(0.76, 0.70, 0.58, 0.95))
	btn.pressed.connect(on_pressed)
	return btn

func _on_outside_gui_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
			if _outside_catcher != null:
				_outside_catcher.accept_event()
			close_menu()

func is_menu_open() -> bool:
	return _is_open

func open_menu(player: Player) -> void:
	_last_player = player
	if _is_open:
		refresh_from_player(player)
		return
	_is_open = true
	if _outside_catcher != null:
		_outside_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	apply_localization()
	refresh_from_player(player)
	visible = true

	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()

	_slide_container.offset_left = 0.0
	_slide_container.offset_right = BACKDROP_TOTAL_WIDTH
	_slide_container.modulate.a = 0.0

	_slide_tween = create_tween()
	_slide_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_slide_tween.set_parallel(true)
	_slide_tween.tween_property(_slide_container, "offset_left", -BACKDROP_TOTAL_WIDTH, SLIDE_IN_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slide_tween.tween_property(_slide_container, "offset_right", 0.0, SLIDE_IN_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slide_tween.tween_property(_slide_container, "modulate:a", 1.0, SLIDE_IN_DURATION * 0.85)

func close_menu(immediate: bool = false) -> void:
	if not _is_open and not visible:
		return
	_is_open = false
	if _outside_catcher != null:
		_outside_catcher.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()

	if immediate:
		visible = false
		if _slide_container != null:
			_slide_container.offset_left = 0.0
			_slide_container.offset_right = BACKDROP_TOTAL_WIDTH
			_slide_container.modulate.a = 1.0
		closed.emit()
		return

	_slide_tween = create_tween()
	_slide_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_slide_tween.set_parallel(true)
	_slide_tween.tween_property(_slide_container, "offset_left", 0.0, SLIDE_OUT_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_slide_tween.tween_property(_slide_container, "offset_right", BACKDROP_TOTAL_WIDTH, SLIDE_OUT_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_slide_tween.tween_property(_slide_container, "modulate:a", 0.0, SLIDE_OUT_DURATION)
	_slide_tween.chain().tween_callback(func() -> void:
		if not _is_open:
			visible = false
			closed.emit()
	)

func show_save_feedback() -> void:
	if _save_tile_sub_label == null:
		return
	_save_tile_sub_label.text = LocalizationManager.t("SM_SAVED_OK")
	_save_tile_sub_label.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE)
	var feedback_tween: Tween = create_tween()
	feedback_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	feedback_tween.tween_interval(1.6)
	feedback_tween.tween_callback(func() -> void:
		if is_instance_valid(_save_tile_sub_label):
			_save_tile_sub_label.text = LocalizationManager.t("SM_SAVE_SUB")
			_save_tile_sub_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	)

func refresh_from_player(player: Player) -> void:
	_last_player = player
	refresh_clock()

	if player == null or not is_instance_valid(player):
		return

	var lvl: int = player.experience.current_level if player.experience != null else 1
	var free_pts: int = player.experience.unspent_stat_points if player.experience != null else 0
	if _level_label != null:
		_level_label.text = str(lvl)
	if _hero_name_label != null:
		var is_default_name: bool = player.hero_name.is_empty() or player.hero_name == "Герой"
		_hero_name_label.text = LocalizationManager.t("HUD_HERO_DEFAULT") if is_default_name else player.hero_name
	if _stat_points_label != null:
		_stat_points_label.visible = free_pts > 0
		if free_pts > 0:
			_stat_points_label.text = "(+%d)" % free_pts

	if _gold_label != null:
		_gold_label.text = InventoryWindow.format_number(player.gold)
	if _premium_label != null:
		_premium_label.text = InventoryWindow.format_number(player.premium_currency)

func refresh_clock() -> void:
	if _time_label == null:
		return
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		_time_label.text = "%s (%s)" % [tm.get_formatted_time(), tm.get_phase_name_uk()]
