extends CanvasLayer

## Шлях до сцени ворога для спавну через Адмін-панель
const DEFAULT_ENEMY_SCENE_PATH: String = "res://scenes/entities/enemy.tscn"
## Інтервал оновлення рядка статусу гравця (у секундах)
const STATUS_REFRESH_INTERVAL: float = 0.25

const TEX_PANEL_INK: String = "res://ui/sprites/panel_ink.png"
const TEX_SUBPANEL_INK: String = "res://ui/sprites/subpanel_ink.png"
const TEX_BTN_SQ_NORMAL: String = "res://ui/sprites/btn_ink_sq_normal.png"
const TEX_BTN_SQ_HOVER: String = "res://ui/sprites/btn_ink_sq_hover.png"
const TEX_BTN_SQ_ACTIVE: String = "res://ui/sprites/btn_ink_sq_active.png"
const TEX_BTN_SQ_DANGER: String = "res://ui/sprites/btn_ink_sq_danger.png"

var _root_panel: PanelContainer = null
var _status_hp_lbl: Label = null
var _status_lvl_lbl: Label = null
var _status_combat_lbl: Label = null
var _status_currency_lbl: Label = null
var _status_pos_lbl: Label = null
var _status_time_lbl: Label = null
var _level_spin: SpinBox = null
var _log_output: RichTextLabel = null
var _command_input: LineEdit = null
var _btn_autosave_toggle: Button = null
var _btn_god_toggle: Button = null
var _btn_invis_toggle: Button = null
var _confirm_dialog: ConfirmDialog = null
var _btn_norm_style: StyleBoxTexture = null
var _btn_hov_style: StyleBoxTexture = null
var _btn_press_style: StyleBoxTexture = null
var _btn_danger_norm: StyleBoxTexture = null
var _btn_danger_hov: StyleBoxTexture = null
var _is_open: bool = false
var _status_timer: float = 0.0

var _command_history: Array[String] = []
var _history_index: int = -1

func _ready() -> void:
	# У релізних білдах Адмін-панель [F1] повністю вимкнена (активна лише в редакторі та debug-збірках)
	if not OS.is_debug_build():
		set_process(false)
		set_process_input(false)
		set_process_unhandled_input(false)
		return
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_set_panel_visible(false)

func _process(delta: float) -> void:
	if not _is_open:
		return

	_status_timer += delta
	if _status_timer >= STATUS_REFRESH_INTERVAL:
		_status_timer = 0.0
		_refresh_player_status()

func _input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.physical_keycode == KEY_F1:
			_set_panel_visible(not _is_open)
			get_viewport().set_input_as_handled()
			return

		if _confirm_dialog != null and _confirm_dialog.visible and key_event.pressed and key_event.physical_keycode == KEY_ESCAPE:
			_confirm_dialog.close_dialog()
			get_viewport().set_input_as_handled()
			return

		if _is_open and _command_input != null and _command_input.has_focus() and key_event.pressed:
			if key_event.physical_keycode == KEY_UP:
				_navigate_history(-1)
				get_viewport().set_input_as_handled()
			elif key_event.physical_keycode == KEY_DOWN:
				_navigate_history(1)
				get_viewport().set_input_as_handled()
			elif key_event.physical_keycode == KEY_ESCAPE:
				_command_input.release_focus()
				get_viewport().set_input_as_handled()

## Увімкнення або приховування Адмін-панелі
func _set_panel_visible(visible_state: bool) -> void:
	_is_open = visible_state
	if _root_panel != null:
		_root_panel.visible = _is_open
	if not _is_open and _confirm_dialog != null:
		_confirm_dialog.close_dialog()

	if _command_input != null:
		_command_input.release_focus()
	if _level_spin != null:
		var spin_edit: LineEdit = _level_spin.get_line_edit()
		if spin_edit != null:
			spin_edit.release_focus()

	if _is_open:
		_refresh_player_status()
		_sync_level_spin_from_player()
		_sync_autosave_button()
		_sync_dev_mode_buttons()

## Побудова акуратної девелоперської Адмін-панелі з фіксованою версткою (жодні кнопки не стрибають!)
func _build_ui() -> void:
	_init_admin_styles()

	_root_panel = PanelContainer.new()
	_root_panel.name = "AdminPanelContainer"
	_root_panel.position = Vector2(18.0, 120.0)
	_root_panel.custom_minimum_size = Vector2(660.0, 616.0)
	_root_panel.size = Vector2(660.0, 616.0)
	_root_panel.mouse_filter = Control.MOUSE_FILTER_STOP

	var root_style: StyleBoxTexture = _make_tex_style(TEX_PANEL_INK, 36.0, 64.0, 36.0, 36.0, 22.0, 20.0)
	_root_panel.add_theme_stylebox_override("panel", root_style)
	add_child(_root_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_root_panel.add_child(vbox)

	# 1. Заголовок
	var title_bar: HBoxContainer = HBoxContainer.new()
	vbox.add_child(title_bar)

	var title_label: Label = Label.new()
	title_label.text = "АДМІН-ПАНЕЛЬ [F1]"
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_font_size_override("font_size", 18)
	title_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	title_bar.add_child(title_label)

	var title_pad: Control = Control.new()
	title_pad.custom_minimum_size = Vector2(24.0, 0.0)
	title_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_bar.add_child(title_pad)

	# 2. Фіксована 2-рядна картка статусу у рваній тушевій підкладці (верстка не стрибає ніколи)
	var status_box: PanelContainer = PanelContainer.new()
	status_box.custom_minimum_size = Vector2(0.0, 58.0)
	status_box.clip_contents = true
	var st_box_style: StyleBoxTexture = _make_tex_style(TEX_SUBPANEL_INK, 14.0, 10.0, 14.0, 10.0, 12.0, 8.0, Color(0.90, 0.88, 0.85, 0.90))
	status_box.add_theme_stylebox_override("panel", st_box_style)
	vbox.add_child(status_box)

	var status_grid: GridContainer = GridContainer.new()
	status_grid.columns = 3
	status_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_grid.add_theme_constant_override("h_separation", 10)
	status_grid.add_theme_constant_override("v_separation", 4)
	status_box.add_child(status_grid)

	_status_hp_lbl = _create_status_cell(status_grid, "HP: —", UIPalette.STAT_NEGATIVE)
	_status_lvl_lbl = _create_status_cell(status_grid, "Рівень: —", UIPalette.GOLD_BRIGHT)
	_status_combat_lbl = _create_status_cell(status_grid, "Шкода: —", UIPalette.TEXT_PRIMARY)
	_status_currency_lbl = _create_status_cell(status_grid, "Золото: —", UIPalette.CURRENCY_GOLD)
	_status_pos_lbl = _create_status_cell(status_grid, "Позиція: —", UIPalette.CURRENCY_PREM)
	_status_time_lbl = _create_status_cell(status_grid, "Час: —", UIPalette.STAT_POSITIVE)

	# 3. Окрема панель ручного виставлення рівня гравця
	var lvl_row: HBoxContainer = HBoxContainer.new()
	lvl_row.add_theme_constant_override("separation", 6)
	vbox.add_child(lvl_row)

	var lvl_lbl: Label = Label.new()
	lvl_lbl.text = "Рівень гравця:"
	lvl_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lvl_lbl.add_theme_font_size_override("font_size", 14)
	lvl_lbl.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72))
	lvl_row.add_child(lvl_lbl)

	_level_spin = SpinBox.new()
	_level_spin.min_value = 1.0
	_level_spin.max_value = 100.0
	_level_spin.step = 1.0
	_level_spin.value = 1.0
	_level_spin.update_on_text_changed = true
	_level_spin.custom_minimum_size = Vector2(92.0, 32.0)
	var spin_edit: LineEdit = _level_spin.get_line_edit()
	if spin_edit != null:
		spin_edit.text_submitted.connect(func(_t: String) -> void: _on_apply_level_pressed())
	lvl_row.add_child(_level_spin)

	var btn_set_lvl: Button = _create_styled_button("Встановити", false)
	btn_set_lvl.custom_minimum_size = Vector2(106.0, 32.0)
	btn_set_lvl.pressed.connect(_on_apply_level_pressed)
	lvl_row.add_child(btn_set_lvl)

	var btn_lvl_minus: Button = _create_styled_button("-1", false)
	btn_lvl_minus.custom_minimum_size = Vector2(44.0, 32.0)
	btn_lvl_minus.pressed.connect(func() -> void: _step_player_level(-1))
	lvl_row.add_child(btn_lvl_minus)

	var btn_lvl_plus: Button = _create_styled_button("+1", false)
	btn_lvl_plus.custom_minimum_size = Vector2(44.0, 32.0)
	btn_lvl_plus.pressed.connect(func() -> void: _step_player_level(1))
	lvl_row.add_child(btn_lvl_plus)

	var btn_lvl_plus5: Button = _create_styled_button("+5", false)
	btn_lvl_plus5.custom_minimum_size = Vector2(46.0, 32.0)
	btn_lvl_plus5.pressed.connect(func() -> void: _step_player_level(5))
	lvl_row.add_child(btn_lvl_plus5)

	var lvl_spacer: Control = Control.new()
	lvl_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvl_row.add_child(lvl_spacer)

	# 3Б. Режими тестування героя: Безсмертя (God) та Невидимість (Invis)
	var dev_modes_row: HBoxContainer = HBoxContainer.new()
	dev_modes_row.add_theme_constant_override("separation", 8)
	vbox.add_child(dev_modes_row)

	_btn_god_toggle = _create_styled_button("Безсмертя (God): ВИМК", false)
	_btn_god_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_god_toggle.custom_minimum_size = Vector2(0.0, 32.0)
	_btn_god_toggle.pressed.connect(func() -> void: execute_command("god"))
	dev_modes_row.add_child(_btn_god_toggle)

	_btn_invis_toggle = _create_styled_button("Невидимість (Invis): ВИМК", false)
	_btn_invis_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_invis_toggle.custom_minimum_size = Vector2(0.0, 32.0)
	_btn_invis_toggle.pressed.connect(func() -> void: execute_command("invis"))
	dev_modes_row.add_child(_btn_invis_toggle)

	# 4. Охайна сітка швидких дій (4 колонки, фіксована висота 32 px, без конфлікту зі стилем гри)
	var quick_grid: GridContainer = GridContainer.new()
	quick_grid.columns = 4
	quick_grid.add_theme_constant_override("h_separation", 6)
	quick_grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(quick_grid)

	_add_quick_button(quick_grid, "Повне ХП", "heal")
	_add_quick_button(quick_grid, "+100 XP", "xp 100")
	_add_quick_button(quick_grid, "+500 Золота", "gold 500")
	_add_quick_button(quick_grid, "+50 Преміум", "premium 50")

	_add_quick_button(quick_grid, "День (12:00)", "time 12")
	_add_quick_button(quick_grid, "Ніч (23:00)", "time 23")
	_add_quick_button(quick_grid, "Час ×1", "timescale 1")
	_add_quick_button(quick_grid, "Час ×20", "timescale 20")

	_add_quick_button(quick_grid, "Шабля", "give wpn_0002 1")
	_add_quick_button(quick_grid, "Спавн Орка", "spawn enm_0002 350")
	_add_quick_button(quick_grid, "Оновити CSV", "reload")

	_btn_autosave_toggle = _create_styled_button("Автосейв: УВІМК", false)
	_btn_autosave_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_autosave_toggle.custom_minimum_size = Vector2(0.0, 32.0)
	_btn_autosave_toggle.pressed.connect(_on_toggle_autosave_pressed)
	quick_grid.add_child(_btn_autosave_toggle)

	_add_quick_button(quick_grid, "Зберегти", "save")
	_add_quick_button(quick_grid, "Завантажити", "load")
	_add_quick_button(quick_grid, "Очистити лог", "clear")
	var btn_wipe: Button = _create_styled_button("Скинути сейв", true)
	btn_wipe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_wipe.custom_minimum_size = Vector2(0.0, 32.0)
	btn_wipe.pressed.connect(_on_wipe_button_pressed)
	quick_grid.add_child(btn_wipe)

	# 4Б. Швидкий тест квестів (скидання прогресу, маркери над NPC) та щоденних нагород
	var quest_row: HBoxContainer = HBoxContainer.new()
	quest_row.add_theme_constant_override("separation", 6)
	vbox.add_child(quest_row)
	_add_quick_button(quest_row, "Скинути квести", "quest_reset", true)
	_add_quick_button(quest_row, "Кінь [M]", "mount")
	_add_quick_button(quest_row, "Квест: Демо", "quest_markers demo")
	_add_quick_button(quest_row, "Усі: !", "quest_markers available")
	_add_quick_button(quest_row, "Усі: ?", "quest_markers turnin")
	_add_quick_button(quest_row, "+1 день (Нагороди)", "daily_next")

	# 5. Журнал виводу у рваній заглибленій підкладці фіксованого розміру
	var log_frame: PanelContainer = PanelContainer.new()
	log_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_frame.custom_minimum_size = Vector2(0.0, 145.0)
	var log_style: StyleBoxTexture = _make_tex_style(TEX_SUBPANEL_INK, 14.0, 10.0, 14.0, 10.0, 10.0, 8.0, Color(0.84, 0.82, 0.78, 0.92))
	log_frame.add_theme_stylebox_override("panel", log_style)
	vbox.add_child(log_frame)

	_log_output = RichTextLabel.new()
	_log_output.bbcode_enabled = true
	_log_output.scroll_following = true
	_log_output.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_output.add_theme_font_size_override("normal_font_size", 13)
	log_frame.add_child(_log_output)

	# 6. Поле вводу команди
	var input_row: HBoxContainer = HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 6)
	vbox.add_child(input_row)

	_command_input = LineEdit.new()
	_command_input.placeholder_text = "Команда (help, level 10, give wpn_0001 1, spawn enm_0001 250)..."
	_command_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_command_input.custom_minimum_size = Vector2(0.0, 36.0)
	_command_input.text_submitted.connect(_on_command_submitted)
	input_row.add_child(_command_input)

	var run_btn: Button = _create_styled_button("Виконати", false)
	run_btn.custom_minimum_size = Vector2(104.0, 36.0)
	run_btn.pressed.connect(func() -> void: _on_command_submitted(_command_input.text))
	input_row.add_child(run_btn)

	UIPalette.attach_corner_close_button(_root_panel, func() -> void: _set_panel_visible(false), 24.0, 10.0, 10.0, "Закрити [F1]")

	_confirm_dialog = ConfirmDialog.instantiate_scene()
	add_child(_confirm_dialog)

	_append_log("[color=#ffd269]Готово. Введіть [b]help[/b], щоб побачити всі команди.[/color]")

func _init_admin_styles() -> void:
	_btn_norm_style = _make_tex_style(TEX_BTN_SQ_NORMAL, 10.0, 8.0, 10.0, 8.0, 8.0, 4.0)
	_btn_hov_style = _make_tex_style(TEX_BTN_SQ_HOVER, 10.0, 8.0, 10.0, 8.0, 8.0, 4.0)
	_btn_press_style = _make_tex_style(TEX_BTN_SQ_ACTIVE, 10.0, 8.0, 10.0, 8.0, 8.0, 4.0)
	_btn_danger_norm = _make_tex_style(TEX_BTN_SQ_DANGER, 10.0, 8.0, 10.0, 8.0, 8.0, 4.0)
	_btn_danger_hov = _make_tex_style(TEX_BTN_SQ_DANGER, 10.0, 8.0, 10.0, 8.0, 8.0, 4.0, Color(1.22, 1.10, 1.08, 1.0))

func _make_tex_style(
	tex_path: String,
	m_left: float,
	m_top: float,
	m_right: float,
	m_bottom: float,
	pad_h: float,
	pad_v: float,
	tint: Color = Color.WHITE
) -> StyleBoxTexture:
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(tex_path):
		st.texture = load(tex_path) as Texture2D
	st.texture_margin_left = m_left
	st.texture_margin_top = m_top
	st.texture_margin_right = m_right
	st.texture_margin_bottom = m_bottom
	st.content_margin_left = pad_h
	st.content_margin_right = pad_h
	st.content_margin_top = pad_v
	st.content_margin_bottom = pad_v
	st.modulate_color = tint
	return st

func _create_status_cell(parent: Control, initial_text: String, text_color: Color) -> Label:
	var lbl: Label = Label.new()
	lbl.text = initial_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.clip_text = true
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", text_color)
	parent.add_child(lbl)
	return lbl

func _create_styled_button(caption: String, is_danger: bool) -> Button:
	var btn: Button = Button.new()
	btn.text = caption
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", Color(1.0, 0.72, 0.68) if is_danger else Color(0.92, 0.88, 0.78))
	btn.add_theme_stylebox_override("normal", _btn_danger_norm if is_danger else _btn_norm_style)
	btn.add_theme_stylebox_override("hover", _btn_danger_hov if is_danger else _btn_hov_style)
	btn.add_theme_stylebox_override("pressed", _btn_danger_norm if is_danger else _btn_press_style)
	btn.add_theme_stylebox_override("focus", _btn_danger_hov if is_danger else _btn_hov_style)
	return btn

func _add_quick_button(parent: Control, caption: String, command: String, is_danger: bool = false) -> void:
	var btn: Button = _create_styled_button(caption, is_danger)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0.0, 32.0)
	btn.pressed.connect(func() -> void: execute_command(command))
	parent.add_child(btn)

func _sync_level_spin_from_player() -> void:
	if _level_spin == null:
		return
	var player: Player = _find_player()
	if player != null and player.experience != null:
		_level_spin.value = float(player.experience.current_level)

func _on_apply_level_pressed() -> void:
	if _level_spin == null:
		return
	# Фіксуємо введений вручну текст у SpinBox, навіть якщо фокус лишався в полі вводу
	_level_spin.apply()
	var spin_edit: LineEdit = _level_spin.get_line_edit()
	var target_lvl: int = int(roundf(_level_spin.value))
	if spin_edit != null and spin_edit.text.strip_edges().is_valid_int():
		target_lvl = spin_edit.text.strip_edges().to_int()
	target_lvl = clampi(target_lvl, 1, 100)
	_level_spin.value = float(target_lvl)
	if spin_edit != null:
		spin_edit.release_focus()
	execute_command("level %d" % target_lvl)

func _step_player_level(delta_lvl: int) -> void:
	var player: Player = _find_player()
	if player == null or player.experience == null:
		return
	var next_lvl: int = clampi(player.experience.current_level + delta_lvl, 1, player.experience.max_level)
	if _level_spin != null:
		_level_spin.value = float(next_lvl)
	execute_command("level %d" % next_lvl)

func _on_command_submitted(raw_text: String) -> void:
	var trimmed: String = raw_text.strip_edges()
	if _command_input != null:
		_command_input.clear()
		_command_input.release_focus()
	if trimmed.is_empty():
		return

	_command_history.append(trimmed)
	_history_index = _command_history.size()
	execute_command(trimmed)

func _navigate_history(direction: int) -> void:
	if _command_history.is_empty() or _command_input == null:
		return
	_history_index = clampi(_history_index + direction, 0, _command_history.size())
	if _history_index < _command_history.size():
		_command_input.text = _command_history[_history_index]
		_command_input.caret_column = _command_input.text.length()
	else:
		_command_input.clear()

## Розбір та виконання введеної консольної команди
func execute_command(raw_command: String) -> void:
	var cleaned: String = raw_command.strip_edges()
	if cleaned.is_empty():
		return

	_append_log("[color=#999999]> " + cleaned + "[/color]")
	var args: PackedStringArray = cleaned.split(" ", false)
	var cmd: String = args[0].to_lower()

	match cmd:
		"help":
			_cmd_help()
		"give":
			_cmd_give(args)
		"spawn":
			_cmd_spawn(args)
		"xp":
			_cmd_xp(args)
		"level":
			_cmd_level(args)
		"gold":
			_cmd_gold(args)
		"premium":
			_cmd_premium(args)
		"tp":
			_cmd_tp(args)
		"heal":
			_cmd_heal()
		"god":
			_cmd_god(args)
		"invis":
			_cmd_invis(args)
		"items":
			_cmd_list_items()
		"mobs":
			_cmd_list_mobs()
		"npcs":
			_cmd_list_npcs()
		"spawn_npc":
			_cmd_spawn_npc(args)
		"spawn_res":
			_cmd_spawn_res(args)
		"reload":
			_cmd_reload()
		"validate":
			_cmd_validate()
		"touch":
			_cmd_touch(args)
		"time":
			_cmd_time(args)
		"timescale":
			_cmd_timescale(args)
		"save":
			_cmd_save()
		"load":
			_cmd_load()
		"autosave":
			_cmd_autosave(args)
		"wipe":
			_cmd_wipe()
		"quest_markers":
			_cmd_quest_markers(args)
		"quest_reset", "reset_quests":
			_cmd_quest_reset()
		"mount":
			_cmd_mount(args)
		"daily_next":
			_cmd_daily_next()
		"skill_xp":
			_cmd_skill_xp(args)
		"clear":
			if _log_output != null:
				_log_output.clear()
		_:
			_append_log("[color=#ff6b6b]Невідома команда: '" + cmd + "'. Введіть 'help'.[/color]")

	_refresh_player_status()

func _cmd_help() -> void:
	_append_log("[color=#a6e22e]Доступні команди:[/color]")
	_append_log("  [b]give <item_id> [qty][/b] — видати предмет гравцю")
	_append_log("  [b]spawn <mob_id> [offset_x][/b] — заспавнити моба біля гравця")
	_append_log("  [b]xp <amount>[/b] — додати досвід")
	_append_log("  [b]level <lvl>[/b] — встановити рівень гравця")
	_append_log("  [b]gold <amount>[/b] — додати золото")
	_append_log("  [b]premium <amount>[/b] — додати преміум-монети (тимчасова валюта)")
	_append_log("  [b]tp <x>[/b] — телепортувати гравця на координату X (Y = 0)")
	_append_log("  [b]heal[/b] — відновити ХП / відродити гравця")
	_append_log("  [b]god [on|off][/b] — увімкнути/вимкнути безсмертя героя")
	_append_log("  [b]invis [on|off][/b] — увімкнути/вимкнути невидимість (вороги ігнорують)")
	_append_log("  [b]items[/b] / [b]mobs[/b] / [b]npcs[/b] — показати всі ID у базах")
	_append_log("  [b]spawn_npc <npc_id> [offset_x][/b] — заспавнити NPC біля гравця")
	_append_log("  [b]spawn_res <tree|ore|herb> [offset_x][/b] — заспавнити точку збору ресурсів")
	_append_log("  [b]reload[/b] — перезавантажити всі CSV-бази через GameDB та перевірити цілісність")
	_append_log("  [b]quest_reset[/b] — скинути всі активні й виконані квести для повторного тесту")
	_append_log("  [b]mount [id][/b] — сісти верхи або спішитись (напр. mount або mount mnt_0001)")
	_append_log("  [b]validate[/b] — перевірити зв'язки ID, дублікати та текстури в усіх базах даних")
	_append_log("  [b]time <0-24>[/b] — встановити годину доби (напр. time 6, time 22)")
	_append_log("  [b]timescale <mult>[/b] — прискорити/сповільнити час (напр. timescale 20)")
	_append_log("  [b]save[/b] / [b]load[/b] — зберегти або завантажити гру (слот 1)")
	_append_log("  [b]autosave on|off[/b] — увімкнути/поставити на паузу автозбереження")
	_append_log("  [b]wipe[/b] — видалити збереження і почати з чистого листа")
	_append_log("  [b]touch on|off[/b] — увімкнути/вимкнути сенсорні кнопки (тест Android/iOS)")
	_append_log("  [b]quest_markers <demo|available|progress|turnin|off>[/b] — тест квест-маркерів над NPC")
	_append_log("  [b]daily_next[/b] — відкрити +1 день у щоденних нагородах (тест 30-денного циклу)")
	_append_log("  [b]skill_xp <amount>[/b] — додати досвід володіння зброєю (відкрити навички)")
	_append_log("  [b]clear[/b] — очистити журнал")

func _cmd_skill_xp(args: PackedStringArray) -> void:
	var player: Player = _find_player()
	if player == null or player.skills == null:
		_append_log("[color=#ff6b6b]Гравець або SkillComponent не знайдено.[/color]")
		return
	var amt: int = maxi(1, args[1].to_int()) if args.size() >= 2 else 100
	player.skills.add_mastery_xp(SkillComponent.DEFAULT_BRANCH, amt)
	_append_log("[color=#7CFC00]Володіння клинками: +%d XP (Рівень %d, очок навичок: %d).[/color]" % [
		amt,
		player.skills.get_mastery_level(SkillComponent.DEFAULT_BRANCH),
		player.skills.skill_points
	])

func _cmd_daily_next() -> void:
	var player: Player = _find_player()
	if player == null or player.daily_rewards == null:
		_append_log("[color=#ff6b6b]Гравець або DailyRewardComponent не знайдено.[/color]")
		return
	player.daily_rewards.debug_advance_one_day()
	_append_log("[color=#7CFC00]Щоденні нагороди: відкрито днів %d / 30 (Цикл %d, незабрано: %d).[/color]" % [
		player.daily_rewards.unlocked_days,
		player.daily_rewards.cycle_number,
		player.daily_rewards.get_unclaimed_count()
	])

func _cmd_give(args: PackedStringArray) -> void:
	if args.size() < 2:
		_append_log("[color=#ff6b6b]Використання: give <item_id> [qty][/color]")
		return

	var player: Player = _find_player()
	if player == null:
		_append_log("[color=#ff6b6b]Гравець не знайдений у сцені.[/color]")
		return

	var item_db: ItemDB = GameDB.items
	if item_db == null:
		_append_log("[color=#ff6b6b]Autoload GameDB / ItemDB не ініціалізовано![/color]")
		return

	var item_id: String = args[1]
	var qty: int = maxi(1, args[2].to_int()) if args.size() >= 3 else 1
	var item_data: ItemData = item_db.create_item(item_id, qty)
	if item_data != null:
		var added_qty: int = player.add_item(item_data)
		if added_qty <= 0:
			_append_log("[color=#ff6b6b]Сумка повна — предмет '" + item_id + "' не видано.[/color]")
		elif added_qty < qty:
			_append_log("[color=#ffcc66]Сумка повна — видано лише " + str(added_qty) + " з " + str(qty) + " (" + item_id + ").[/color]")
		else:
			_append_log("[color=#7CFC00]Видано: " + item_data.get_localized_name() + " (" + item_id + ") x" + str(qty) + "[/color]")
	else:
		_append_log("[color=#ff6b6b]Предмет '" + item_id + "' не знайдено в ItemDB.[/color]")

func _cmd_spawn(args: PackedStringArray) -> void:
	if args.size() < 2:
		_append_log("[color=#ff6b6b]Використання: spawn <mob_id> [offset_x][/color]")
		return

	var player: Player = _find_player()
	if player == null:
		_append_log("[color=#ff6b6b]Гравець не знайдений у сцені.[/color]")
		return

	var mob_id: String = args[1]
	var offset_x: float = args[2].to_float() if args.size() >= 3 else 350.0

	var monster_db: MonsterDB = GameDB.monsters
	if monster_db == null or not monster_db.has_monster(mob_id):
		_append_log("[color=#ff6b6b]Моб '" + mob_id + "' не знайдено в MonsterDB.[/color]")
		return

	if not ResourceLoader.exists(DEFAULT_ENEMY_SCENE_PATH):
		_append_log("[color=#ff6b6b]Сцену ворога не знайдено: " + DEFAULT_ENEMY_SCENE_PATH + "[/color]")
		return

	var packed: PackedScene = load(DEFAULT_ENEMY_SCENE_PATH) as PackedScene
	if packed == null:
		return

	var enemy_inst: Node = packed.instantiate()
	if enemy_inst is Node2D:
		var enemy_node: Node2D = enemy_inst as Node2D
		enemy_node.set("monster_id", mob_id)
		enemy_node.scale = Enemy.DEFAULT_ENEMY_SCALE
		enemy_node.global_position = Vector2(player.global_position.x + offset_x, 0.0)
		get_tree().current_scene.add_child(enemy_node)
		_append_log("[color=#7CFC00]Заспавнено моба '" + mob_id + "' на X=" + str(int(enemy_node.global_position.x)) + "[/color]")

func _cmd_xp(args: PackedStringArray) -> void:
	if args.size() < 2:
		_append_log("[color=#ff6b6b]Використання: xp <amount>[/color]")
		return

	var player: Player = _find_player()
	if player == null:
		_append_log("[color=#ff6b6b]Гравець не знайдений.[/color]")
		return

	var amount: int = maxi(1, args[1].to_int())
	player.add_experience(amount)
	_append_log("[color=#7CFC00]Додано " + str(amount) + " XP.[/color]")

func _cmd_level(args: PackedStringArray) -> void:
	if args.size() < 2 or not args[1].is_valid_int():
		_append_log("[color=#ff6b6b]Використання: level <1..100>[/color]")
		return

	var player: Player = _find_player()
	if player == null or player.experience == null:
		_append_log("[color=#ff6b6b]Гравець або ExperienceComponent не знайдені.[/color]")
		return

	var target_lvl: int = clampi(args[1].to_int(), 1, player.experience.max_level)
	player.experience.set_level(target_lvl)
	_sync_level_spin_from_player()
	_append_log("[color=#7CFC00]Встановлено рівень: " + str(player.experience.current_level) + "[/color]")

func _cmd_gold(args: PackedStringArray) -> void:
	if args.size() < 2:
		_append_log("[color=#ff6b6b]Використання: gold <amount>[/color]")
		return

	var player: Player = _find_player()
	if player == null:
		_append_log("[color=#ff6b6b]Гравець не знайдений.[/color]")
		return

	var amount: int = maxi(1, args[1].to_int())
	player.add_gold(amount)
	_append_log("[color=#7CFC00]Додано золото: +" + str(amount) + " (Всього: " + str(player.gold) + ")[/color]")

func _cmd_premium(args: PackedStringArray) -> void:
	if args.size() < 2:
		_append_log("[color=#ff6b6b]Використання: premium <amount>[/color]")
		return

	var player: Player = _find_player()
	if player == null:
		_append_log("[color=#ff6b6b]Гравець не знайдений.[/color]")
		return

	var amount: int = maxi(1, args[1].to_int())
	player.add_premium_currency(amount)
	_append_log("[color=#7CFC00]Додано преміум-монети: +" + str(amount) + " (Всього: " + str(player.premium_currency) + ")[/color]")

func _cmd_tp(args: PackedStringArray) -> void:
	if args.size() < 2:
		_append_log("[color=#ff6b6b]Використання: tp <x>[/color]")
		return

	var player: Player = _find_player()
	if player == null:
		_append_log("[color=#ff6b6b]Гравець не знайдений.[/color]")
		return

	var target_x: float = args[1].to_float()
	player.global_position = Vector2(target_x, 0.0)
	player.velocity = Vector2.ZERO
	_append_log("[color=#7CFC00]Телепортація на X=" + str(int(target_x)) + ", Y=0[/color]")

func _cmd_heal() -> void:
	var player: Player = _find_player()
	if player == null:
		_append_log("[color=#ff6b6b]Гравець не знайдений.[/color]")
		return

	if player.is_dead:
		player.respawn()
		_append_log("[color=#7CFC00]Гравця відроджено та повністю вилікувано.[/color]")
	elif player.health != null:
		player.health.initialize_health()
		_append_log("[color=#7CFC00]Здоров'я повністю відновлено.[/color]")

func _cmd_list_items() -> void:
	var item_db: ItemDB = GameDB.items
	if item_db == null:
		_append_log("[color=#ff6b6b]ItemDB не ініціалізовано.[/color]")
		return

	var ids: Array[String] = item_db.get_all_item_ids()
	_append_log("[color=#a6e22e]Предмети в ItemDB (" + str(ids.size()) + "):[/color] " + ", ".join(ids))

func _cmd_list_mobs() -> void:
	var monster_db: MonsterDB = GameDB.monsters
	if monster_db == null:
		_append_log("[color=#ff6b6b]MonsterDB не ініціалізовано.[/color]")
		return

	var ids: Array[String] = monster_db.get_all_mob_ids()
	_append_log("[color=#a6e22e]Монстри в MonsterDB (" + str(ids.size()) + "):[/color] " + ", ".join(ids))

func _cmd_list_npcs() -> void:
	var npc_db: NpcDB = GameDB.npcs
	if npc_db == null:
		_append_log("[color=#ff6b6b]NpcDB не ініціалізовано.[/color]")
		return
	var ids: Array[String] = npc_db.get_all_npc_ids()
	_append_log("[color=#a6e22e]NPC в NpcDB (" + str(ids.size()) + "):[/color] " + ", ".join(ids))

func _cmd_spawn_npc(args: PackedStringArray) -> void:
	if args.size() < 2:
		_append_log("[color=#ff6b6b]Використання: spawn_npc <npc_id> [offset_x][/color]")
		return
	var player: Player = _find_player()
	if player == null:
		_append_log("[color=#ff6b6b]Гравець не знайдений у сцені.[/color]")
		return
	var npc_id: String = args[1]
	var npc_db: NpcDB = GameDB.npcs
	if npc_db == null or not npc_db.has_npc(npc_id):
		_append_log("[color=#ff6b6b]NPC '" + npc_id + "' не знайдено в NpcDB.[/color]")
		return
	var offset_x: float = args[2].to_float() if args.size() >= 3 else 180.0
	var npc: NpcBase = NpcBase.new()
	npc.npc_id = npc_id
	npc.global_position = Vector2(player.global_position.x + offset_x, 0.0)
	npc.z_index = 2
	get_tree().current_scene.add_child(npc)
	_append_log("[color=#7CFC00]Заспавнено NPC '" + npc_id + "' на X=" + str(int(npc.global_position.x)) + "[/color]")

func _cmd_spawn_res(args: PackedStringArray) -> void:
	if args.size() < 2:
		_append_log("[color=#ff6b6b]Використання: spawn_res <tree|ore|herb> [offset_x][/color]")
		return
	var player: Player = _find_player()
	if player == null:
		_append_log("[color=#ff6b6b]Гравець не знайдений у сцені.[/color]")
		return
	var kind_str: String = args[1].to_lower()
	var res_type: ResourceNode.ResourceType = ResourceNode.ResourceType.TREE
	if kind_str == "ore":
		res_type = ResourceNode.ResourceType.ORE
	elif kind_str == "herb":
		res_type = ResourceNode.ResourceType.HERB
	var offset_x: float = args[2].to_float() if args.size() >= 3 else 180.0
	var node: ResourceNode = ResourceNode.new()
	node.resource_type = res_type
	node.global_position = Vector2(player.global_position.x + offset_x, 0.0)
	node.z_index = 1
	get_tree().current_scene.add_child(node)
	_append_log("[color=#7CFC00]Заспавнено ресурс '" + kind_str + "' на X=" + str(int(node.global_position.x)) + "[/color]")

func _cmd_reload() -> void:
	var issues: Array[String] = GameDB.reload_all()
	_append_log("[color=#7CFC00]GameDB перезавантажено з CSV (%s).[/color]" % GameDB.get_summary_text())
	if issues.is_empty():
		_append_log("[color=#7CFC00]Валідація БД: 0 помилок.[/color]")
	else:
		_append_log("[color=#ffb347]Валідація БД знайшла %d попереджень:[/color]" % issues.size())
		for msg: String in issues:
			_append_log("[color=#ff6b6b]  • %s[/color]" % msg)

func _cmd_validate() -> void:
	var issues: Array[String] = GameDB.validate_all(false)
	if issues.is_empty():
		_append_log("[color=#7CFC00]Усі бази даних валідні — 0 помилок! (%s)[/color]" % GameDB.get_summary_text())
	else:
		_append_log("[color=#ffb347]Знайдено %d проблем у базах даних (%s):[/color]" % [issues.size(), GameDB.get_summary_text()])
		for msg: String in issues:
			_append_log("[color=#ff6b6b]  • %s[/color]" % msg)

func _cmd_touch(args: PackedStringArray) -> void:
	if args.size() < 2:
		_append_log("[color=#ff6b6b]Використання: touch on або touch off[/color]")
		return

	var enable: bool = args[1].to_lower() in ["on", "1", "true"]
	var ui_node: Node = get_tree().get_first_node_in_group("GameUI")
	if ui_node != null and ui_node.has_method("set_touch_controls_override"):
		ui_node.call("set_touch_controls_override", enable)
		_append_log("[color=#7CFC00]Сенсорне керування (тест): " + ("УВІМКНЕНО" if enable else "ВИМКНЕНО") + "[/color]")
	else:
		_append_log("[color=#ff6b6b]GameUI не знайдено у поточній сцені.[/color]")

func _cmd_time(args: PackedStringArray) -> void:
	if args.size() < 2:
		_append_log("[color=#ff6b6b]Використання: time <година 0..24>[/color]")
		return
	var tm: TimeManager = TimeManager.get_instance()
	if tm == null:
		_append_log("[color=#ff6b6b]TimeManager не ініціалізовано.[/color]")
		return
	var hour_val: float = args[1].to_float()
	tm.set_time(hour_val)
	_append_log("[color=#7CFC00]Час встановлено: " + tm.get_formatted_time() + " (" + tm.get_phase_name_uk() + ")[/color]")

func _cmd_timescale(args: PackedStringArray) -> void:
	if args.size() < 2:
		_append_log("[color=#ff6b6b]Використання: timescale <множник, напр. 1 або 20>[/color]")
		return
	var tm: TimeManager = TimeManager.get_instance()
	if tm == null:
		_append_log("[color=#ff6b6b]TimeManager не ініціалізовано.[/color]")
		return
	var scale_val: float = args[1].to_float()
	tm.set_time_scale(scale_val)
	_append_log("[color=#7CFC00]Швидкість плину часу: x" + str(tm.time_scale) + "[/color]")

func _cmd_save() -> void:
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null and save_mgr.save_game(1):
		_append_log("[color=#7CFC00]Гру успішно збережено у слот 1.[/color]")
	else:
		_append_log("[color=#ff6b6b]Не вдалося зберегти гру.[/color]")

func _cmd_load() -> void:
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null and save_mgr.load_game(1):
		_append_log("[color=#7CFC00]Збереження зі слота 1 завантажено.[/color]")
	else:
		_append_log("[color=#ff6b6b]Збереження у слоті 1 не знайдено.[/color]")

func _cmd_autosave(args: PackedStringArray) -> void:
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr == null:
		return
	if args.size() >= 2:
		save_mgr.autosave_enabled = args[1].to_lower() in ["on", "1", "true"]
	else:
		save_mgr.autosave_enabled = not save_mgr.autosave_enabled
	_sync_autosave_button()
	_append_log("[color=#7CFC00]Автозбереження: " + ("УВІМКНЕНО" if save_mgr.autosave_enabled else "НА ПАУЗІ") + "[/color]")

func _cmd_god(args: PackedStringArray) -> void:
	var player: Player = _find_player()
	if player == null:
		_append_log("[color=#ff6b6b]Гравець не знайдений.[/color]")
		return
	var target: bool = not player.is_god_mode
	if args.size() >= 2:
		target = args[1].to_lower() in ["on", "1", "true"]
	player.set_god_mode(target)
	_sync_dev_mode_buttons()
	_append_log("[color=#7CFC00]Безсмертя (God Mode): " + ("УВІМКНЕНО" if target else "ВИМКНЕНО") + "[/color]")

func _cmd_invis(args: PackedStringArray) -> void:
	var player: Player = _find_player()
	if player == null:
		_append_log("[color=#ff6b6b]Гравець не знайдений.[/color]")
		return
	var target: bool = not player.is_invisible
	if args.size() >= 2:
		target = args[1].to_lower() in ["on", "1", "true"]
	player.set_invisible(target)
	_sync_dev_mode_buttons()
	_append_log("[color=#7CFC00]Невидимість (Invis): " + ("УВІМКНЕНО (вороги не бачать)" if target else "ВИМКНЕНО") + "[/color]")

func _sync_dev_mode_buttons() -> void:
	var player: Player = _find_player()
	var god_on: bool = player != null and player.is_god_mode
	var invis_on: bool = player != null and player.is_invisible
	if _btn_god_toggle != null:
		_btn_god_toggle.text = "Безсмертя (God): УВІМК" if god_on else "Безсмертя (God): ВИМК"
		_btn_god_toggle.add_theme_stylebox_override("normal", _btn_press_style if god_on else _btn_norm_style)
		_btn_god_toggle.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE if god_on else UIPalette.TEXT_PRIMARY)
	if _btn_invis_toggle != null:
		_btn_invis_toggle.text = "Невидимість (Invis): УВІМК" if invis_on else "Невидимість (Invis): ВИМК"
		_btn_invis_toggle.add_theme_stylebox_override("normal", _btn_press_style if invis_on else _btn_norm_style)
		_btn_invis_toggle.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE if invis_on else UIPalette.TEXT_PRIMARY)

func _on_wipe_button_pressed() -> void:
	if _confirm_dialog != null:
		_confirm_dialog.open_confirm(
			"СКИНУТИ ЗБЕРЕЖЕННЯ?",
			"Видалити файл збереження (слот 1) і перезапустити гру з чистого листа?",
			"Скинути сейв",
			func() -> void: execute_command("wipe"),
			"Скасувати",
			true,
			"Весь тестовий прогрес поточного сейва буде видалено!"
		)
		return
	execute_command("wipe")

func _cmd_wipe() -> void:
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		_append_log("[color=#ffd269]Сейв очищено! Перезапуск із чистого листа...[/color]")
		_set_panel_visible(false)
		save_mgr.wipe_and_restart(1)

func _on_toggle_autosave_pressed() -> void:
	execute_command("autosave")

func _sync_autosave_button() -> void:
	if _btn_autosave_toggle == null:
		return
	var save_mgr: SaveManager = SaveManager.get_instance()
	var enabled: bool = save_mgr == null or save_mgr.autosave_enabled
	_btn_autosave_toggle.text = "Автосейв: УВІМК" if enabled else "Автосейв: ПАУЗА"

func _refresh_player_status() -> void:
	if _status_hp_lbl == null:
		return

	var player: Player = _find_player()
	if player == null:
		_status_hp_lbl.text = "Гравець не у світі"
		_status_lvl_lbl.text = "Рівень: —"
		_status_combat_lbl.text = "Шкода: —"
		_status_currency_lbl.text = "Золото: —"
		_status_pos_lbl.text = "Позиція: —"
		_status_time_lbl.text = "Час: —"
		return

	var chunk_idx: int = int(floor((player.global_position.x + 2000.0) / 4000.0))
	var hp_cur: int = int(player.health.current_health) if player.health != null else 0
	var hp_max: int = int(player.stats.get_stat("max_health")) if player.stats != null else 0
	var dmg: int = int(player.stats.get_stat("physical_damage")) if player.stats != null else 0
	var lvl: int = player.experience.current_level if player.experience != null else 1
	var xp_cur: int = player.experience.current_xp if player.experience != null else 0
	var xp_next: int = player.experience.get_xp_for_next_level() if player.experience != null else 0

	var tm: TimeManager = TimeManager.get_instance()
	var time_str: String = tm.get_formatted_time() if tm != null else "День 1 • 08:00"

	_status_hp_lbl.text = "HP: %d / %d" % [hp_cur, hp_max]
	var xp_disp: String = "MAX" if xp_next <= 0 else "%d/%d XP" % [xp_cur, xp_next]
	_status_lvl_lbl.text = "Lv.%d (%s)" % [lvl, xp_disp]
	_status_combat_lbl.text = "Шкода: %d | Сумка: %d" % [dmg, player.inventory.size()]
	_status_currency_lbl.text = "Зол: %d | Прем: %d" % [player.gold, player.premium_currency]
	_status_pos_lbl.text = "X=%d (Чанк %d)" % [int(player.global_position.x), chunk_idx]
	_status_time_lbl.text = time_str

func _find_player() -> Player:
	var found: Node = get_tree().get_first_node_in_group("Player")
	if found is Player and is_instance_valid(found):
		return found as Player
	return null

func _cmd_quest_reset() -> void:
	var player: Player = _find_player()
	if player == null or player.quests == null:
		_append_log("[color=#ff6b6b]Гравець або QuestComponent не знайдені.[/color]")
		return
	player.quests.reset_all_quests()
	_append_log("[color=#ffd269]Усі активні та виконані квести скинуто! Можна брати заново в NPC.[/color]")

func _cmd_mount(args: PackedStringArray) -> void:
	var player: Player = _find_player()
	if player == null or player.mount_comp == null:
		_append_log("[color=#ff6b6b]Гравець або MountComponent не знайдені.[/color]")
		return
	if args.size() >= 2:
		var target_id: String = args[1].strip_edges()
		player.mount_comp.unlock_mount(target_id)
		var ok: bool = player.mount_by_id(target_id)
		_append_log("[color=#7CFC00]Посадка на маунта %s: %s[/color]" % [target_id, "Успішно" if ok else "Помилка"])
		return
	var mounted_now: bool = player.toggle_mount()
	_append_log("[color=#7CFC00]Маунт: %s[/color]" % ("Верхи" if mounted_now else "Спішився"))

func _cmd_quest_markers(args: PackedStringArray) -> void:
	var mode: String = args[1].to_lower() if args.size() >= 2 else "demo"
	var npc_nodes: Array[Node] = get_tree().get_nodes_in_group("NPC")
	if npc_nodes.is_empty():
		_append_log("[color=#ff6b6b]У поточній сцені немає NPC.[/color]")
		return

	var updated: int = 0
	for node: Node in npc_nodes:
		if not (node is NpcBase):
			continue
		var npc: NpcBase = node as NpcBase
		match mode:
			"demo":
				match npc.npc_id:
					"npc_0001":
						npc.set_quest_marker_state(NpcBase.QuestMarkerState.AVAILABLE)
					"npc_0004":
						npc.set_quest_marker_state(NpcBase.QuestMarkerState.READY_TO_TURN_IN)
					"npc_0005":
						npc.set_quest_marker_state(NpcBase.QuestMarkerState.IN_PROGRESS)
					_:
						npc.set_quest_marker_state(NpcBase.QuestMarkerState.NONE)
			"available", "!":
				npc.set_quest_marker_state(NpcBase.QuestMarkerState.AVAILABLE)
			"progress", "in_progress":
				npc.set_quest_marker_state(NpcBase.QuestMarkerState.IN_PROGRESS)
			"turnin", "ready", "?":
				npc.set_quest_marker_state(NpcBase.QuestMarkerState.READY_TO_TURN_IN)
			"off", "none", "clear":
				npc.set_quest_marker_state(NpcBase.QuestMarkerState.NONE)
			_:
				_append_log("[color=#ff6b6b]Невідомий режим: '" + mode + "'. Доступні: demo, available, progress, turnin, off.[/color]")
				return
		updated += 1

	_append_log("[color=#7CFC00]Квест-маркери NPC оновлено (%s) для %d NPC.[/color]" % [mode, updated])

func _append_log(bbcode_line: String) -> void:
	if _log_output != null:
		_log_output.append_text(bbcode_line + "\n")
