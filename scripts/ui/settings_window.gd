extends Control
class_name SettingsWindow

## Сигнал закриття вікна налаштувань
signal closed

const TEX_SUBPANEL: String = "res://ui/sprites/subpanel_ink.png"

var _settings: GameSettings = null
var _is_syncing_ui: bool = false
var _initial_snapshot: Dictionary = {}
var _has_unsaved_changes: bool = false
var _confirm_dialog: ConfirmDialog = null

# Елементи вкладки "Графіка"
var _chk_fullscreen: CheckButton = null
var _opt_resolution: OptionButton = null
var _chk_vsync: CheckButton = null
var _opt_fps: OptionButton = null

# Елементи вкладки "Звук"
var _chk_mute: CheckButton = null
var _sld_master: HSlider = null
var _lbl_master: Label = null
var _sld_music: HSlider = null
var _lbl_music: Label = null
var _sld_sfx: HSlider = null
var _lbl_sfx: Label = null

# Елементи вкладки "Інтерфейс"
var _ui_checks: Dictionary = {}

# Елементи вкладки "Керування / Геймпад"
var _lbl_gamepad_status: Label = null
var _chk_gamepad: CheckButton = null
var _chk_vibration: CheckButton = null
var _sld_deadzone: HSlider = null
var _lbl_deadzone: Label = null

func _ready() -> void:
	name = "SettingsWindow"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_settings = GameSettings.get_instance()
	_build_ui()
	_sync_controls_from_settings()

	if not Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.connect(_on_joy_connection_changed)

	hide()

## Відкриття вікна налаштувань із фіксацією знімка поточних значень (для відкату незбережених змін)
func open_settings() -> void:
	_settings = GameSettings.get_instance()
	if _settings != null:
		_initial_snapshot = _settings.to_dict()
	_has_unsaved_changes = false
	_sync_controls_from_settings()
	show()

## Запит на закриття через хрестик або Esc: якщо є незбережені зміни — питає підтвердження
func request_close() -> void:
	if _confirm_dialog != null and _confirm_dialog.visible:
		_confirm_dialog.close_dialog()
		return
	if _has_unsaved_changes and _confirm_dialog != null:
		_confirm_dialog.open_confirm(
			"НЕЗБЕРЕЖЕНІ НАЛАШТУВАННЯ",
			"Ви змінили параметри, але ще не зберегли їх.\nЗберегти зміни чи вийти та повернути попередні налаштування?",
			"Зберегти і вийти",
			_save_and_close,
			"Скасувати",
			false,
			"",
			"Не зберігати",
			_discard_and_close
		)
		return
	close_settings()

## Обробка клавіші Esc/B: спершу закриває діалог підтвердження, інакше викликає request_close()
func handle_cancel_input() -> bool:
	if not visible:
		return false
	request_close()
	return true

## Негайне збереження налаштувань на диск і закриття вікна
func _save_and_close() -> void:
	if _settings != null:
		_settings.save_settings()
		_initial_snapshot = _settings.to_dict()
	_has_unsaved_changes = false
	close_settings()

## Відкат усіх змінених параметрів до знімка на момент відкриття і закриття вікна
func _discard_and_close() -> void:
	if _settings != null and not _initial_snapshot.is_empty():
		_settings.from_dict(_initial_snapshot, true)
	_has_unsaved_changes = false
	close_settings()

## Примусове закриття вікна налаштувань (без діалогу)
func close_settings() -> void:
	if _confirm_dialog != null:
		_confirm_dialog.close_dialog()
	hide()
	closed.emit()

func _build_ui() -> void:
	# Спокійний теплий вугільно-тушевий фон на весь екран із палітри UIPalette
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(UIPalette.INK_DEEP, 0.97)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	# Зовнішні відступи по периметру екрана
	var outer_margin: MarginContainer = MarginContainer.new()
	outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 36)
	outer_margin.add_theme_constant_override("margin_right", 36)
	outer_margin.add_theme_constant_override("margin_top", 36)
	outer_margin.add_theme_constant_override("margin_bottom", 32)
	outer_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(outer_margin)

	# Адаптивна центральна колонка: заповнює всю висоту й комфортно центрується на 16:9, Ultrawide та iPad
	var columns_hbox: HBoxContainer = HBoxContainer.new()
	columns_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_margin.add_child(columns_hbox)

	var left_pad: Control = Control.new()
	left_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_pad.size_flags_stretch_ratio = 0.16
	columns_hbox.add_child(left_pad)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_stretch_ratio = 0.68
	root_vbox.add_theme_constant_override("separation", 16)
	columns_hbox.add_child(root_vbox)

	var right_pad: Control = Control.new()
	right_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_pad.size_flags_stretch_ratio = 0.16
	columns_hbox.add_child(right_pad)

	# Заголовок на весь екран
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vbox.add_child(header)

	var title: Label = Label.new()
	title.text = "НАЛАШТУВАННЯ"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	header.add_child(title)

	# Вкладки налаштувань (Ink-Wash вкладки з game_theme.tres)
	var tabs: TabContainer = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.tab_alignment = TabBar.ALIGNMENT_CENTER
	root_vbox.add_child(tabs)

	tabs.add_child(_build_graphics_tab())
	tabs.add_child(_build_audio_tab())
	tabs.add_child(_build_ui_tab())
	tabs.add_child(_build_controls_tab())
	tabs.set_tab_title(0, "ГРАФІКА")
	tabs.set_tab_title(1, "ЗВУК")
	tabs.set_tab_title(2, "ІНТЕРФЕЙС")
	tabs.set_tab_title(3, "КЕРУВАННЯ ТА ГЕЙМПАД")

	root_vbox.add_child(HSeparator.new())

	# Нижня панель кнопок
	var footer: HBoxContainer = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 16)
	root_vbox.add_child(footer)

	var btn_reset: Button = Button.new()
	btn_reset.text = "Скинути за замовчуванням"
	btn_reset.custom_minimum_size = Vector2(260.0, 48.0)
	btn_reset.focus_mode = Control.FOCUS_NONE
	btn_reset.pressed.connect(_on_reset_pressed)
	footer.add_child(btn_reset)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)

	var btn_close: Button = Button.new()
	btn_close.text = "Зберегти і закрити"
	btn_close.custom_minimum_size = Vector2(240.0, 48.0)
	btn_close.focus_mode = Control.FOCUS_NONE
	btn_close.pressed.connect(_save_and_close)
	footer.add_child(btn_close)

	# Хрестик закриття у самому верхньому правому куті екрана Налаштувань (перевіряє незбережені зміни)
	var corner_close: Button = UIPalette.create_close_button(30.0, "Закрити [Esc]")
	corner_close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	corner_close.anchor_left = 1.0
	corner_close.anchor_right = 1.0
	corner_close.anchor_top = 0.0
	corner_close.anchor_bottom = 0.0
	corner_close.offset_right = -20.0
	corner_close.offset_left = -50.0
	corner_close.offset_top = 18.0
	corner_close.offset_bottom = 48.0
	corner_close.pressed.connect(request_close)
	add_child(corner_close)

	_confirm_dialog = ConfirmDialog.new()
	add_child(_confirm_dialog)

func _create_tab_scroll(tab_title: String) -> VBoxContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = tab_title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	scroll.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)
	return vbox

func _build_graphics_tab() -> Control:
	var vbox: VBoxContainer = _create_tab_scroll("Графіка")
	var scroll_root: Control = vbox.get_parent().get_parent() as Control

	_chk_fullscreen = _add_check_row(vbox, "Повноекранний режим (клавіша F11)")
	_chk_fullscreen.toggled.connect(_on_graphics_changed)

	# Роздільна здатність у м'якому тушевому рядку
	var res_row: HBoxContainer = _add_ink_row_box(vbox)
	var res_lbl: Label = Label.new()
	res_lbl.text = "Роздільна здатність (у віконному режимі)"
	res_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_lbl.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	res_row.add_child(res_lbl)

	_opt_resolution = OptionButton.new()
	_opt_resolution.custom_minimum_size = Vector2(190.0, 38.0)
	_opt_resolution.focus_mode = Control.FOCUS_NONE
	for res: Vector2i in GameSettings.RESOLUTIONS:
		_opt_resolution.add_item("%d × %d" % [res.x, res.y])
	_opt_resolution.item_selected.connect(func(_idx: int) -> void: _on_graphics_changed(true))
	res_row.add_child(_opt_resolution)

	_chk_vsync = _add_check_row(vbox, "Вертикальна синхронізація (VSync)")
	_chk_vsync.toggled.connect(_on_graphics_changed)

	# Ліміт FPS
	var fps_row: HBoxContainer = _add_ink_row_box(vbox)
	var fps_lbl: Label = Label.new()
	fps_lbl.text = "Обмеження кадрів (Макс. FPS)"
	fps_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fps_lbl.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	fps_row.add_child(fps_lbl)

	_opt_fps = OptionButton.new()
	_opt_fps.custom_minimum_size = Vector2(190.0, 38.0)
	_opt_fps.focus_mode = Control.FOCUS_NONE
	for fps_val: int in GameSettings.FPS_OPTIONS:
		_opt_fps.add_item("Без обмежень" if fps_val == 0 else ("%d FPS" % fps_val))
	_opt_fps.item_selected.connect(func(_idx: int) -> void: _on_graphics_changed(true))
	fps_row.add_child(_opt_fps)

	return scroll_root

func _build_audio_tab() -> Control:
	var vbox: VBoxContainer = _create_tab_scroll("Звук")
	var scroll_root: Control = vbox.get_parent().get_parent() as Control

	_chk_mute = _add_check_row(vbox, "Вимкнути весь звук")
	_chk_mute.toggled.connect(_on_audio_changed)

	var master_pair: Dictionary = _add_slider_row(vbox, "Загальна гучність", 0.0, 1.0, 0.01)
	_sld_master = master_pair["slider"] as HSlider
	_lbl_master = master_pair["label"] as Label
	_sld_master.value_changed.connect(func(_val: float) -> void: _on_audio_changed(true))

	var music_pair: Dictionary = _add_slider_row(vbox, "Музика", 0.0, 1.0, 0.01)
	_sld_music = music_pair["slider"] as HSlider
	_lbl_music = music_pair["label"] as Label
	_sld_music.value_changed.connect(func(_val: float) -> void: _on_audio_changed(true))

	var sfx_pair: Dictionary = _add_slider_row(vbox, "Звукові ефекти (SFX)", 0.0, 1.0, 0.01)
	_sld_sfx = sfx_pair["slider"] as HSlider
	_lbl_sfx = sfx_pair["label"] as Label
	_sld_sfx.value_changed.connect(func(_val: float) -> void: _on_audio_changed(true))

	return scroll_root

func _build_ui_tab() -> Control:
	var vbox: VBoxContainer = _create_tab_scroll("Інтерфейс")
	var scroll_root: Control = vbox.get_parent().get_parent() as Control

	var hint_row: HBoxContainer = _add_ink_row_box(vbox, Color(1.18, 1.06, 0.88, 0.62))
	var hint: Label = Label.new()
	hint.text = "Гаряча клавіша сховати/показати весь інтерфейс: F9 (або Alt+H / L3 на геймпаді)"
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	hint_row.add_child(hint)

	var ui_items: Array[Dictionary] = [
		{"key": "show_damage_dealt", "label": "Показувати цифри нанесеної шкоди (ворогам)"},
		{"key": "show_damage_taken", "label": "Показувати цифри отриманої шкоди (гравцю)"},
		{"key": "show_heal_numbers", "label": "Показувати цифри лікування (+ХП)"},
		{"key": "show_evade_text", "label": "Показувати написи ухилення (УХИЛЕННЯ)"},
		{"key": "show_hud_health_bar", "label": "Показувати панель героя (HP / MP / Рівень) у лівому куті"},
		{"key": "show_overhead_health_bar", "label": "Показувати смужку ХП над головою гравця"},
		{"key": "show_hud_info_bar", "label": "Показувати годинник і нижню шкалу досвіду (XP)"},
		{"key": "show_inventory_button", "label": "Показувати нижні кнопки HUD (Інвентар / Кодекс / Меню)"},
		{"key": "show_enemy_bars", "label": "Показувати імена та смужки ХП над ворогами"},
		{"key": "show_fps_counter", "label": "Показувати лічильник FPS"},
		{"key": "force_touch_controls", "label": "Примусово показувати сенсорні кнопки (Android/iOS тест)"}
	]

	for item_def: Dictionary in ui_items:
		var key: String = str(item_def["key"])
		var caption: String = str(item_def["label"])
		var chk: CheckButton = _add_check_row(vbox, caption)
		chk.toggled.connect(func(pressed_val: bool) -> void: _on_ui_toggle_changed(key, pressed_val))
		_ui_checks[key] = chk

	return scroll_root

func _build_controls_tab() -> Control:
	var vbox: VBoxContainer = _create_tab_scroll("ControlsTab")
	var scroll_root: Control = vbox.get_parent().get_parent() as Control

	var status_row: HBoxContainer = _add_ink_row_box(vbox, Color(1.18, 1.06, 0.88, 0.62))
	_lbl_gamepad_status = Label.new()
	_lbl_gamepad_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_gamepad_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_gamepad_status.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	status_row.add_child(_lbl_gamepad_status)

	_chk_gamepad = _add_check_row(vbox, "Увімкнути керування геймпадом (Xbox / PlayStation / Bluetooth)")
	_chk_gamepad.toggled.connect(_on_controls_changed)

	_chk_vibration = _add_check_row(vbox, "Вібрація геймпада під час ударів")
	_chk_vibration.toggled.connect(_on_controls_changed)

	var dz_pair: Dictionary = _add_slider_row(vbox, "Мертва зона стіка", 0.05, 0.50, 0.01)
	_sld_deadzone = dz_pair["slider"] as HSlider
	_lbl_deadzone = dz_pair["label"] as Label
	_sld_deadzone.value_changed.connect(func(_val: float) -> void: _on_controls_changed(true))

	vbox.add_child(HSeparator.new())

	var legend_row: HBoxContainer = _add_ink_row_box(vbox, Color(0.92, 0.90, 0.86, 0.48))
	var legend: Label = Label.new()
	legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legend.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	legend.text = (
		"Схема керування (ПК  |  Геймпад):\n"
		+ "• Рух:  A / D або Стрілки  |  Лівий стік / D-Pad\n"
		+ "• Атака:  ЛКМ (поза UI)  |  X / Square або RB / R1\n"
		+ "• Підняти / Дія:  E  |  A / Cross\n"
		+ "• Інвентар:  I  |  Y / Triangle або Select\n"
		+ "• Кодекс / Колекція:  K  (або кнопка у нижньому HUD)\n"
		+ "• Меню / Назад:  Esc  |  Start або B / Circle\n"
		+ "• Сховати / Показати весь UI:  F9 (Alt+H)  |  L3 (натиснути лівий стік)\n"
		+ "• Повний екран:  F11   |   Адмін-панель:  F1"
	)
	legend_row.add_child(legend)

	return scroll_root

func _add_check_row(parent: VBoxContainer, caption: String) -> CheckButton:
	var chk: CheckButton = CheckButton.new()
	chk.text = caption
	chk.custom_minimum_size = Vector2(0.0, 46.0)
	chk.focus_mode = Control.FOCUS_NONE
	parent.add_child(chk)
	return chk

func _add_ink_row_box(parent: VBoxContainer, tint: Color = Color(0.88, 0.85, 0.80, 0.42)) -> HBoxContainer:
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
	st.content_margin_top = 8.0
	st.content_margin_bottom = 8.0
	st.modulate_color = tint
	panel.add_theme_stylebox_override("panel", st)
	parent.add_child(panel)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.custom_minimum_size = Vector2(0.0, 32.0)
	panel.add_child(row)
	return row

func _add_slider_row(parent: VBoxContainer, caption: String, min_v: float, max_v: float, step_v: float) -> Dictionary:
	var row: HBoxContainer = _add_ink_row_box(parent)

	var title_lbl: Label = Label.new()
	title_lbl.text = caption
	title_lbl.custom_minimum_size = Vector2(260.0, 0.0)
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
	row.add_child(slider)

	var value_lbl: Label = Label.new()
	value_lbl.custom_minimum_size = Vector2(68.0, 0.0)
	value_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	row.add_child(value_lbl)

	return {"slider": slider, "label": value_lbl}

func _sync_controls_from_settings() -> void:
	if _settings == null:
		return

	_is_syncing_ui = true

	_chk_fullscreen.button_pressed = _settings.fullscreen
	_opt_resolution.selected = clampi(_settings.resolution_index, 0, GameSettings.RESOLUTIONS.size() - 1)
	_chk_vsync.button_pressed = _settings.vsync

	var fps_idx: int = GameSettings.FPS_OPTIONS.find(_settings.max_fps)
	_opt_fps.selected = maxi(0, fps_idx)

	_chk_mute.button_pressed = _settings.mute_all
	_sld_master.value = _settings.master_volume
	_sld_music.value = _settings.music_volume
	_sld_sfx.value = _settings.sfx_volume
	_update_volume_labels()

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

	_is_syncing_ui = false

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

func _on_graphics_changed(_val: bool) -> void:
	if _is_syncing_ui or _settings == null:
		return
	_settings.fullscreen = _chk_fullscreen.button_pressed
	_settings.resolution_index = _opt_resolution.selected
	_settings.vsync = _chk_vsync.button_pressed
	var selected_fps_idx: int = clampi(_opt_fps.selected, 0, GameSettings.FPS_OPTIONS.size() - 1)
	_settings.max_fps = GameSettings.FPS_OPTIONS[selected_fps_idx]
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
		"СКИНУТИ НАЛАШТУВАННЯ?",
		"Ви впевнені, що хочете скинути всі параметри графіки, звуку, інтерфейсу та керування до стандартних значень?",
		"Скинути",
		_confirm_reset_defaults,
		"Скасувати",
		true
	)

func _confirm_reset_defaults() -> void:
	if _settings == null:
		return
	_settings.reset_to_defaults(false)
	_sync_controls_from_settings()
	_mark_dirty()
