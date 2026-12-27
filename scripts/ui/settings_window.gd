extends Control
class_name SettingsWindow

## Сигнал закриття вікна налаштувань
signal closed

const SCENE_PATH: String = "res://ui/settings_window.tscn"
const TEX_SUBPANEL: String = "res://ui/sprites/subpanel_ink.png"
const TEX_BTN_SQ_NORMAL: String = "res://ui/sprites/btn_ink_sq_normal.png"
const TEX_BTN_SQ_HOVER: String = "res://ui/sprites/btn_ink_sq_hover.png"
const TEX_BTN_SQ_ACTIVE: String = "res://ui/sprites/btn_ink_sq_active.png"

const UI_TOGGLE_DEFS: Array[Dictionary] = [
	{"prop": "show_damage_dealt",       "key": "SET_UI_DMG_DEALT"},
	{"prop": "show_damage_taken",       "key": "SET_UI_DMG_TAKEN"},
	{"prop": "show_heal_numbers",       "key": "SET_UI_HEAL"},
	{"prop": "show_evade_text",         "key": "SET_UI_EVADE"},
	{"prop": "show_hud_health_bar",     "key": "SET_UI_UNIT_FRAME"},
	{"prop": "show_overhead_health_bar","key": "SET_UI_OVERHEAD_HP"},
	{"prop": "show_hud_info_bar",       "key": "SET_UI_CLOCK_XP"},
	{"prop": "show_inventory_button",   "key": "SET_UI_HUD_BTNS"},
	{"prop": "show_enemy_bars",         "key": "SET_UI_ENEMY_BARS"},
	{"prop": "show_fps_counter",        "key": "SET_UI_FPS"},
	{"prop": "force_touch_controls",    "key": "SET_UI_FORCE_TOUCH"}
]

const KEYBIND_DEFS: Array[Dictionary] = [
	{"action": "ui_left",    "key": "KEY_ACT_LEFT"},
	{"action": "ui_right",   "key": "KEY_ACT_RIGHT"},
	{"action": "attack",      "key": "KEY_ACT_ATTACK"},
	{"action": "interact",    "key": "KEY_ACT_INTERACT"},
	{"action": "pickup_loot", "key": "KEY_ACT_PICKUP_LOOT"},
	{"action": "inventory",   "key": "KEY_ACT_INVENTORY"},
	{"action": "codex",      "key": "KEY_ACT_CODEX"},
	{"action": "toggle_hud", "key": "KEY_ACT_TOGGLE_HUD"}
]

var _settings: GameSettings = null
var _is_syncing_ui: bool = false
var _initial_snapshot: Dictionary = {}
var _has_unsaved_changes: bool = false
var _rebinding_action: String = ""
var _current_desc_key: String = ""
var _confirm_dialog: ConfirmDialog = null

# Загальні елементи вікна
var _title_label: Label = null
var _tabs: TabContainer = null
var _desc_label: Label = null
var _btn_reset: Button = null
var _btn_save: Button = null
var _btn_back: Button = null
var _corner_close: Button = null
var _version_label: Label = null

# Вкладка 0: "Гра"
var _lbl_language: Label = null
var _opt_language: OptionButton = null
var _chk_adaptive_hud: CheckButton = null
var _chk_tutorial_hints: CheckButton = null
var _chk_screen_shake: CheckButton = null
var _lbl_auto_potion_header: Label = null
var _lbl_auto_hp_title: Label = null
var _sld_auto_hp: HSlider = null
var _lbl_auto_hp: Label = null
var _lbl_auto_mp_title: Label = null
var _sld_auto_mp: HSlider = null
var _lbl_auto_mp: Label = null
var _lbl_promo_header: Label = null
var _input_promo: LineEdit = null
var _btn_promo_redeem: Button = null
var _lbl_promo_status: Label = null

# Вкладка 1: "Графіка"
var _lbl_window_mode: Label = null
var _opt_window_mode: OptionButton = null
var _lbl_resolution: Label = null
var _opt_resolution: OptionButton = null
var _chk_vsync: CheckButton = null
var _lbl_fps: Label = null
var _opt_fps: OptionButton = null
var _lbl_brightness_title: Label = null
var _sld_brightness: HSlider = null
var _lbl_brightness: Label = null
var _chk_hit_sparks: CheckButton = null

# Вкладка 2: "Звук"
var _chk_mute: CheckButton = null
var _lbl_master_title: Label = null
var _sld_master: HSlider = null
var _lbl_master: Label = null
var _lbl_music_title: Label = null
var _sld_music: HSlider = null
var _lbl_music: Label = null
var _lbl_sfx_title: Label = null
var _sld_sfx: HSlider = null
var _lbl_sfx: Label = null

# Вкладка 3: "Інтерфейс"
var _lbl_text_size: Label = null
var _opt_text_size: OptionButton = null
var _lbl_hud_hint: Label = null
var _ui_checks: Dictionary = {}

# Вкладка 4: "Керування" (Прив'язка клавіш + Геймпад)
var _lbl_keybinds_header: Label = null
var _btn_reset_keys: Button = null
var _keybind_labels: Dictionary = {}
var _keybind_buttons: Dictionary = {}
var _lbl_gamepad_header: Label = null
var _lbl_gamepad_status: Label = null
var _chk_gamepad: CheckButton = null
var _chk_vibration: CheckButton = null
var _lbl_deadzone_title: Label = null
var _sld_deadzone: HSlider = null
var _lbl_deadzone: Label = null
var _lbl_controls_legend: Label = null

# Стилі кнопок прив'язки клавіш
var _kb_style_normal: StyleBoxTexture = null
var _kb_style_hover: StyleBoxTexture = null
var _kb_style_listening: StyleBoxTexture = null

## Створює екземпляр вікна налаштувань зі сцени .tscn (із резервом на програмне створення)
static func instantiate_scene() -> SettingsWindow:
	if ResourceLoader.exists(SCENE_PATH):
		var packed: PackedScene = load(SCENE_PATH) as PackedScene
		if packed != null:
			return packed.instantiate() as SettingsWindow
	return SettingsWindow.new()

func _ready() -> void:
	name = "SettingsWindow"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_settings = GameSettings.get_instance()
	_init_keybind_styles()
	if not _bind_scene_nodes():
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		_build_ui()
	_apply_localization()
	_sync_controls_from_settings()
	_update_save_button_state()

	if not Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.connect(_on_joy_connection_changed)

	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)

	hide()

func _bind_scene_nodes() -> bool:
	_title_label = get_node_or_null("%TitleLabel") as Label
	_tabs = get_node_or_null("%Tabs") as TabContainer
	_desc_label = get_node_or_null("%DescLabel") as Label
	_btn_reset = get_node_or_null("%BtnReset") as Button
	_btn_save = get_node_or_null("%BtnSave") as Button
	_btn_back = get_node_or_null("%BtnBack") as Button
	_corner_close = get_node_or_null("%CornerClose") as Button
	_version_label = get_node_or_null("%SettingsVersionLabel") as Label
	_confirm_dialog = get_node_or_null("%ConfirmDialog") as ConfirmDialog
	if _title_label == null or _tabs == null or _btn_reset == null or _btn_save == null or _btn_back == null:
		return false

	_tabs.tab_changed.connect(func(_tab_idx: int) -> void: _set_desc_key(""))
	if _tabs.get_child_count() == 0:
		_tabs.add_child(_build_game_tab())
		_tabs.add_child(_build_graphics_tab())
		_tabs.add_child(_build_audio_tab())
		_tabs.add_child(_build_ui_tab())
		_tabs.add_child(_build_controls_tab())

	_btn_reset.pressed.connect(_on_reset_pressed)
	_btn_save.pressed.connect(_save_changes_only)
	_btn_back.pressed.connect(request_close)
	if _corner_close != null:
		_corner_close.pressed.connect(request_close)
	if _confirm_dialog == null:
		_confirm_dialog = ConfirmDialog.instantiate_scene()
		add_child(_confirm_dialog)
	return true

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _input(event: InputEvent) -> void:
	if not visible or _rebinding_action.is_empty():
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if not kev.pressed or kev.echo:
			return
		var code: Key = kev.physical_keycode if kev.physical_keycode != KEY_NONE else kev.keycode
		get_viewport().set_input_as_handled()
		if code == KEY_ESCAPE:
			_cancel_rebinding()
			return
		# Зарезервовані системні клавіші (F1 — адмін-панель, F11 — повний екран)
		if code == KEY_F1 or code == KEY_F11:
			return
		if _settings != null:
			_settings.set_key_binding(_rebinding_action, int(code))
			_rebinding_action = ""
			_refresh_keybind_buttons()
			_mark_dirty()

func _on_language_changed(_locale: String) -> void:
	_apply_localization()
	_refresh_keybind_buttons()

func _init_keybind_styles() -> void:
	_kb_style_normal = _make_sq_btn_style(TEX_BTN_SQ_NORMAL)
	_kb_style_hover = _make_sq_btn_style(TEX_BTN_SQ_HOVER)
	_kb_style_listening = _make_sq_btn_style(TEX_BTN_SQ_ACTIVE)

func _make_sq_btn_style(tex_path: String) -> StyleBoxTexture:
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(tex_path):
		st.texture = load(tex_path) as Texture2D
	st.texture_margin_left = 10.0
	st.texture_margin_right = 10.0
	st.texture_margin_top = 8.0
	st.texture_margin_bottom = 8.0
	st.content_margin_left = 12.0
	st.content_margin_right = 12.0
	st.content_margin_top = 4.0
	st.content_margin_bottom = 4.0
	return st

## Відкриття вікна налаштувань із фіксацією знімка поточних значень (для відкату незбережених змін)
func open_settings() -> void:
	_settings = GameSettings.get_instance()
	_rebinding_action = ""
	if _settings != null:
		_initial_snapshot = _settings.to_dict()
	_has_unsaved_changes = false
	_current_desc_key = ""
	if _input_promo != null:
		_input_promo.text = ""
	if _lbl_promo_status != null:
		_lbl_promo_status.text = ""
		_lbl_promo_status.hide()
	_apply_localization()
	_sync_controls_from_settings()
	_update_save_button_state()
	UIPalette.apply_current_text_scale(self)
	show()

## Запит на закриття через «Назад», хрестик або Esc: якщо є незбережені зміни — питає підтвердження
func request_close() -> void:
	if not _rebinding_action.is_empty():
		_cancel_rebinding()
		return
	if _confirm_dialog != null and _confirm_dialog.visible:
		_confirm_dialog.close_dialog()
		return
	if _has_unsaved_changes and _confirm_dialog != null:
		_confirm_dialog.open_confirm(
			LocalizationManager.t("SET_UNSAVED_TITLE"),
			LocalizationManager.t("SET_UNSAVED_BODY"),
			LocalizationManager.t("UI_SAVE_AND_EXIT"),
			_save_and_close,
			LocalizationManager.t("UI_CANCEL"),
			false,
			"",
			LocalizationManager.t("UI_DISCARD"),
			_discard_and_close
		)
		return
	close_settings()

## Обробка клавіші Esc/B: спершу скасовує запис клавіші або закриває діалог підтвердження
func handle_cancel_input() -> bool:
	if not visible:
		return false
	if not _rebinding_action.is_empty():
		_cancel_rebinding()
		return true
	request_close()
	return true

func _cancel_rebinding() -> void:
	_rebinding_action = ""
	_refresh_keybind_buttons()

## Збереження змін без закриття вікна (кнопка «Зберегти зміни» стає приглушеною до наступної правки)
func _save_changes_only() -> void:
	if _settings != null:
		_settings.save_settings()
		_initial_snapshot = _settings.to_dict()
	_has_unsaved_changes = false
	_update_save_button_state()

## Негайне збереження налаштувань на диск і закриття вікна
func _save_and_close() -> void:
	_save_changes_only()
	close_settings()

## Відкат усіх змінених параметрів (у тому числі мови та клавіш) до знімка на момент відкриття
func _discard_and_close() -> void:
	if _settings != null and not _initial_snapshot.is_empty():
		_settings.from_dict(_initial_snapshot, true)
	_has_unsaved_changes = false
	_update_save_button_state()
	close_settings()

## Примусове закриття вікна налаштувань (без діалогу)
func close_settings() -> void:
	_rebinding_action = ""
	if _confirm_dialog != null:
		_confirm_dialog.close_dialog()
	hide()
	closed.emit()

func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(UIPalette.INK_DEEP, 0.97)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var outer_margin: MarginContainer = MarginContainer.new()
	outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 36)
	outer_margin.add_theme_constant_override("margin_right", 36)
	outer_margin.add_theme_constant_override("margin_top", 30)
	outer_margin.add_theme_constant_override("margin_bottom", 34)
	outer_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(outer_margin)

	var columns_hbox: HBoxContainer = HBoxContainer.new()
	columns_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_margin.add_child(columns_hbox)

	var left_pad: Control = Control.new()
	left_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_pad.size_flags_stretch_ratio = 0.14
	columns_hbox.add_child(left_pad)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_stretch_ratio = 0.72
	root_vbox.add_theme_constant_override("separation", 12)
	columns_hbox.add_child(root_vbox)

	var right_pad: Control = Control.new()
	right_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_pad.size_flags_stretch_ratio = 0.14
	columns_hbox.add_child(right_pad)

	# Заголовок
	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIPalette.style_window_title(_title_label)
	root_vbox.add_child(_title_label)

	# 5 логічних вкладок (Гра / Графіка / Звук / Інтерфейс / Керування)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.tab_alignment = TabBar.ALIGNMENT_CENTER
	_tabs.tab_changed.connect(func(_tab_idx: int) -> void: _set_desc_key(""))
	root_vbox.add_child(_tabs)

	_tabs.add_child(_build_game_tab())
	_tabs.add_child(_build_graphics_tab())
	_tabs.add_child(_build_audio_tab())
	_tabs.add_child(_build_ui_tab())
	_tabs.add_child(_build_controls_tab())

	# Контекстний рядок пояснення обраного параметра (у стилі KCD2 внизу екрана)
	_desc_label = Label.new()
	_desc_label.custom_minimum_size = Vector2(0.0, 34.0)
	_desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.add_theme_font_size_override("font_size", 14)
	_desc_label.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	root_vbox.add_child(_desc_label)

	root_vbox.add_child(HSeparator.new())

	# Нижня панель кнопок: Скинути | [простір] | Зберегти зміни (розумна) | Назад
	var footer: HBoxContainer = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 14)
	root_vbox.add_child(footer)

	_btn_reset = Button.new()
	_btn_reset.custom_minimum_size = Vector2(250.0, 48.0)
	_btn_reset.focus_mode = Control.FOCUS_NONE
	_btn_reset.pressed.connect(_on_reset_pressed)
	footer.add_child(_btn_reset)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)

	_btn_save = Button.new()
	_btn_save.custom_minimum_size = Vector2(220.0, 48.0)
	_btn_save.focus_mode = Control.FOCUS_NONE
	_btn_save.pressed.connect(_save_changes_only)
	footer.add_child(_btn_save)

	_btn_back = Button.new()
	_btn_back.custom_minimum_size = Vector2(160.0, 48.0)
	_btn_back.focus_mode = Control.FOCUS_NONE
	_btn_back.pressed.connect(request_close)
	footer.add_child(_btn_back)

	# Хрестик закриття у самому верхньому правому куті
	_corner_close = UIPalette.create_close_button(30.0, "Закрити [Esc]")
	_corner_close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_corner_close.anchor_left = 1.0
	_corner_close.anchor_right = 1.0
	_corner_close.anchor_top = 0.0
	_corner_close.anchor_bottom = 0.0
	_corner_close.offset_right = -20.0
	_corner_close.offset_left = -50.0
	_corner_close.offset_top = 18.0
	_corner_close.offset_bottom = 48.0
	_corner_close.pressed.connect(request_close)
	add_child(_corner_close)

	# Версія гри в правому нижньому куті вікна Налаштувань
	_version_label = Label.new()
	_version_label.name = "SettingsVersionLabel"
	_version_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_version_label.anchor_left = 1.0
	_version_label.anchor_right = 1.0
	_version_label.anchor_top = 1.0
	_version_label.anchor_bottom = 1.0
	_version_label.offset_left = -220.0
	_version_label.offset_right = -20.0
	_version_label.offset_top = -30.0
	_version_label.offset_bottom = -10.0
	_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_version_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_version_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_version_label.add_theme_font_size_override("font_size", 15)
	_version_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	add_child(_version_label)

	_confirm_dialog = ConfirmDialog.new()
	add_child(_confirm_dialog)

func _create_tab_scroll(tab_name: String) -> VBoxContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = tab_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	scroll.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)
	return vbox

func _bind_desc(ctrl: Control, desc_key: String) -> void:
	ctrl.set_meta("desc_key", desc_key)
	ctrl.mouse_entered.connect(func() -> void: _set_desc_key(desc_key))
	ctrl.mouse_exited.connect(func() -> void: call_deferred("_sync_desc_from_hovered"))
	ctrl.focus_entered.connect(func() -> void: _set_desc_key(desc_key))
	ctrl.focus_exited.connect(func() -> void: call_deferred("_sync_desc_from_hovered"))

func _sync_desc_from_hovered() -> void:
	if not visible or not is_inside_tree():
		return
	var hovered: Control = get_viewport().gui_get_hovered_control()
	var cursor: Node = hovered
	while cursor != null:
		if cursor.has_meta("desc_key"):
			_set_desc_key(str(cursor.get_meta("desc_key")))
			return
		cursor = cursor.get_parent()
	_set_desc_key("")

func _set_desc_key(desc_key: String) -> void:
	_current_desc_key = desc_key
	if _desc_label != null:
		_desc_label.text = LocalizationManager.t(_current_desc_key) if not _current_desc_key.is_empty() else ""

# ==============================================================================
# ВКЛАДКА 0: ГРА (Мова, Адаптивний HUD, Підказки, Тряска камери)
# ==============================================================================
func _build_game_tab() -> Control:
	var vbox: VBoxContainer = _create_tab_scroll("GameTab")
	var scroll_root: Control = vbox.get_parent().get_parent() as Control

	var lang_row: HBoxContainer = _add_ink_row_box(vbox, Color(1.16, 1.05, 0.88, 0.56), "SET_DESC_LANGUAGE")
	_lbl_language = Label.new()
	_lbl_language.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_language.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	lang_row.add_child(_lbl_language)

	_opt_language = OptionButton.new()
	_opt_language.custom_minimum_size = Vector2(220.0, 38.0)
	_opt_language.focus_mode = Control.FOCUS_NONE
	for loc_def: Dictionary in LocalizationManager.SUPPORTED_LOCALES:
		_opt_language.add_item(str(loc_def["native"]))
	_opt_language.item_selected.connect(_on_language_selected)
	_bind_desc(_opt_language, "SET_DESC_LANGUAGE")
	lang_row.add_child(_opt_language)

	vbox.add_child(HSeparator.new())

	_chk_adaptive_hud = _add_check_row(vbox, "", "SET_DESC_ADAPTIVE_HUD")
	_chk_adaptive_hud.toggled.connect(_on_game_options_changed)

	_chk_tutorial_hints = _add_check_row(vbox, "", "SET_DESC_TUTORIAL_HINTS")
	_chk_tutorial_hints.toggled.connect(_on_game_options_changed)

	_chk_screen_shake = _add_check_row(vbox, "", "SET_DESC_SCREEN_SHAKE")
	_chk_screen_shake.toggled.connect(_on_game_options_changed)

	vbox.add_child(HSeparator.new())

	# Секція налаштувань Авто-ХП / Авто-МП (пороги спрацювання у відсотках)
	_lbl_auto_potion_header = Label.new()
	UIPalette.style_section_title(_lbl_auto_potion_header)
	vbox.add_child(_lbl_auto_potion_header)

	var auto_hp_pair: Dictionary = _add_slider_row(vbox, "", 10.0, 95.0, 5.0, "SET_DESC_AUTO_HP")
	_lbl_auto_hp_title = auto_hp_pair["title"] as Label
	_sld_auto_hp = auto_hp_pair["slider"] as HSlider
	_lbl_auto_hp = auto_hp_pair["label"] as Label
	_lbl_auto_hp.add_theme_color_override("font_color", Color(1.0, 0.46, 0.42))
	_sld_auto_hp.value_changed.connect(func(_val: float) -> void: _on_auto_potion_thresholds_changed())

	var auto_mp_pair: Dictionary = _add_slider_row(vbox, "", 10.0, 95.0, 5.0, "SET_DESC_AUTO_MP")
	_lbl_auto_mp_title = auto_mp_pair["title"] as Label
	_sld_auto_mp = auto_mp_pair["slider"] as HSlider
	_lbl_auto_mp = auto_mp_pair["label"] as Label
	_lbl_auto_mp.add_theme_color_override("font_color", Color(0.46, 0.80, 1.0))
	_sld_auto_mp.value_changed.connect(func(_val: float) -> void: _on_auto_potion_thresholds_changed())

	vbox.add_child(HSeparator.new())

	# Секція активації промокоду
	_lbl_promo_header = Label.new()
	UIPalette.style_section_title(_lbl_promo_header)
	vbox.add_child(_lbl_promo_header)

	var promo_row: HBoxContainer = _add_ink_row_box(vbox, Color(1.06, 0.98, 0.84, 0.50), "SET_DESC_PROMO")
	_input_promo = LineEdit.new()
	_input_promo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input_promo.custom_minimum_size = Vector2(220.0, 38.0)
	_input_promo.max_length = 32
	_input_promo.clear_button_enabled = true
	_input_promo.text_submitted.connect(func(_submitted_text: String) -> void: _on_promo_redeem_pressed())
	_bind_desc(_input_promo, "SET_DESC_PROMO")
	promo_row.add_child(_input_promo)

	_btn_promo_redeem = Button.new()
	_btn_promo_redeem.custom_minimum_size = Vector2(160.0, 38.0)
	_btn_promo_redeem.focus_mode = Control.FOCUS_NONE
	_btn_promo_redeem.add_theme_font_size_override("font_size", 14)
	_btn_promo_redeem.add_theme_stylebox_override("normal", _kb_style_normal)
	_btn_promo_redeem.add_theme_stylebox_override("hover", _kb_style_hover)
	_btn_promo_redeem.add_theme_stylebox_override("pressed", _kb_style_listening)
	_btn_promo_redeem.add_theme_stylebox_override("focus", _kb_style_hover)
	_btn_promo_redeem.pressed.connect(_on_promo_redeem_pressed)
	_bind_desc(_btn_promo_redeem, "SET_DESC_PROMO")
	promo_row.add_child(_btn_promo_redeem)

	_lbl_promo_status = Label.new()
	_lbl_promo_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_promo_status.add_theme_font_size_override("font_size", 15)
	_lbl_promo_status.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	_lbl_promo_status.hide()
	vbox.add_child(_lbl_promo_status)

	return scroll_root

# ==============================================================================
# ВКЛАДКА 1: ГРАФІКА (Режим вікна 3-way, Роздільність, VSync, FPS, Гамма)
# ==============================================================================
func _build_graphics_tab() -> Control:
	var vbox: VBoxContainer = _create_tab_scroll("GraphicsTab")
	var scroll_root: Control = vbox.get_parent().get_parent() as Control

	var wm_row: HBoxContainer = _add_ink_row_box(vbox, Color(0.88, 0.85, 0.80, 0.42), "SET_DESC_WINDOW_MODE")
	_lbl_window_mode = Label.new()
	_lbl_window_mode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_window_mode.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	wm_row.add_child(_lbl_window_mode)

	_opt_window_mode = OptionButton.new()
	_opt_window_mode.custom_minimum_size = Vector2(220.0, 38.0)
	_opt_window_mode.focus_mode = Control.FOCUS_NONE
	_opt_window_mode.add_item("Fullscreen", GameSettings.WindowModeOption.FULLSCREEN)
	_opt_window_mode.add_item("Borderless", GameSettings.WindowModeOption.BORDERLESS)
	_opt_window_mode.add_item("Windowed", GameSettings.WindowModeOption.WINDOWED)
	_opt_window_mode.item_selected.connect(func(_idx: int) -> void: _on_graphics_changed(true))
	_bind_desc(_opt_window_mode, "SET_DESC_WINDOW_MODE")
	wm_row.add_child(_opt_window_mode)

	var res_row: HBoxContainer = _add_ink_row_box(vbox, Color(0.88, 0.85, 0.80, 0.42), "SET_DESC_RESOLUTION")
	_lbl_resolution = Label.new()
	_lbl_resolution.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_resolution.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	res_row.add_child(_lbl_resolution)

	_opt_resolution = OptionButton.new()
	_opt_resolution.custom_minimum_size = Vector2(220.0, 38.0)
	_opt_resolution.focus_mode = Control.FOCUS_NONE
	for res: Vector2i in GameSettings.RESOLUTIONS:
		_opt_resolution.add_item("%d × %d" % [res.x, res.y])
	_opt_resolution.item_selected.connect(func(_idx: int) -> void: _on_graphics_changed(true))
	_bind_desc(_opt_resolution, "SET_DESC_RESOLUTION")
	res_row.add_child(_opt_resolution)

	_chk_vsync = _add_check_row(vbox, "", "SET_DESC_VSYNC")
	_chk_vsync.toggled.connect(_on_graphics_changed)

	var fps_row: HBoxContainer = _add_ink_row_box(vbox, Color(0.88, 0.85, 0.80, 0.42), "SET_DESC_MAX_FPS")
	_lbl_fps = Label.new()
	_lbl_fps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_fps.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	fps_row.add_child(_lbl_fps)

	_opt_fps = OptionButton.new()
	_opt_fps.custom_minimum_size = Vector2(220.0, 38.0)
	_opt_fps.focus_mode = Control.FOCUS_NONE
	for fps_val: int in GameSettings.FPS_OPTIONS:
		_opt_fps.add_item("" if fps_val == 0 else ("%d FPS" % fps_val))
	_opt_fps.item_selected.connect(func(_idx: int) -> void: _on_graphics_changed(true))
	_bind_desc(_opt_fps, "SET_DESC_MAX_FPS")
	fps_row.add_child(_opt_fps)

	var bright_pair: Dictionary = _add_slider_row(vbox, "", 0.65, 1.45, 0.05, "SET_DESC_BRIGHTNESS")
	_lbl_brightness_title = bright_pair["title"] as Label
	_sld_brightness = bright_pair["slider"] as HSlider
	_lbl_brightness = bright_pair["label"] as Label
	_sld_brightness.value_changed.connect(func(_val: float) -> void: _on_graphics_changed(true))

	_chk_hit_sparks = _add_check_row(vbox, "", "SET_DESC_HIT_SPARKS")
	_chk_hit_sparks.toggled.connect(_on_graphics_changed)

	return scroll_root

# ==============================================================================
# ВКЛАДКА 2: ЗВУК
# ==============================================================================
func _build_audio_tab() -> Control:
	var vbox: VBoxContainer = _create_tab_scroll("AudioTab")
	var scroll_root: Control = vbox.get_parent().get_parent() as Control

	_chk_mute = _add_check_row(vbox, "", "SET_DESC_AUDIO")
	_chk_mute.toggled.connect(_on_audio_changed)

	var master_pair: Dictionary = _add_slider_row(vbox, "", 0.0, 1.0, 0.01, "SET_DESC_AUDIO")
	_lbl_master_title = master_pair["title"] as Label
	_sld_master = master_pair["slider"] as HSlider
	_lbl_master = master_pair["label"] as Label
	_sld_master.value_changed.connect(func(_val: float) -> void: _on_audio_changed(true))

	var music_pair: Dictionary = _add_slider_row(vbox, "", 0.0, 1.0, 0.01, "SET_DESC_AUDIO")
	_lbl_music_title = music_pair["title"] as Label
	_sld_music = music_pair["slider"] as HSlider
	_lbl_music = music_pair["label"] as Label
	_sld_music.value_changed.connect(func(_val: float) -> void: _on_audio_changed(true))

	var sfx_pair: Dictionary = _add_slider_row(vbox, "", 0.0, 1.0, 0.01, "SET_DESC_AUDIO")
	_lbl_sfx_title = sfx_pair["title"] as Label
	_sld_sfx = sfx_pair["slider"] as HSlider
	_lbl_sfx = sfx_pair["label"] as Label
	_sld_sfx.value_changed.connect(func(_val: float) -> void: _on_audio_changed(true))

	return scroll_root

# ==============================================================================
# ВКЛАДКА 3: ІНТЕРФЕЙС
# ==============================================================================
func _build_ui_tab() -> Control:
	var vbox: VBoxContainer = _create_tab_scroll("InterfaceTab")
	var scroll_root: Control = vbox.get_parent().get_parent() as Control

	var text_row: HBoxContainer = _add_ink_row_box(vbox, Color(1.16, 1.05, 0.88, 0.56), "SET_DESC_TEXT_SIZE")
	_lbl_text_size = Label.new()
	_lbl_text_size.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_text_size.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	text_row.add_child(_lbl_text_size)

	_opt_text_size = OptionButton.new()
	_opt_text_size.custom_minimum_size = Vector2(220.0, 38.0)
	_opt_text_size.focus_mode = Control.FOCUS_NONE
	_opt_text_size.add_item("Normal", GameSettings.TextSizeOption.NORMAL)
	_opt_text_size.add_item("Large (+15%)", GameSettings.TextSizeOption.LARGE)
	_opt_text_size.item_selected.connect(_on_text_size_selected)
	_bind_desc(_opt_text_size, "SET_DESC_TEXT_SIZE")
	text_row.add_child(_opt_text_size)

	var hint_row: HBoxContainer = _add_ink_row_box(vbox, Color(1.18, 1.06, 0.88, 0.62), "SET_DESC_HUD_TOGGLES")
	_lbl_hud_hint = Label.new()
	_lbl_hud_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_hud_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_hud_hint.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	hint_row.add_child(_lbl_hud_hint)

	for item_def: Dictionary in UI_TOGGLE_DEFS:
		var prop_name: String = str(item_def["prop"])
		var chk: CheckButton = _add_check_row(vbox, "", "SET_DESC_HUD_TOGGLES")
		chk.toggled.connect(func(pressed_val: bool) -> void: _on_ui_toggle_changed(prop_name, pressed_val))
		_ui_checks[prop_name] = chk

	return scroll_root

# ==============================================================================
# ВКЛАДКА 4: КЕРУВАННЯ (Прив'язка клавіш ПК + Геймпад)
# ==============================================================================
func _build_controls_tab() -> Control:
	var vbox: VBoxContainer = _create_tab_scroll("ControlsTab")
	var scroll_root: Control = vbox.get_parent().get_parent() as Control

	# 1. Заголовок прив'язки клавіш + кнопка скидання клавіш (вирівняна по вертикалі з кнопками клавіш)
	var kb_hdr_margin: MarginContainer = MarginContainer.new()
	kb_hdr_margin.add_theme_constant_override("margin_left", 0)
	kb_hdr_margin.add_theme_constant_override("margin_right", 12)
	kb_hdr_margin.add_theme_constant_override("margin_top", 0)
	kb_hdr_margin.add_theme_constant_override("margin_bottom", 0)
	vbox.add_child(kb_hdr_margin)

	var kb_hdr_row: HBoxContainer = HBoxContainer.new()
	kb_hdr_row.add_theme_constant_override("separation", 18)
	kb_hdr_margin.add_child(kb_hdr_row)

	_lbl_keybinds_header = Label.new()
	_lbl_keybinds_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_keybinds_header.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UIPalette.style_section_title(_lbl_keybinds_header)
	kb_hdr_row.add_child(_lbl_keybinds_header)

	_btn_reset_keys = Button.new()
	_btn_reset_keys.custom_minimum_size = Vector2(190.0, 34.0)
	_btn_reset_keys.focus_mode = Control.FOCUS_NONE
	_btn_reset_keys.add_theme_font_size_override("font_size", 15)
	_btn_reset_keys.add_theme_stylebox_override("normal", _kb_style_normal)
	_btn_reset_keys.add_theme_stylebox_override("hover", _kb_style_hover)
	_btn_reset_keys.add_theme_stylebox_override("pressed", _kb_style_normal)
	_btn_reset_keys.add_theme_stylebox_override("focus", _kb_style_hover)
	_btn_reset_keys.pressed.connect(_on_reset_keys_pressed)
	_bind_desc(_btn_reset_keys, "SET_DESC_KEYBINDS")
	kb_hdr_row.add_child(_btn_reset_keys)

	# Рядки перепризначення клавіш
	for kb_def: Dictionary in KEYBIND_DEFS:
		var act_name: String = str(kb_def["action"])
		var row: HBoxContainer = _add_ink_row_box(vbox, Color(0.88, 0.85, 0.80, 0.40), "SET_DESC_KEYBINDS")

		var act_lbl: Label = Label.new()
		act_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		act_lbl.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
		row.add_child(act_lbl)
		_keybind_labels[act_name] = act_lbl

		var key_btn: Button = Button.new()
		key_btn.custom_minimum_size = Vector2(190.0, 34.0)
		key_btn.focus_mode = Control.FOCUS_NONE
		key_btn.add_theme_font_size_override("font_size", 14)
		key_btn.add_theme_stylebox_override("normal", _kb_style_normal)
		key_btn.add_theme_stylebox_override("hover", _kb_style_hover)
		key_btn.add_theme_stylebox_override("pressed", _kb_style_listening)
		key_btn.add_theme_stylebox_override("focus", _kb_style_hover)
		key_btn.pressed.connect(_on_keybind_button_pressed.bind(act_name))
		_bind_desc(key_btn, "SET_DESC_KEYBINDS")
		row.add_child(key_btn)
		_keybind_buttons[act_name] = key_btn

	vbox.add_child(HSeparator.new())

	# 2. Секція Геймпада
	_lbl_gamepad_header = Label.new()
	UIPalette.style_section_title(_lbl_gamepad_header)
	vbox.add_child(_lbl_gamepad_header)

	var status_row: HBoxContainer = _add_ink_row_box(vbox, Color(1.18, 1.06, 0.88, 0.62), "SET_DESC_GAMEPAD")
	_lbl_gamepad_status = Label.new()
	_lbl_gamepad_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_gamepad_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_gamepad_status.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	status_row.add_child(_lbl_gamepad_status)

	_chk_gamepad = _add_check_row(vbox, "", "SET_DESC_GAMEPAD")
	_chk_gamepad.toggled.connect(_on_controls_changed)

	_chk_vibration = _add_check_row(vbox, "", "SET_DESC_GAMEPAD")
	_chk_vibration.toggled.connect(_on_controls_changed)

	var dz_pair: Dictionary = _add_slider_row(vbox, "", 0.05, 0.50, 0.01, "SET_DESC_DEADZONE")
	_lbl_deadzone_title = dz_pair["title"] as Label
	_sld_deadzone = dz_pair["slider"] as HSlider
	_lbl_deadzone = dz_pair["label"] as Label
	_sld_deadzone.value_changed.connect(func(_val: float) -> void: _on_controls_changed(true))

	var legend_row: HBoxContainer = _add_ink_row_box(vbox, Color(0.92, 0.90, 0.86, 0.42), "SET_DESC_GAMEPAD")
	_lbl_controls_legend = Label.new()
	_lbl_controls_legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_controls_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_controls_legend.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	legend_row.add_child(_lbl_controls_legend)

	return scroll_root

## Миттєве оновлення всіх текстів вікна Налаштувань відповідно до активної мови
func _apply_localization() -> void:
	if _title_label != null:
		_title_label.text = LocalizationManager.t("SET_TITLE")
	if _tabs != null:
		_tabs.set_tab_title(0, LocalizationManager.t("SET_TAB_GAME"))
		_tabs.set_tab_title(1, LocalizationManager.t("SET_TAB_GRAPHICS"))
		_tabs.set_tab_title(2, LocalizationManager.t("SET_TAB_AUDIO"))
		_tabs.set_tab_title(3, LocalizationManager.t("SET_TAB_UI"))
		_tabs.set_tab_title(4, LocalizationManager.t("SET_TAB_CONTROLS"))
	if _desc_label != null:
		_desc_label.text = LocalizationManager.t(_current_desc_key) if not _current_desc_key.is_empty() else ""
	if _btn_reset != null:
		_btn_reset.text = LocalizationManager.t("SET_RESET_DEFAULTS")
	if _btn_save != null:
		_btn_save.text = LocalizationManager.t("SET_SAVE_CHANGES")
	if _btn_back != null:
		_btn_back.text = LocalizationManager.t("SET_BACK")
	if _corner_close != null:
		_corner_close.tooltip_text = LocalizationManager.t("UI_CLOSE_ESC")
	if _version_label != null:
		var ver: String = str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
		_version_label.text = LocalizationManager.tf("UI_VERSION_FMT", [ver], "версія: %s")

	# Вкладка 0: Гра
	if _lbl_language != null:
		_lbl_language.text = LocalizationManager.t("SET_LANGUAGE")
	if _chk_adaptive_hud != null:
		_chk_adaptive_hud.text = LocalizationManager.t("SET_ADAPTIVE_HUD")
	if _chk_tutorial_hints != null:
		_chk_tutorial_hints.text = LocalizationManager.t("SET_TUTORIAL_HINTS")
	if _chk_screen_shake != null:
		_chk_screen_shake.text = LocalizationManager.t("SET_SCREEN_SHAKE")
	if _lbl_auto_potion_header != null:
		_lbl_auto_potion_header.text = LocalizationManager.t("SET_AUTO_POTION_HEADER", "Авто-зілля (Панель 1–0)")
	if _lbl_auto_hp_title != null:
		_lbl_auto_hp_title.text = LocalizationManager.t("SET_AUTO_HP_THRESHOLD", "Поріг Авто-ХП (Здоров'я)")
	if _lbl_auto_mp_title != null:
		_lbl_auto_mp_title.text = LocalizationManager.t("SET_AUTO_MP_THRESHOLD", "Поріг Авто-МП (Мана)")
	if _lbl_promo_header != null:
		_lbl_promo_header.text = LocalizationManager.t("SET_PROMO_HEADER")
	if _input_promo != null:
		_input_promo.placeholder_text = LocalizationManager.t("SET_PROMO_PLACEHOLDER")
	if _btn_promo_redeem != null:
		_btn_promo_redeem.text = LocalizationManager.t("SET_PROMO_BTN")

	# Вкладка 1: Графіка
	if _lbl_window_mode != null:
		_lbl_window_mode.text = LocalizationManager.t("SET_WINDOW_MODE")
	if _opt_window_mode != null and _opt_window_mode.item_count >= 3:
		_opt_window_mode.set_item_text(0, LocalizationManager.t("SET_WIN_FULLSCREEN"))
		_opt_window_mode.set_item_text(1, LocalizationManager.t("SET_WIN_BORDERLESS"))
		_opt_window_mode.set_item_text(2, LocalizationManager.t("SET_WIN_WINDOWED"))
	if _lbl_resolution != null:
		_lbl_resolution.text = LocalizationManager.t("SET_RESOLUTION")
	if _chk_vsync != null:
		_chk_vsync.text = LocalizationManager.t("SET_VSYNC")
	if _lbl_fps != null:
		_lbl_fps.text = LocalizationManager.t("SET_MAX_FPS")
	if _opt_fps != null and _opt_fps.item_count > 0:
		_opt_fps.set_item_text(0, LocalizationManager.t("SET_FPS_UNLIMITED"))
	if _lbl_brightness_title != null:
		_lbl_brightness_title.text = LocalizationManager.t("SET_BRIGHTNESS")
	if _chk_hit_sparks != null:
		_chk_hit_sparks.text = LocalizationManager.t("SET_HIT_SPARKS")

	# Вкладка 2: Звук
	if _chk_mute != null:
		_chk_mute.text = LocalizationManager.t("SET_MUTE_ALL")
	if _lbl_master_title != null:
		_lbl_master_title.text = LocalizationManager.t("SET_VOL_MASTER")
	if _lbl_music_title != null:
		_lbl_music_title.text = LocalizationManager.t("SET_VOL_MUSIC")
	if _lbl_sfx_title != null:
		_lbl_sfx_title.text = LocalizationManager.t("SET_VOL_SFX")

	# Вкладка 3: Інтерфейс
	if _lbl_text_size != null:
		_lbl_text_size.text = LocalizationManager.t("SET_UI_TEXT_SIZE")
	if _opt_text_size != null and _opt_text_size.item_count >= 2:
		_opt_text_size.set_item_text(0, LocalizationManager.t("SET_TEXT_NORMAL"))
		_opt_text_size.set_item_text(1, LocalizationManager.t("SET_TEXT_LARGE"))
	if _lbl_hud_hint != null:
		_lbl_hud_hint.text = LocalizationManager.t("SET_HUD_HIDE_HINT")
	for item_def: Dictionary in UI_TOGGLE_DEFS:
		var prop_name: String = str(item_def["prop"])
		var loc_key: String = str(item_def["key"])
		var chk: CheckButton = _ui_checks.get(prop_name) as CheckButton
		if chk != null:
			chk.text = LocalizationManager.t(loc_key)

	# Вкладка 4: Керування
	if _lbl_keybinds_header != null:
		_lbl_keybinds_header.text = LocalizationManager.t("SET_KEYBINDS_HEADER")
	if _btn_reset_keys != null:
		_btn_reset_keys.text = LocalizationManager.t("SET_KEY_RESET_BTN")
	for kb_def: Dictionary in KEYBIND_DEFS:
		var act_name: String = str(kb_def["action"])
		var act_lbl: Label = _keybind_labels.get(act_name) as Label
		if act_lbl != null:
			act_lbl.text = LocalizationManager.t(str(kb_def["key"]))
	if _lbl_gamepad_header != null:
		_lbl_gamepad_header.text = LocalizationManager.t("SET_GAMEPAD_HEADER")
	if _chk_gamepad != null:
		_chk_gamepad.text = LocalizationManager.t("SET_GAMEPAD_ENABLE")
	if _chk_vibration != null:
		_chk_vibration.text = LocalizationManager.t("SET_GAMEPAD_VIBRO")
	if _lbl_deadzone_title != null:
		_lbl_deadzone_title.text = LocalizationManager.t("SET_GAMEPAD_DEADZONE")
	if _lbl_controls_legend != null:
		_lbl_controls_legend.text = LocalizationManager.t("SET_CONTROLS_LEGEND")
	_refresh_gamepad_label()

func _add_check_row(parent: VBoxContainer, caption: String, desc_key: String) -> CheckButton:
	var chk: CheckButton = CheckButton.new()
	chk.text = caption
	chk.custom_minimum_size = Vector2(0.0, 44.0)
	chk.focus_mode = Control.FOCUS_NONE
	_bind_desc(chk, desc_key)
	parent.add_child(chk)
	return chk

func _add_ink_row_box(parent: VBoxContainer, tint: Color = Color(0.88, 0.85, 0.80, 0.42), desc_key: String = "SET_DESC_DEFAULT") -> HBoxContainer:
	var panel: PanelContainer = PanelContainer.new()
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(TEX_SUBPANEL):
		st.texture = load(TEX_SUBPANEL) as Texture2D
	st.texture_margin_left = 14.0
	st.texture_margin_right = 14.0
	st.texture_margin_top = 10.0
	st.texture_margin_bottom = 10.0
	st.content_margin_left = 12.0
	st.content_margin_right = 12.0
	st.content_margin_top = 7.0
	st.content_margin_bottom = 7.0
	st.modulate_color = tint
	panel.add_theme_stylebox_override("panel", st)
	_bind_desc(panel, desc_key)
	parent.add_child(panel)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.custom_minimum_size = Vector2(0.0, 32.0)
	panel.add_child(row)
	return row

func _add_slider_row(parent: VBoxContainer, caption: String, min_v: float, max_v: float, step_v: float, desc_key: String) -> Dictionary:
	var row: HBoxContainer = _add_ink_row_box(parent, Color(0.88, 0.85, 0.80, 0.42), desc_key)

	var title_lbl: Label = Label.new()
	title_lbl.text = caption
	title_lbl.custom_minimum_size = Vector2(270.0, 0.0)
	title_lbl.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	row.add_child(title_lbl)

	var slider: HSlider = HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0.0, 32.0)
	slider.focus_mode = Control.FOCUS_NONE
	_bind_desc(slider, desc_key)
	row.add_child(slider)

	var value_lbl: Label = Label.new()
	value_lbl.custom_minimum_size = Vector2(68.0, 0.0)
	value_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	row.add_child(value_lbl)

	return {"title": title_lbl, "slider": slider, "label": value_lbl}

func _sync_controls_from_settings() -> void:
	if _settings == null:
		return

	_is_syncing_ui = true

	if _opt_language != null:
		_opt_language.selected = LocalizationManager.get_locale_index(_settings.language)
	_chk_adaptive_hud.button_pressed = _settings.adaptive_hud
	_chk_tutorial_hints.button_pressed = _settings.show_tutorial_hints
	_chk_screen_shake.button_pressed = _settings.screen_shake_enabled
	if _sld_auto_hp != null and _lbl_auto_hp != null:
		_sld_auto_hp.value = float(_settings.auto_hp_threshold_percent)
		_lbl_auto_hp.text = "< %d%%" % _settings.auto_hp_threshold_percent
	if _sld_auto_mp != null and _lbl_auto_mp != null:
		_sld_auto_mp.value = float(_settings.auto_mp_threshold_percent)
		_lbl_auto_mp.text = "< %d%%" % _settings.auto_mp_threshold_percent

	_opt_window_mode.selected = clampi(_settings.window_mode, 0, 2)
	_refresh_resolution_option()
	_chk_vsync.button_pressed = _settings.vsync

	var fps_idx: int = GameSettings.FPS_OPTIONS.find(_settings.max_fps)
	_opt_fps.selected = maxi(0, fps_idx)
	_sld_brightness.value = _settings.brightness
	_lbl_brightness.text = "%d%%" % int(roundf(_settings.brightness * 100.0))
	if _chk_hit_sparks != null:
		_chk_hit_sparks.button_pressed = _settings.show_hit_sparks

	_chk_mute.button_pressed = _settings.mute_all
	_sld_master.value = _settings.master_volume
	_sld_music.value = _settings.music_volume
	_sld_sfx.value = _settings.sfx_volume
	_update_volume_labels()

	if _opt_text_size != null:
		_opt_text_size.selected = clampi(_settings.text_size_mode, 0, 1)
	for key: Variant in _ui_checks.keys():
		var prop_name: String = str(key)
		var chk: CheckButton = _ui_checks[prop_name] as CheckButton
		if chk != null:
			chk.button_pressed = bool(_settings.get(prop_name))

	_chk_gamepad.button_pressed = _settings.gamepad_enabled
	_chk_vibration.button_pressed = _settings.gamepad_vibration
	_sld_deadzone.value = _settings.gamepad_deadzone
	_lbl_deadzone.text = "%d%%" % int(roundf(_settings.gamepad_deadzone * 100.0))
	_refresh_gamepad_label()
	_refresh_keybind_buttons()

	_is_syncing_ui = false

func _refresh_keybind_buttons() -> void:
	if _settings == null:
		return
	for kb_def: Dictionary in KEYBIND_DEFS:
		var act_name: String = str(kb_def["action"])
		var btn: Button = _keybind_buttons.get(act_name) as Button
		if btn == null:
			continue
		var is_listening: bool = (_rebinding_action == act_name)
		if is_listening:
			btn.text = LocalizationManager.t("SET_KEY_PRESS_PROMPT")
			btn.add_theme_stylebox_override("normal", _kb_style_listening)
			btn.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
		else:
			btn.text = _settings.get_action_key_label(act_name)
			btn.add_theme_stylebox_override("normal", _kb_style_normal)
			btn.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)

func _on_keybind_button_pressed(act_name: String) -> void:
	if _rebinding_action == act_name:
		_cancel_rebinding()
		return
	_rebinding_action = act_name
	_refresh_keybind_buttons()

func _on_reset_keys_pressed() -> void:
	if _settings == null:
		return
	_rebinding_action = ""
	_settings.reset_key_bindings()
	_refresh_keybind_buttons()
	_mark_dirty()

func _update_volume_labels() -> void:
	if _lbl_master != null and _sld_master != null:
		_lbl_master.text = "%d%%" % int(roundf(_sld_master.value * 100.0))
	if _lbl_music != null and _sld_music != null:
		_lbl_music.text = "%d%%" % int(roundf(_sld_music.value * 100.0))
	if _lbl_sfx != null and _sld_sfx != null:
		_lbl_sfx.text = "%d%%" % int(roundf(_sld_sfx.value * 100.0))

func _refresh_gamepad_label() -> void:
	if _lbl_gamepad_status != null and _settings != null:
		_lbl_gamepad_status.text = _settings.get_connected_gamepad_summary()

func _on_joy_connection_changed(_device_id: int, _connected: bool) -> void:
	_refresh_gamepad_label()

func _mark_dirty() -> void:
	if _settings == null:
		return
	_has_unsaved_changes = (_settings.to_dict() != _initial_snapshot)
	_update_save_button_state()

## Кнопка «Зберегти зміни» приглушена, доки нічого не змінено (як «Підтвердити» у KCD2)
func _update_save_button_state() -> void:
	if _btn_save == null:
		return
	_btn_save.disabled = not _has_unsaved_changes
	if _has_unsaved_changes:
		_btn_save.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
		_btn_save.modulate = Color.WHITE
	else:
		_btn_save.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
		_btn_save.modulate = Color(0.76, 0.74, 0.70, 0.55)

func _on_language_selected(index: int) -> void:
	if _is_syncing_ui or _settings == null:
		return
	var clamped: int = clampi(index, 0, LocalizationManager.SUPPORTED_LOCALES.size() - 1)
	var chosen_code: String = str(LocalizationManager.SUPPORTED_LOCALES[clamped]["code"])
	_settings.language = chosen_code
	_settings.apply_language()
	_settings.settings_changed.emit()
	_mark_dirty()

func _on_game_options_changed(_val: bool) -> void:
	if _is_syncing_ui or _settings == null:
		return
	_settings.adaptive_hud = _chk_adaptive_hud.button_pressed
	_settings.show_tutorial_hints = _chk_tutorial_hints.button_pressed
	_settings.screen_shake_enabled = _chk_screen_shake.button_pressed
	_settings.settings_changed.emit()
	_mark_dirty()

func _on_auto_potion_thresholds_changed() -> void:
	if _is_syncing_ui or _settings == null:
		return
	if _sld_auto_hp != null and _lbl_auto_hp != null:
		_settings.auto_hp_threshold_percent = clampi(int(roundf(_sld_auto_hp.value)), 10, 95)
		_lbl_auto_hp.text = "< %d%%" % _settings.auto_hp_threshold_percent
	if _sld_auto_mp != null and _lbl_auto_mp != null:
		_settings.auto_mp_threshold_percent = clampi(int(roundf(_sld_auto_mp.value)), 10, 95)
		_lbl_auto_mp.text = "< %d%%" % _settings.auto_mp_threshold_percent
	_settings.settings_changed.emit()
	_mark_dirty()

func _on_promo_redeem_pressed() -> void:
	if _input_promo == null or _lbl_promo_status == null:
		return
	var promo_mgr: PromoCodeManager = PromoCodeManager.get_instance()
	if promo_mgr == null:
		return
	var result: Dictionary = promo_mgr.redeem_code(_input_promo.text)
	var is_ok: bool = bool(result.get("ok", false))
	_lbl_promo_status.text = str(result.get("message", ""))
	_lbl_promo_status.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE if is_ok else UIPalette.STAT_NEGATIVE)
	_lbl_promo_status.show()
	if is_ok:
		_input_promo.text = ""
		_input_promo.release_focus()

## Синхронізує список роздільності: у «Віконному» — вільний вибір, у «Повному екрані / Без рамок» — реальна роздільність монітора
func _refresh_resolution_option() -> void:
	if _opt_resolution == null or _settings == null:
		return
	var base_count: int = GameSettings.RESOLUTIONS.size()
	while _opt_resolution.item_count > base_count:
		_opt_resolution.remove_item(_opt_resolution.item_count - 1)

	var is_windowed: bool = (_settings.window_mode == GameSettings.WindowModeOption.WINDOWED)
	_opt_resolution.disabled = not is_windowed

	if is_windowed:
		_opt_resolution.selected = clampi(_settings.resolution_index, 0, base_count - 1)
		return

	var screen_idx: int = DisplayServer.window_get_current_screen()
	var native_res: Vector2i = DisplayServer.screen_get_size(screen_idx)
	var match_idx: int = GameSettings.RESOLUTIONS.find(native_res)
	if match_idx >= 0:
		_opt_resolution.selected = match_idx
	elif native_res.x > 0 and native_res.y > 0:
		_opt_resolution.add_item("%d × %d" % [native_res.x, native_res.y])
		_opt_resolution.selected = _opt_resolution.item_count - 1
	else:
		_opt_resolution.selected = clampi(_settings.resolution_index, 0, base_count - 1)

func _on_graphics_changed(_val: bool) -> void:
	if _is_syncing_ui or _settings == null:
		return
	var prev_mode: int = _settings.window_mode
	_settings.window_mode = clampi(_opt_window_mode.selected, 0, 2)

	if _settings.window_mode == GameSettings.WindowModeOption.WINDOWED:
		if prev_mode != GameSettings.WindowModeOption.WINDOWED:
			# Повертаємо стандартний список і перевіряємо, щоб збережена віконна роздільність комфортно влазила в екран
			var saved_idx: int = clampi(_settings.resolution_index, 0, GameSettings.RESOLUTIONS.size() - 1)
			var saved_res: Vector2i = GameSettings.RESOLUTIONS[saved_idx]
			var usable: Rect2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
			if saved_res.x > usable.size.x - 16 or saved_res.y > usable.size.y - 44:
				var dm: Node = get_node_or_null("/root/DisplayManager")
				if dm != null and dm.has_method("get_best_windowed_resolution"):
					var best_res: Vector2i = dm.call("get_best_windowed_resolution") as Vector2i
					var best_idx: int = GameSettings.RESOLUTIONS.find(best_res)
					if best_idx >= 0:
						_settings.resolution_index = best_idx
			_is_syncing_ui = true
			_refresh_resolution_option()
			_is_syncing_ui = false
		else:
			_settings.resolution_index = clampi(_opt_resolution.selected, 0, GameSettings.RESOLUTIONS.size() - 1)
	else:
		_is_syncing_ui = true
		_refresh_resolution_option()
		_is_syncing_ui = false

	_settings.vsync = _chk_vsync.button_pressed
	var selected_fps_idx: int = clampi(_opt_fps.selected, 0, GameSettings.FPS_OPTIONS.size() - 1)
	_settings.max_fps = GameSettings.FPS_OPTIONS[selected_fps_idx]
	_settings.brightness = float(_sld_brightness.value)
	_lbl_brightness.text = "%d%%" % int(roundf(_settings.brightness * 100.0))
	if _chk_hit_sparks != null:
		_settings.show_hit_sparks = _chk_hit_sparks.button_pressed
	_settings.apply_graphics()
	_settings.settings_changed.emit()
	_mark_dirty()

func _on_audio_changed(_val: bool) -> void:
	if _is_syncing_ui or _settings == null:
		return
	_settings.mute_all = _chk_mute.button_pressed
	_settings.master_volume = float(_sld_master.value)
	_settings.music_volume = float(_sld_music.value)
	_settings.sfx_volume = float(_sld_sfx.value)
	_update_volume_labels()
	_settings.apply_audio()
	_settings.settings_changed.emit()
	_mark_dirty()

func _on_text_size_selected(index: int) -> void:
	if _is_syncing_ui or _settings == null:
		return
	_settings.text_size_mode = clampi(index, 0, 1)
	UIPalette.apply_current_text_scale(self)
	_settings.settings_changed.emit()
	_mark_dirty()

func _on_ui_toggle_changed(prop_name: String, pressed_val: bool) -> void:
	if _is_syncing_ui or _settings == null:
		return
	_settings.set(prop_name, pressed_val)
	_settings.settings_changed.emit()
	_mark_dirty()

func _on_controls_changed(_val: bool) -> void:
	if _is_syncing_ui or _settings == null:
		return
	_settings.gamepad_enabled = _chk_gamepad.button_pressed
	_settings.gamepad_vibration = _chk_vibration.button_pressed
	_settings.gamepad_deadzone = float(_sld_deadzone.value)
	_lbl_deadzone.text = "%d%%" % int(roundf(_settings.gamepad_deadzone * 100.0))
	_settings.setup_input_bindings()
	_settings.settings_changed.emit()
	_mark_dirty()

func _on_reset_pressed() -> void:
	if _settings == null or _confirm_dialog == null:
		return
	_confirm_dialog.open_confirm(
		LocalizationManager.t("SET_RESET_TITLE"),
		LocalizationManager.t("SET_RESET_BODY"),
		LocalizationManager.t("SET_RESET_BTN"),
		_confirm_reset_defaults,
		LocalizationManager.t("UI_CANCEL"),
		true
	)

func _confirm_reset_defaults() -> void:
	if _settings == null:
		return
	_rebinding_action = ""
	_settings.reset_to_defaults(false)
	_sync_controls_from_settings()
	_mark_dirty()
