extends PanelContainer
class_name InventoryWindow

## Сигнали взаємодії з інвентарем (кліки, перетягування, сортування, видалення, перемикання панелі гравця)
signal slot_selected(inventory_index: int)
signal slot_quick_action_requested(inventory_index: int)
signal item_swap_requested(from_index: int, to_index: int)
signal unequip_drop_requested(equip_slot_type: int)
signal sort_requested(sort_mode: int, descending: bool)
signal toggle_character_panel_requested
signal delete_items_requested(indices: Array[int])
signal close_requested

const SCENE_PATH: String = "res://ui/inventory_window.tscn"
const SLOT_SCENE_PATH: String = "res://ui/inventory_slot.tscn"
const ICON_SORT_DESC_PATH: String = "res://ui/sprites/icons/icon_sort_desc.svg"
const ICON_SORT_ASC_PATH: String = "res://ui/sprites/icons/icon_sort_asc.svg"
const ICON_HELMET_FLAT_PATH: String = "res://ui/sprites/icons/icon_helmet_flat.png"
const ICON_CHEVRON_LEFT_PATH: String = "res://ui/sprites/icons/icon_chevron_left_flat.png"
const ICON_CHEVRON_RIGHT_PATH: String = "res://ui/sprites/icons/icon_chevron_right_flat.png"
const ICON_GOLD_PATH: String = "res://ui/sprites/icons/icon_coin_gold.png"
const ICON_PREMIUM_PATH: String = "res://ui/sprites/icons/icon_gem_gold.png"
const ICON_TRASH_PATH: String = "res://ui/sprites/icons/icon_trash_gold.png"
const TEX_TAB_ACTIVE: String = "res://ui/sprites/tab_ink_active.png"
const TEX_TAB_INACTIVE: String = "res://ui/sprites/tab_ink_inactive.png"
const TEX_BTN_SQ_NORMAL: String = "res://ui/sprites/btn_ink_sq_normal.png"
const TEX_BTN_SQ_HOVER: String = "res://ui/sprites/btn_ink_sq_hover.png"
const TEX_BTN_SQ_ACTIVE: String = "res://ui/sprites/btn_ink_sq_active.png"
const TEX_BTN_SQ_DANGER: String = "res://ui/sprites/btn_ink_sq_danger.png"
const TEX_SUBPANEL: String = "res://ui/sprites/subpanel_ink.png"
const GRID_COLUMNS: int = 8

# Фільтри категорій: "Усі" (текст) + 5 іконкових категорій без тексту
const FILTER_DEFINITIONS: Array[Dictionary] = [
	{"id": "all",        "text_key": "UI_ALL", "icon": "",                                              "tip_key": "INV_FILTER_ALL_TIP"},
	{"id": "weapon",     "text_key": "",       "icon": "res://ui/sprites/icons/cat_weapon_flat.png",     "tip_key": "INV_FILTER_WEAPON_TIP"},
	{"id": "armor",      "text_key": "",       "icon": "res://ui/sprites/icons/cat_armor_flat.png",      "tip_key": "INV_FILTER_ARMOR_TIP"},
	{"id": "accessory",  "text_key": "",       "icon": "res://ui/sprites/icons/cat_accessory_flat.png",  "tip_key": "INV_FILTER_ACC_TIP"},
	{"id": "consumable", "text_key": "",       "icon": "res://ui/sprites/icons/cat_consumable_flat.png", "tip_key": "INV_FILTER_CON_TIP"},
	{"id": "resource",   "text_key": "",       "icon": "res://ui/sprites/icons/cat_resource_flat.png",   "tip_key": "INV_FILTER_RES_TIP"}
]

const SORT_OPTION_KEYS: Array[String] = [
	"INV_SORT_RARITY",
	"INV_SORT_TYPE",
	"INV_SORT_NAME",
	"INV_SORT_PRICE",
	"INV_SORT_QTY"
]

var _slot_scene: PackedScene = null
var _active_filter: String = "all"
var _search_query: String = ""
var _selected_inventory_index: int = -1
var _character_panel_open: bool = true
var _sort_descending: bool = true
var _trash_mode: bool = false
var _marked_for_delete: Array[int] = []
var _last_player_ref: Player = null

var _sort_icon_desc: Texture2D = null
var _sort_icon_asc: Texture2D = null
var _arrow_icon_left: Texture2D = null
var _arrow_icon_right: Texture2D = null
var _btn_toggle_char: Button = null
var _char_toggle_row: HBoxContainer = null
var _char_tab_helmet_rect: TextureRect = null
var _char_tab_arrow_rect: TextureRect = null
var _title_label: Label = null
var _capacity_label: Label = null
var _filter_buttons: Dictionary = {}
var _search_edit: LineEdit = null
var _sort_option: OptionButton = null
var _btn_sort_dir: Button = null
var _grid: GridContainer = null
var _slots: Array[InventorySlotUI] = []

# Панель масового видалення та футер валют і кошика
var _trash_bar: PanelContainer = null
var _trash_count_label: Label = null
var _btn_trash_confirm: Button = null
var _btn_trash_cancel: Button = null
var _gold_box: HBoxContainer = null
var _gold_label: Label = null
var _prem_box: HBoxContainer = null
var _premium_label: Label = null
var _btn_trash: TrashDropButton = null
var _btn_corner_close: Button = null

## Створює екземпляр вікна зі сцени .tscn (із резервом на програмне створення)
static func instantiate_scene() -> InventoryWindow:
	if ResourceLoader.exists(SCENE_PATH):
		var packed: PackedScene = load(SCENE_PATH) as PackedScene
		if packed != null:
			return packed.instantiate() as InventoryWindow
	return InventoryWindow.new()

func _ready() -> void:
	name = "InventoryWindow"
	mouse_filter = Control.MOUSE_FILTER_STOP
	if ResourceLoader.exists(SLOT_SCENE_PATH):
		_slot_scene = load(SLOT_SCENE_PATH) as PackedScene
	if ResourceLoader.exists(ICON_SORT_DESC_PATH):
		_sort_icon_desc = load(ICON_SORT_DESC_PATH) as Texture2D
	if ResourceLoader.exists(ICON_SORT_ASC_PATH):
		_sort_icon_asc = load(ICON_SORT_ASC_PATH) as Texture2D
	if ResourceLoader.exists(ICON_CHEVRON_LEFT_PATH):
		_arrow_icon_left = load(ICON_CHEVRON_LEFT_PATH) as Texture2D
	if ResourceLoader.exists(ICON_CHEVRON_RIGHT_PATH):
		_arrow_icon_right = load(ICON_CHEVRON_RIGHT_PATH) as Texture2D
	if not _bind_scene_nodes():
		_build_layout()
	apply_localization()
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)

func _bind_scene_nodes() -> bool:
	_btn_toggle_char = get_node_or_null("%BtnToggleCharacter") as Button
	_char_toggle_row = get_node_or_null("%CharToggleRow") as HBoxContainer
	_char_tab_helmet_rect = get_node_or_null("%HelmetRect") as TextureRect
	_char_tab_arrow_rect = get_node_or_null("%ArrowRect") as TextureRect
	_title_label = get_node_or_null("%TitleLabel") as Label
	_capacity_label = get_node_or_null("%CapacityLabel") as Label
	_search_edit = get_node_or_null("%SearchEdit") as LineEdit
	_sort_option = get_node_or_null("%SortOption") as OptionButton
	_btn_sort_dir = get_node_or_null("%BtnSortDir") as Button
	_grid = get_node_or_null("%ItemsGrid") as GridContainer
	_trash_bar = get_node_or_null("%TrashBar") as PanelContainer
	_trash_count_label = get_node_or_null("%TrashCountLabel") as Label
	_btn_trash_confirm = get_node_or_null("%BtnTrashConfirm") as Button
	_btn_trash_cancel = get_node_or_null("%BtnTrashCancel") as Button
	_gold_box = get_node_or_null("%GoldBox") as HBoxContainer
	_gold_label = get_node_or_null("%GoldLabel") as Label
	_prem_box = get_node_or_null("%PremBox") as HBoxContainer
	_premium_label = get_node_or_null("%PremiumLabel") as Label
	_btn_trash = get_node_or_null("%BtnTrash") as TrashDropButton
	_btn_corner_close = get_node_or_null("%BtnCornerClose") as Button
	if _title_label == null or _grid == null or _search_edit == null or _sort_option == null:
		return false

	if _btn_toggle_char != null:
		_btn_toggle_char.pressed.connect(func() -> void: toggle_character_panel_requested.emit())
		_btn_toggle_char.mouse_entered.connect(func() -> void: _update_char_toggle_tint(true, false))
		_btn_toggle_char.mouse_exited.connect(func() -> void: _update_char_toggle_tint(false, false))
		_btn_toggle_char.button_down.connect(func() -> void: _update_char_toggle_tint(true, true))
		_btn_toggle_char.button_up.connect(func() -> void: _update_char_toggle_tint(_btn_toggle_char.is_hovered(), false))

	_filter_buttons.clear()
	for f_def: Dictionary in FILTER_DEFINITIONS:
		var f_id: String = str(f_def["id"])
		var btn: Button = get_node_or_null("%Filter_" + f_id) as Button
		if btn != null:
			btn.pressed.connect(_on_filter_pressed.bind(f_id))
			_filter_buttons[f_id] = btn
	_refresh_filter_styles()

	_search_edit.text_changed.connect(_on_search_changed)
	_sort_option.item_selected.connect(_on_sort_selected)
	if _btn_sort_dir != null:
		_btn_sort_dir.pressed.connect(_on_sort_direction_pressed)
	if _btn_trash_confirm != null:
		_btn_trash_confirm.pressed.connect(_on_trash_confirm_pressed)
	if _btn_trash_cancel != null:
		_btn_trash_cancel.pressed.connect(clear_trash_selection)
	if _btn_trash != null:
		_btn_trash.pressed.connect(_on_trash_button_pressed)
		_btn_trash.item_dropped_on_trash.connect(_on_item_dropped_on_trash)
	if _btn_corner_close != null:
		_btn_corner_close.pressed.connect(func() -> void: close_requested.emit())

	set_character_panel_open(_character_panel_open)
	_refresh_sort_dir_button()
	_refresh_trash_button_style()
	return true

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _on_language_changed(_locale: String) -> void:
	apply_localization()
	if _last_player_ref != null and is_instance_valid(_last_player_ref):
		refresh_from_player(_last_player_ref, _selected_inventory_index)

func apply_localization() -> void:
	if _title_label != null:
		_title_label.text = LocalizationManager.t("INV_TITLE")
	if _capacity_label != null:
		_capacity_label.tooltip_text = LocalizationManager.t("INV_CAP_TIP")
	for f_def: Dictionary in FILTER_DEFINITIONS:
		var f_id: String = str(f_def["id"])
		var btn: Button = _filter_buttons.get(f_id) as Button
		if btn != null:
			var t_key: String = str(f_def["text_key"])
			btn.text = LocalizationManager.t(t_key) if not t_key.is_empty() else ""
			btn.tooltip_text = LocalizationManager.t(str(f_def["tip_key"]))
	if _search_edit != null:
		_search_edit.placeholder_text = LocalizationManager.t("INV_SEARCH_PLACEHOLDER")
	if _sort_option != null:
		for i: int in range(mini(_sort_option.item_count, SORT_OPTION_KEYS.size())):
			_sort_option.set_item_text(i, LocalizationManager.t(SORT_OPTION_KEYS[i]))
	if _btn_trash_cancel != null:
		_btn_trash_cancel.text = LocalizationManager.t("UI_CANCEL")
	if _gold_box != null:
		_gold_box.tooltip_text = LocalizationManager.t("INV_GOLD_TIP")
	if _prem_box != null:
		_prem_box.tooltip_text = LocalizationManager.t("INV_PREM_TIP")
	if _btn_trash != null:
		_btn_trash.tooltip_text = LocalizationManager.t("INV_TRASH_TIP")
	if _btn_corner_close != null:
		_btn_corner_close.tooltip_text = LocalizationManager.t("INV_CLOSE_TIP")
	set_character_panel_open(_character_panel_open)
	_refresh_sort_dir_button()
	_refresh_trash_button_style()

func _build_layout() -> void:
	# Фіксована ширина під 8 колонок (50px * 8 + відступи + постійний скролбар) для стикування з CharacterWindow
	custom_minimum_size = Vector2(520.0, 0.0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = false

	if String(ProjectSettings.get_setting("gui/theme/custom", "")).is_empty():
		var panel_style: StyleBoxFlat = StyleBoxFlat.new()
		panel_style.bg_color = Color(0.10, 0.105, 0.12, 0.96)
		panel_style.border_color = Color(0.824, 0.714, 0.506, 0.85)
		panel_style.set_border_width_all(2)
		panel_style.set_content_margin_all(18)
		add_theme_stylebox_override("panel", panel_style)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	# 1. Шапка: зліва безрамковий перемикач Гравця (◄ Шолом / Шолом ►), по центру заголовок, праворуч лічильник
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)

	if ResourceLoader.exists(ICON_CHEVRON_LEFT_PATH):
		_arrow_icon_left = load(ICON_CHEVRON_LEFT_PATH) as Texture2D
	if ResourceLoader.exists(ICON_CHEVRON_RIGHT_PATH):
		_arrow_icon_right = load(ICON_CHEVRON_RIGHT_PATH) as Texture2D

	_btn_toggle_char = Button.new()
	_btn_toggle_char.name = "BtnToggleCharacter"
	# Ширина 88 px дорівнює правому лічильнику, щоб слово «ІНВЕНТАР» стояло ідеально по центру
	_btn_toggle_char.custom_minimum_size = Vector2(88.0, 32.0)
	_btn_toggle_char.focus_mode = Control.FOCUS_NONE
	_btn_toggle_char.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty_st: StyleBoxEmpty = StyleBoxEmpty.new()
	_btn_toggle_char.add_theme_stylebox_override("normal", empty_st)
	_btn_toggle_char.add_theme_stylebox_override("hover", empty_st)
	_btn_toggle_char.add_theme_stylebox_override("pressed", empty_st)
	_btn_toggle_char.add_theme_stylebox_override("focus", empty_st)
	_btn_toggle_char.pressed.connect(func() -> void: toggle_character_panel_requested.emit())
	_btn_toggle_char.mouse_entered.connect(func() -> void: _update_char_toggle_tint(true, false))
	_btn_toggle_char.mouse_exited.connect(func() -> void: _update_char_toggle_tint(false, false))
	_btn_toggle_char.button_down.connect(func() -> void: _update_char_toggle_tint(true, true))
	_btn_toggle_char.button_up.connect(func() -> void: _update_char_toggle_tint(_btn_toggle_char.is_hovered(), false))
	header.add_child(_btn_toggle_char)

	_char_toggle_row = HBoxContainer.new()
	_char_toggle_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_char_toggle_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_char_toggle_row.add_theme_constant_override("separation", 5)
	_char_toggle_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_btn_toggle_char.add_child(_char_toggle_row)

	_char_tab_helmet_rect = TextureRect.new()
	_char_tab_helmet_rect.custom_minimum_size = Vector2(24.0, 24.0)
	_char_tab_helmet_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_char_tab_helmet_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_char_tab_helmet_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_char_tab_helmet_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(ICON_HELMET_FLAT_PATH):
		_char_tab_helmet_rect.texture = load(ICON_HELMET_FLAT_PATH) as Texture2D
	_char_toggle_row.add_child(_char_tab_helmet_rect)

	_char_tab_arrow_rect = TextureRect.new()
	_char_tab_arrow_rect.custom_minimum_size = Vector2(12.0, 16.0)
	_char_tab_arrow_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_char_tab_arrow_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_char_tab_arrow_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_char_tab_arrow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_char_toggle_row.add_child(_char_tab_arrow_rect)

	set_character_panel_open(_character_panel_open)

	_title_label = Label.new()
	_title_label.text = LocalizationManager.t("INV_TITLE")
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIPalette.style_window_title(_title_label)
	header.add_child(_title_label)

	_capacity_label = Label.new()
	_capacity_label.text = "0 / 32 / 80"
	_capacity_label.custom_minimum_size = Vector2(88.0, 0.0)
	_capacity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_capacity_label.add_theme_font_size_override("font_size", 14)
	_capacity_label.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	_capacity_label.tooltip_text = "Зайнято / Відкрито слотів / Максимум"
	header.add_child(_capacity_label)

	# Місце праворуч під кутовий хрестик закриття інвентарю, щоб лічильник слотів не накладався
	var close_spacer: Control = Control.new()
	close_spacer.custom_minimum_size = Vector2(24.0, 0.0)
	close_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(close_spacer)

	# 2. Іконкова панель фільтрів категорій (Усі + іконки без тексту)
	var filter_row: HBoxContainer = HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 4)
	vbox.add_child(filter_row)

	for f_def: Dictionary in FILTER_DEFINITIONS:
		var f_id: String = str(f_def["id"])
		var f_text_key: String = str(f_def["text_key"])
		var f_icon_path: String = str(f_def["icon"])
		var f_tip_key: String = str(f_def["tip_key"])

		var btn: Button = Button.new()
		btn.text = LocalizationManager.t(f_text_key) if not f_text_key.is_empty() else ""
		btn.tooltip_text = LocalizationManager.t(f_tip_key)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 36.0)
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 22)
		btn.focus_mode = Control.FOCUS_NONE
		if not f_icon_path.is_empty() and ResourceLoader.exists(f_icon_path):
			btn.icon = load(f_icon_path) as Texture2D
		btn.add_theme_font_size_override("font_size", 15)
		btn.pressed.connect(_on_filter_pressed.bind(f_id))
		filter_row.add_child(btn)
		_filter_buttons[f_id] = btn
	_refresh_filter_styles()

	# 3. Рядок пошуку та сортування (усі три елементи вирівняні рівно по висоті 42 px)
	var tools_row: HBoxContainer = HBoxContainer.new()
	tools_row.add_theme_constant_override("separation", 8)
	vbox.add_child(tools_row)

	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = LocalizationManager.t("INV_SEARCH_PLACEHOLDER")
	_search_edit.clear_button_enabled = true
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.size_flags_vertical = Control.SIZE_FILL
	_search_edit.custom_minimum_size = Vector2(0.0, 42.0)
	_search_edit.text_changed.connect(_on_search_changed)
	tools_row.add_child(_search_edit)

	_sort_option = OptionButton.new()
	_sort_option.custom_minimum_size = Vector2(158.0, 42.0)
	_sort_option.size_flags_vertical = Control.SIZE_FILL
	var opt_norm: StyleBoxTexture = _make_ink_tex_style(TEX_BTN_SQ_NORMAL, 10.0, 8.0, 12.0, 6.0)
	var opt_hov: StyleBoxTexture = _make_ink_tex_style(TEX_BTN_SQ_HOVER, 10.0, 8.0, 12.0, 6.0)
	_sort_option.add_theme_stylebox_override("normal", opt_norm)
	_sort_option.add_theme_stylebox_override("hover", opt_hov)
	_sort_option.add_theme_stylebox_override("pressed", opt_norm)
	_sort_option.add_theme_stylebox_override("focus", opt_hov)
	_sort_option.add_theme_font_size_override("font_size", 15)
	_sort_option.add_item("Рідкість", 0)
	_sort_option.add_item("Тип", 1)
	_sort_option.add_item("Назва", 2)
	_sort_option.add_item("Ціна", 3)
	_sort_option.add_item("Кількість", 4)
	_sort_option.item_selected.connect(_on_sort_selected)
	tools_row.add_child(_sort_option)

	_btn_sort_dir = Button.new()
	_btn_sort_dir.custom_minimum_size = Vector2(42.0, 42.0)
	_btn_sort_dir.size_flags_vertical = Control.SIZE_FILL
	_btn_sort_dir.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_btn_sort_dir.expand_icon = false
	_btn_sort_dir.focus_mode = Control.FOCUS_NONE
	var sq_norm: StyleBoxTexture = _make_ink_tex_style(TEX_BTN_SQ_NORMAL, 10.0, 8.0, 6.0, 4.0)
	var sq_hov: StyleBoxTexture = _make_ink_tex_style(TEX_BTN_SQ_HOVER, 10.0, 8.0, 6.0, 4.0)
	_btn_sort_dir.add_theme_stylebox_override("normal", sq_norm)
	_btn_sort_dir.add_theme_stylebox_override("hover", sq_hov)
	_btn_sort_dir.add_theme_stylebox_override("pressed", sq_norm)
	_btn_sort_dir.add_theme_stylebox_override("focus", sq_hov)
	_btn_sort_dir.pressed.connect(_on_sort_direction_pressed)
	tools_row.add_child(_btn_sort_dir)
	_refresh_sort_dir_button()

	vbox.add_child(HSeparator.new())

	# 4. Прокручувана сітка 8 колонок (слоти 50x50: відкриті + закриті із замочком для наочного скролу)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var scroll_margin: MarginContainer = MarginContainer.new()
	scroll_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_margin.add_theme_constant_override("margin_left", 2)
	scroll_margin.add_theme_constant_override("margin_right", 6)
	scroll_margin.add_theme_constant_override("margin_top", 2)
	scroll_margin.add_theme_constant_override("margin_bottom", 2)
	scroll.add_child(scroll_margin)

	var center_grid: CenterContainer = CenterContainer.new()
	center_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_margin.add_child(center_grid)

	_grid = GridContainer.new()
	_grid.columns = GRID_COLUMNS
	_grid.add_theme_constant_override("h_separation", 5)
	_grid.add_theme_constant_override("v_separation", 5)
	center_grid.add_child(_grid)

	# 5. Контекстна панель масового видалення (з'являється при натисканні кошика або Ctrl+Клік)
	_trash_bar = PanelContainer.new()
	var tb_style: StyleBoxTexture = _make_ink_tex_style(TEX_SUBPANEL, 14.0, 10.0, 10.0, 6.0, Color(0.75, 0.32, 0.30, 0.96))
	_trash_bar.add_theme_stylebox_override("panel", tb_style)
	_trash_bar.visible = false
	vbox.add_child(_trash_bar)

	var tb_hbox: HBoxContainer = HBoxContainer.new()
	tb_hbox.add_theme_constant_override("separation", 8)
	_trash_bar.add_child(tb_hbox)

	_trash_count_label = Label.new()
	_trash_count_label.text = "Оберіть речі для видалення (0)"
	_trash_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trash_count_label.add_theme_font_size_override("font_size", 15)
	_trash_count_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	tb_hbox.add_child(_trash_count_label)

	var del_norm: StyleBoxTexture = _make_ink_tex_style(TEX_BTN_SQ_DANGER, 10.0, 8.0, 8.0, 4.0)
	var del_hov: StyleBoxTexture = _make_ink_tex_style(TEX_BTN_SQ_DANGER, 10.0, 8.0, 8.0, 4.0, Color(1.22, 1.12, 1.10, 1.0))
	var del_dis: StyleBoxTexture = _make_ink_tex_style(TEX_BTN_SQ_NORMAL, 10.0, 8.0, 8.0, 4.0, Color(0.65, 0.60, 0.60, 0.55))

	_btn_trash_confirm = Button.new()
	_btn_trash_confirm.text = "Видалити (0)"
	_btn_trash_confirm.custom_minimum_size = Vector2(108.0, 30.0)
	_btn_trash_confirm.disabled = true
	_btn_trash_confirm.focus_mode = Control.FOCUS_NONE
	_btn_trash_confirm.add_theme_font_size_override("font_size", 15)
	_btn_trash_confirm.add_theme_stylebox_override("normal", del_norm)
	_btn_trash_confirm.add_theme_stylebox_override("hover", del_hov)
	_btn_trash_confirm.add_theme_stylebox_override("pressed", del_norm)
	_btn_trash_confirm.add_theme_stylebox_override("focus", del_hov)
	_btn_trash_confirm.add_theme_stylebox_override("disabled", del_dis)
	_btn_trash_confirm.pressed.connect(_on_trash_confirm_pressed)
	tb_hbox.add_child(_btn_trash_confirm)

	_btn_trash_cancel = Button.new()
	_btn_trash_cancel.text = LocalizationManager.t("UI_CANCEL")
	_btn_trash_cancel.custom_minimum_size = Vector2(86.0, 30.0)
	_btn_trash_cancel.focus_mode = Control.FOCUS_NONE
	_btn_trash_cancel.add_theme_font_size_override("font_size", 15)
	_btn_trash_cancel.add_theme_stylebox_override("normal", sq_norm)
	_btn_trash_cancel.add_theme_stylebox_override("hover", sq_hov)
	_btn_trash_cancel.add_theme_stylebox_override("pressed", sq_norm)
	_btn_trash_cancel.add_theme_stylebox_override("focus", sq_hov)
	_btn_trash_cancel.pressed.connect(clear_trash_selection)
	tb_hbox.add_child(_btn_trash_cancel)

	vbox.add_child(HSeparator.new())

	# 6. Футер інвентарю: Золоті монети + Преміум-монети (тимчасово) + Кошик (Drag & Drop або масовий вибір)
	var footer: HBoxContainer = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 14)
	vbox.add_child(footer)

	_gold_box = HBoxContainer.new()
	_gold_box.add_theme_constant_override("separation", 6)
	_gold_box.tooltip_text = LocalizationManager.t("INV_GOLD_TIP")
	footer.add_child(_gold_box)

	var gold_icon: TextureRect = TextureRect.new()
	gold_icon.custom_minimum_size = Vector2(22.0, 22.0)
	gold_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gold_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(ICON_GOLD_PATH):
		gold_icon.texture = load(ICON_GOLD_PATH) as Texture2D
	_gold_box.add_child(gold_icon)

	_gold_label = Label.new()
	_gold_label.text = "0"
	_gold_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_gold_label.add_theme_font_size_override("font_size", 16)
	_gold_label.add_theme_color_override("font_color", UIPalette.CURRENCY_GOLD)
	_gold_box.add_child(_gold_label)

	_prem_box = HBoxContainer.new()
	_prem_box.add_theme_constant_override("separation", 6)
	_prem_box.tooltip_text = LocalizationManager.t("INV_PREM_TIP")
	footer.add_child(_prem_box)

	var prem_icon: TextureRect = TextureRect.new()
	prem_icon.custom_minimum_size = Vector2(22.0, 22.0)
	prem_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	prem_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(ICON_PREMIUM_PATH):
		prem_icon.texture = load(ICON_PREMIUM_PATH) as Texture2D
	_prem_box.add_child(prem_icon)

	_premium_label = Label.new()
	_premium_label.text = "0"
	_premium_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_premium_label.add_theme_font_size_override("font_size", 16)
	_premium_label.add_theme_color_override("font_color", UIPalette.CURRENCY_PREM)
	_prem_box.add_child(_premium_label)

	var footer_spacer: Control = Control.new()
	footer_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(footer_spacer)

	_btn_trash = TrashDropButton.new()
	_btn_trash.custom_minimum_size = Vector2(36.0, 36.0)
	_btn_trash.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_btn_trash.expand_icon = true
	_btn_trash.focus_mode = Control.FOCUS_NONE
	_btn_trash.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_btn_trash.tooltip_text = "Кошик: перетягни предмет сюди або натисни, щоб обрати кілька речей для видалення (Ctrl+Клік)"
	if ResourceLoader.exists(ICON_TRASH_PATH):
		_btn_trash.icon = load(ICON_TRASH_PATH) as Texture2D
	else:
		_btn_trash.text = "🗑"
	_btn_trash.pressed.connect(_on_trash_button_pressed)
	_btn_trash.item_dropped_on_trash.connect(_on_item_dropped_on_trash)
	footer.add_child(_btn_trash)
	_refresh_trash_button_style()

	# Хрестик закриття впритул у верхньому правому куті вікна Інвентарю
	_btn_corner_close = UIPalette.attach_corner_close_button(self, func() -> void: close_requested.emit(), 24.0, 10.0, 10.0, LocalizationManager.t("INV_CLOSE_TIP"))

## Оновлює безрамковий перемикач Гравця: ◄ [Шолом] (закрито) або [Шолом] ► (відкрито)
func set_character_panel_open(is_open: bool) -> void:
	_character_panel_open = is_open
	if _btn_toggle_char == null:
		return
	_btn_toggle_char.text = ""
	_btn_toggle_char.tooltip_text = LocalizationManager.t("INV_CHAR_HIDE_TIP") if is_open else LocalizationManager.t("INV_CHAR_SHOW_TIP")

	if _char_tab_arrow_rect != null:
		_char_tab_arrow_rect.texture = _arrow_icon_right if is_open else _arrow_icon_left
	if _char_toggle_row != null and _char_tab_helmet_rect != null and _char_tab_arrow_rect != null:
		if is_open:
			# Відкрито: [Шолом] ► (стрілка праворуч — згорнути)
			_char_toggle_row.move_child(_char_tab_helmet_rect, 0)
			_char_toggle_row.move_child(_char_tab_arrow_rect, 1)
		else:
			# Закрито: ◄ [Шолом] (стрілка ліворуч назовні — розгорнути ліворуч)
			_char_toggle_row.move_child(_char_tab_arrow_rect, 0)
			_char_toggle_row.move_child(_char_tab_helmet_rect, 1)

	_update_char_toggle_tint(_btn_toggle_char.is_hovered(), false)

func _update_char_toggle_tint(is_hovered: bool, is_pressed: bool) -> void:
	if _char_toggle_row == null:
		return
	if is_pressed:
		_char_toggle_row.modulate = Color(0.80, 0.74, 0.62, 0.95)
	elif is_hovered:
		_char_toggle_row.modulate = Color(1.24, 1.18, 1.04, 1.0)
	elif _character_panel_open:
		_char_toggle_row.modulate = Color(1.0, 0.98, 0.94, 0.98)
	else:
		_char_toggle_row.modulate = Color(0.88, 0.85, 0.78, 0.86)

## Скидання режиму масового видалення та зняття всіх червоних позначок
func clear_trash_selection() -> void:
	_trash_mode = false
	_marked_for_delete.clear()
	_refresh_trash_button_style()
	if _last_player_ref != null and is_instance_valid(_last_player_ref):
		refresh_from_player(_last_player_ref, _selected_inventory_index)

func is_trash_mode_active() -> bool:
	return _trash_mode

func _refresh_trash_button_style() -> void:
	if _btn_trash == null:
		return
	var empty_st: StyleBoxEmpty = StyleBoxEmpty.new()
	empty_st.content_margin_left = 4.0
	empty_st.content_margin_right = 4.0
	empty_st.content_margin_top = 4.0
	empty_st.content_margin_bottom = 4.0
	_btn_trash.add_theme_stylebox_override("normal", empty_st)
	_btn_trash.add_theme_stylebox_override("hover", empty_st)
	_btn_trash.add_theme_stylebox_override("pressed", empty_st)
	_btn_trash.add_theme_stylebox_override("focus", empty_st)
	_btn_trash.add_theme_color_override(
		"icon_normal_color",
		Color(1.24, 1.14, 0.90, 1.0) if _trash_mode else Color(0.84, 0.80, 0.73, 0.86)
	)
	_btn_trash.add_theme_color_override("icon_hover_color", Color(1.28, 1.18, 0.98, 1.0))
	_btn_trash.add_theme_color_override("icon_pressed_color", Color(0.76, 0.70, 0.58, 0.95))

	if _trash_bar != null:
		_trash_bar.visible = _trash_mode
	var count: int = _marked_for_delete.size()
	if _trash_count_label != null:
		_trash_count_label.text = LocalizationManager.tf("INV_TRASH_SELECTED", [count]) if count > 0 else LocalizationManager.t("INV_TRASH_EMPTY")
	if _btn_trash_confirm != null:
		_btn_trash_confirm.text = LocalizationManager.tf("INV_TRASH_BTN", [count])
		_btn_trash_confirm.disabled = count <= 0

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

## Форматування великих чисел валюти пробілами (напр. 12 500)
static func format_number(value: int) -> String:
	var sign_str: String = "-" if value < 0 else ""
	var raw: String = str(absi(value))
	var parts: PackedStringArray = PackedStringArray()
	var idx: int = raw.length()
	while idx > 0:
		var start_idx: int = maxi(0, idx - 3)
		parts.append(raw.substr(start_idx, idx - start_idx))
		idx = start_idx
	parts.reverse()
	return sign_str + " ".join(parts)

## Повне оновлення сітки слотів з урахуванням ємності, замків, фільтрів, пошуку та валют
func refresh_from_player(player: Player, selected_index: int) -> void:
	if player == null or not is_instance_valid(player) or _grid == null:
		return
	_last_player_ref = player
	_selected_inventory_index = selected_index

	# Прибираємо недійсні індекси з вибірки видалення
	var valid_marked: Array[int] = []
	for m_idx: int in _marked_for_delete:
		if m_idx >= 0 and m_idx < player.inventory.size() and not valid_marked.has(m_idx):
			valid_marked.append(m_idx)
	_marked_for_delete = valid_marked
	_refresh_trash_button_style()

	var unlocked_slots: int = player.get_max_inventory_slots()
	var total_display_slots: int = player.get_total_display_inventory_slots()
	_ensure_slot_count(total_display_slots)

	if _capacity_label != null:
		_capacity_label.text = "%d / %d / %d" % [player.inventory.size(), unlocked_slots, total_display_slots]
		# Коли сумка повна — лічильник забарвлюється у червоний
		var cap_color: Color = UIPalette.STAT_NEGATIVE if player.inventory.size() >= unlocked_slots else UIPalette.GOLD_ANTIQUE
		_capacity_label.add_theme_color_override("font_color", cap_color)
	if _gold_label != null:
		_gold_label.text = format_number(player.gold)
	if _premium_label != null:
		_premium_label.text = format_number(player.premium_currency)

	var is_unfiltered: bool = (_active_filter == "all" and _search_query.is_empty())
	var visible_indices: Array[int] = []
	for i: int in range(player.inventory.size()):
		var item: ItemData = player.inventory[i]
		if item != null and _matches_filters(item):
			visible_indices.append(i)

	for slot_pos: int in range(_slots.size()):
		var slot_ui: InventorySlotUI = _slots[slot_pos]
		if slot_pos >= total_display_slots:
			continue
		slot_ui.visual_slot_index = slot_pos
		if slot_pos < visible_indices.size():
			# Показуємо предмет (включно з переповненням зі старих збережень, але порожні слоти >= unlocked_slots завжди закриті!)
			var real_idx: int = visible_indices[slot_pos]
			var item: ItemData = player.inventory[real_idx]
			var is_marked: bool = _marked_for_delete.has(real_idx)
			slot_ui.set_slot_data(real_idx, item, real_idx == _selected_inventory_index and not _trash_mode, is_unfiltered, false, is_marked)
		elif slot_pos >= unlocked_slots:
			slot_ui.set_slot_data(-1, null, false, false, true, false)
		else:
			slot_ui.set_slot_data(-1, null, false, is_unfiltered, false, false)

func reset_search_focus() -> void:
	if _search_edit != null and _search_edit.has_focus():
		_search_edit.release_focus()

func _ensure_slot_count(target_count: int) -> void:
	while _slots.size() < target_count:
		var slot_ui: InventorySlotUI = null
		if _slot_scene != null:
			var inst: Node = _slot_scene.instantiate()
			if inst is InventorySlotUI:
				slot_ui = inst as InventorySlotUI
			else:
				inst.queue_free()
		if slot_ui == null:
			slot_ui = InventorySlotUI.new()
			slot_ui.custom_minimum_size = Vector2(50.0, 50.0)

		slot_ui.slot_clicked.connect(_on_slot_clicked)
		slot_ui.slot_quick_action_requested.connect(_on_slot_quick_action)
		slot_ui.slot_ctrl_clicked.connect(_on_slot_ctrl_clicked)
		slot_ui.item_swap_requested.connect(_on_slot_swap_requested)
		slot_ui.unequip_drop_requested.connect(_on_slot_unequip_drop)
		_grid.add_child(slot_ui)
		_slots.append(slot_ui)

	for i: int in range(_slots.size()):
		_slots[i].visible = i < target_count

func _matches_filters(item: ItemData) -> bool:
	if not _search_query.is_empty():
		var display_name: String = (item as EquipmentData).get_display_name() if item is EquipmentData else item.get_localized_name()
		if not display_name.to_lower().contains(_search_query):
			return false

	match _active_filter:
		"weapon":
			if item is EquipmentData:
				var eq_slot: int = (item as EquipmentData).slot_type
				return (
					eq_slot == EquipmentData.EquipmentSlot.WEAPON
					or eq_slot == EquipmentData.EquipmentSlot.OFFHAND
				)
			return item.type == ItemData.ItemType.WEAPON
		"armor":
			if item is EquipmentData:
				var eq_slot: int = (item as EquipmentData).slot_type
				return (
					eq_slot == EquipmentData.EquipmentSlot.HEAD
					or eq_slot == EquipmentData.EquipmentSlot.CHEST
					or eq_slot == EquipmentData.EquipmentSlot.OUTERWEAR
					or eq_slot == EquipmentData.EquipmentSlot.LEGS
					or eq_slot == EquipmentData.EquipmentSlot.FEET
					or eq_slot == EquipmentData.EquipmentSlot.BELT
				)
			return item.type == ItemData.ItemType.ARMOR
		"accessory":
			if item is EquipmentData:
				var eq_slot: int = (item as EquipmentData).slot_type
				return (
					eq_slot == EquipmentData.EquipmentSlot.ACCESSORY
					or eq_slot == EquipmentData.EquipmentSlot.RING_2
					or eq_slot == EquipmentData.EquipmentSlot.EARRING_1
					or eq_slot == EquipmentData.EquipmentSlot.EARRING_2
					or eq_slot == EquipmentData.EquipmentSlot.AMULET
					or EquipmentData.is_rune_slot(eq_slot)
				)
			return false
		"consumable":
			return item.type == ItemData.ItemType.CONSUMABLE
		"resource":
			return (
				item.type == ItemData.ItemType.RESOURCE
				or item.type == ItemData.ItemType.MISC
				or item.type == ItemData.ItemType.QUEST
			)
		_:
			return true

func _refresh_filter_styles() -> void:
	for f_key: Variant in _filter_buttons.keys():
		var key_str: String = str(f_key)
		var btn: Button = _filter_buttons[key_str] as Button
		if btn == null:
			continue
		var is_active: bool = (key_str == _active_filter)

		var st_norm: StyleBoxTexture = _make_ink_tex_style(
			TEX_TAB_ACTIVE if is_active else TEX_TAB_INACTIVE,
			12.0,
			8.0,
			6.0,
			4.0
		)
		var st_hov: StyleBoxTexture = _make_ink_tex_style(
			TEX_TAB_ACTIVE,
			12.0,
			8.0,
			6.0,
			4.0,
			Color.WHITE if is_active else Color(0.92, 0.88, 0.82, 0.82)
		)

		if is_active:
			btn.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
			btn.modulate = Color.WHITE
		else:
			btn.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
			btn.modulate = Color(0.84, 0.82, 0.78, 0.92)

		btn.add_theme_stylebox_override("normal", st_norm)
		btn.add_theme_stylebox_override("hover", st_hov)
		btn.add_theme_stylebox_override("pressed", st_norm)
		btn.add_theme_stylebox_override("focus", st_hov)

func _toggle_mark_for_delete(real_inv_index: int) -> void:
	if real_inv_index < 0:
		return
	var existing_pos: int = _marked_for_delete.find(real_inv_index)
	if existing_pos >= 0:
		_marked_for_delete.remove_at(existing_pos)
	else:
		_marked_for_delete.append(real_inv_index)
	_refresh_trash_button_style()
	if _last_player_ref != null and is_instance_valid(_last_player_ref):
		refresh_from_player(_last_player_ref, -1)

func _on_trash_button_pressed() -> void:
	if _trash_mode and not _marked_for_delete.is_empty():
		delete_items_requested.emit(_marked_for_delete.duplicate())
		return
	_trash_mode = not _trash_mode
	if not _trash_mode:
		_marked_for_delete.clear()
	else:
		slot_selected.emit(-1)
	_refresh_trash_button_style()
	if _last_player_ref != null and is_instance_valid(_last_player_ref):
		refresh_from_player(_last_player_ref, -1)

func _on_trash_confirm_pressed() -> void:
	if not _marked_for_delete.is_empty():
		delete_items_requested.emit(_marked_for_delete.duplicate())

func _on_item_dropped_on_trash(inv_index: int) -> void:
	if inv_index < 0:
		return
	# Якщо обрано кілька речей — перенесення на кошик пропонує видалити всю вибірку
	if not _marked_for_delete.is_empty():
		var batch: Array[int] = _marked_for_delete.duplicate()
		if not batch.has(inv_index):
			batch.append(inv_index)
		delete_items_requested.emit(batch)
	else:
		# Суворо типізований Array[int], щоб сигнал у GDScript 2.0 завжди викликався коректно
		var single_batch: Array[int] = [inv_index]
		delete_items_requested.emit(single_batch)

func _refresh_sort_dir_button() -> void:
	if _btn_sort_dir == null:
		return
	if _sort_descending:
		_btn_sort_dir.icon = _sort_icon_desc
		_btn_sort_dir.text = "" if _sort_icon_desc != null else "↓"
		_btn_sort_dir.tooltip_text = LocalizationManager.t("INV_SORT_DESC_TIP")
	else:
		_btn_sort_dir.icon = _sort_icon_asc
		_btn_sort_dir.text = "" if _sort_icon_asc != null else "↑"
		_btn_sort_dir.tooltip_text = LocalizationManager.t("INV_SORT_ASC_TIP")

func _on_filter_pressed(filter_id: String) -> void:
	_active_filter = filter_id
	_refresh_filter_styles()
	slot_selected.emit(-1)

func _on_search_changed(new_text: String) -> void:
	_search_query = new_text.strip_edges().to_lower()
	slot_selected.emit(-1)

func _on_sort_selected(index: int) -> void:
	clear_trash_selection()
	sort_requested.emit(index, _sort_descending)

func _on_sort_direction_pressed() -> void:
	_sort_descending = not _sort_descending
	_refresh_sort_dir_button()
	clear_trash_selection()
	var mode: int = _sort_option.selected if _sort_option != null else 0
	sort_requested.emit(maxi(0, mode), _sort_descending)

func _on_slot_clicked(real_inv_index: int) -> void:
	if _trash_mode:
		if real_inv_index >= 0:
			_toggle_mark_for_delete(real_inv_index)
		return
	slot_selected.emit(real_inv_index)

func _on_slot_quick_action(real_inv_index: int) -> void:
	if _trash_mode or real_inv_index < 0:
		return
	slot_quick_action_requested.emit(real_inv_index)

func _on_slot_ctrl_clicked(real_inv_index: int) -> void:
	if real_inv_index < 0:
		return
	if not _trash_mode:
		_trash_mode = true
		slot_selected.emit(-1)
	_toggle_mark_for_delete(real_inv_index)

func _on_slot_swap_requested(from_idx: int, to_idx: int) -> void:
	clear_trash_selection()
	item_swap_requested.emit(from_idx, to_idx)

func _on_slot_unequip_drop(eq_slot_type: int) -> void:
	unequip_drop_requested.emit(eq_slot_type)

## Перетягування екіпірування на будь-яку область вікна Інвентарю знімає предмет у сумку
func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary):
		return false
	return str((data as Dictionary).get("source", "")) == "equipment"

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not (data is Dictionary):
		return
	var payload: Dictionary = data as Dictionary
	if str(payload.get("source", "")) == "equipment":
		var eq_slot: int = int(payload.get("slot_type", -1))
		if eq_slot >= 0:
			unequip_drop_requested.emit(eq_slot)
