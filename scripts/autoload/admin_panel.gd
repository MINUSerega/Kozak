extends CanvasLayer

## Шлях до сцени ворога для спавну через Адмін-панель
const DEFAULT_ENEMY_SCENE_PATH: String = "res://enemy.tscn"
## Інтервал оновлення рядка статусу гравця (у секундах)
const STATUS_REFRESH_INTERVAL: float = 0.25

var _root_panel: PanelContainer = null
var _status_label: Label = null
var _log_output: RichTextLabel = null
var _command_input: LineEdit = null
var _btn_autosave_toggle: Button = null
var _is_open: bool = false
var _status_timer: float = 0.0

var _command_history: Array[String] = []
var _history_index: int = -1

func _ready() -> void:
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
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.physical_keycode == KEY_F1:
			_set_panel_visible(not _is_open)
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
				_set_panel_visible(false)
				get_viewport().set_input_as_handled()

## Увімкнення або приховування Адмін-панелі
func _set_panel_visible(visible_state: bool) -> void:
	_is_open = visible_state
	if _root_panel != null:
		_root_panel.visible = _is_open

	if _is_open:
		_refresh_player_status()
		if _command_input != null:
			_command_input.grab_focus()
	elif _command_input != null:
		_command_input.release_focus()

## Побудова компактного інтерфейсу інструмента розробника (Autoload)
func _build_ui() -> void:
	_root_panel = PanelContainer.new()
	_root_panel.name = "AdminPanelContainer"
	_root_panel.position = Vector2(20.0, 20.0)
	_root_panel.custom_minimum_size = Vector2(560.0, 400.0)

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.12, 0.92)
	style.border_color = Color(0.85, 0.65, 0.25, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	_root_panel.add_theme_stylebox_override("panel", style)
	add_child(_root_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_root_panel.add_child(vbox)

	# Заголовок
	var title_bar: HBoxContainer = HBoxContainer.new()
	vbox.add_child(title_bar)

	var title_label: Label = Label.new()
	title_label.text = "KOZAK — АДМІН-ПАНЕЛЬ [F1]"
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_color_override("font_color", Color(0.95, 0.8, 0.35))
	title_bar.add_child(title_label)

	var close_btn: Button = Button.new()
	close_btn.text = "X"
	close_btn.pressed.connect(func() -> void: _set_panel_visible(false))
	title_bar.add_child(close_btn)

	# Статус гравця
	_status_label = Label.new()
	_status_label.text = "Гравець не знайдений у поточній сцені."
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	vbox.add_child(_status_label)

	# Ряд швидких кнопок для тестування в 1 клік
	var quick_grid: GridContainer = GridContainer.new()
	quick_grid.columns = 3
	quick_grid.add_theme_constant_override("h_separation", 6)
	quick_grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(quick_grid)

	_add_quick_button(quick_grid, "Повне ХП", "heal")
	_add_quick_button(quick_grid, "+100 XP", "xp 100")
	_add_quick_button(quick_grid, "+500 Золота", "gold 500")
	_add_quick_button(quick_grid, "Шабля (wpn_0002)", "give wpn_0002 1")
	_add_quick_button(quick_grid, "Спавн Орка", "spawn enm_0002 350")
	_add_quick_button(quick_grid, "Оновити CSV", "reload")
	_add_quick_button(quick_grid, "День (12:00)", "time 12")
	_add_quick_button(quick_grid, "Ніч (22:00)", "time 22")
	_add_quick_button(quick_grid, "Скинути сейв", "wipe")

	_btn_autosave_toggle = Button.new()
	_btn_autosave_toggle.text = "Автосейв: УВІМК"
	_btn_autosave_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_autosave_toggle.pressed.connect(_on_toggle_autosave_pressed)
	quick_grid.add_child(_btn_autosave_toggle)

	_add_quick_button(quick_grid, "Зберегти зараз", "save")
	_add_quick_button(quick_grid, "Завантажити", "load")

	# Журнал виводу
	_log_output = RichTextLabel.new()
	_log_output.bbcode_enabled = true
	_log_output.scroll_following = true
	_log_output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_output.custom_minimum_size = Vector2(0.0, 170.0)
	vbox.add_child(_log_output)

	# Поле вводу команди
	var input_row: HBoxContainer = HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 6)
	vbox.add_child(input_row)

	_command_input = LineEdit.new()
	_command_input.placeholder_text = "Введіть команду (напр. help, give wpn_0001 1, tp 4000)..."
	_command_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_command_input.text_submitted.connect(_on_command_submitted)
	input_row.add_child(_command_input)

	var run_btn: Button = Button.new()
	run_btn.text = "Виконати"
	run_btn.pressed.connect(func() -> void: _on_command_submitted(_command_input.text))
	input_row.add_child(run_btn)

	_append_log("[color=#ffd269]Готово. Введіть [b]help[/b], щоб побачити всі команди.[/color]")

func _add_quick_button(parent: Control, caption: String, command: String) -> void:
	var btn: Button = Button.new()
	btn.text = caption
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.pressed.connect(func() -> void: execute_command(command))
	parent.add_child(btn)

func _on_command_submitted(raw_text: String) -> void:
	var trimmed: String = raw_text.strip_edges()
	if _command_input != null:
		_command_input.clear()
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
		"tp":
			_cmd_tp(args)
		"heal":
			_cmd_heal()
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
	_append_log("  [b]tp <x>[/b] — телепортувати гравця на координату X (Y = 0)")
	_append_log("  [b]heal[/b] — відновити ХП / відродити гравця")
	_append_log("  [b]items[/b] / [b]mobs[/b] / [b]npcs[/b] — показати всі ID у базах")
	_append_log("  [b]spawn_npc <npc_id> [offset_x][/b] — заспавнити NPC біля гравця")
	_append_log("  [b]spawn_res <tree|ore|herb> [offset_x][/b] — заспавнити точку збору ресурсів")
	_append_log("  [b]reload[/b] — перезавантажити CSV-бази предметів, мобів, NPC і рецептів")
	_append_log("  [b]time <0-24>[/b] — встановити годину доби (напр. time 6, time 22)")
	_append_log("  [b]timescale <mult>[/b] — прискорити/сповільнити час (напр. timescale 20)")
	_append_log("  [b]save[/b] / [b]load[/b] — зберегти або завантажити гру (слот 1)")
	_append_log("  [b]autosave on|off[/b] — увімкнути/поставити на паузу автозбереження")
	_append_log("  [b]wipe[/b] — видалити збереження і почати з чистого листа")
	_append_log("  [b]touch on|off[/b] — увімкнути/вимкнути сенсорні кнопки (тест Android/iOS)")
	_append_log("  [b]clear[/b] — очистити журнал")

func _cmd_give(args: PackedStringArray) -> void:
	if args.size() < 2:
		_append_log("[color=#ff6b6b]Використання: give <item_id> [qty][/color]")
		return

	var player: Player = _find_player()
	if player == null:
		_append_log("[color=#ff6b6b]Гравець не знайдений у сцені.[/color]")
		return

	var item_db: Node = get_node_or_null("/root/ItemDB")
	if item_db == null or not item_db.has_method("create_item"):
		_append_log("[color=#ff6b6b]Autoload ItemDB не підключено у Project Settings![/color]")
		return

	var item_id: String = args[1]
	var qty: int = maxi(1, args[2].to_int()) if args.size() >= 3 else 1
	var item_res: Variant = item_db.call("create_item", item_id, qty)
	if item_res is ItemData:
		var item_data: ItemData = item_res as ItemData
		player.add_item(item_data)
		_append_log("[color=#7CFC00]Видано: " + item_data.name + " (" + item_id + ") x" + str(qty) + "[/color]")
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

	var monster_db: Node = get_node_or_null("/root/MonsterDB")
	if monster_db != null and monster_db.has_method("get_mob_info"):
		var info: Dictionary = monster_db.call("get_mob_info", mob_id) as Dictionary
		if info.is_empty():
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
	if args.size() < 2:
		_append_log("[color=#ff6b6b]Використання: level <target_level>[/color]")
		return

	var player: Player = _find_player()
	if player == null or player.experience == null:
		_append_log("[color=#ff6b6b]Гравець або ExperienceComponent не знайдені.[/color]")
		return

	var target_lvl: int = maxi(1, args[1].to_int())
	player.experience.set_level(target_lvl)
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
	var item_db: Node = get_node_or_null("/root/ItemDB")
	if item_db == null or not item_db.has_method("get_all_item_ids"):
		_append_log("[color=#ff6b6b]ItemDB не підключено.[/color]")
		return

	var ids: Array[String] = item_db.call("get_all_item_ids") as Array[String]
	_append_log("[color=#a6e22e]Предмети в ItemDB (" + str(ids.size()) + "):[/color] " + ", ".join(ids))

func _cmd_list_mobs() -> void:
	var monster_db: Node = get_node_or_null("/root/MonsterDB")
	if monster_db == null or not monster_db.has_method("get_all_mob_ids"):
		_append_log("[color=#ff6b6b]MonsterDB не підключено.[/color]")
		return

	var ids: Array[String] = monster_db.call("get_all_mob_ids") as Array[String]
	_append_log("[color=#a6e22e]Монстри в MonsterDB (" + str(ids.size()) + "):[/color] " + ", ".join(ids))

func _cmd_list_npcs() -> void:
	var npc_db: NpcDB = NpcDB.get_instance()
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
	var npc_db: NpcDB = NpcDB.get_instance()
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
	var item_db: Node = get_node_or_null("/root/ItemDB")
	if item_db != null and item_db.has_method("reload_database"):
		item_db.call("reload_database")

	var monster_db: Node = get_node_or_null("/root/MonsterDB")
	if monster_db != null and monster_db.has_method("reload_database"):
		monster_db.call("reload_database")

	var npc_db: NpcDB = NpcDB.get_instance()
	if npc_db != null:
		npc_db.reload_database()

	var recipe_db: RecipeDB = RecipeDB.get_instance()
	if recipe_db != null:
		recipe_db.reload_database()

	var codex_db: CodexDB = CodexDB.get_instance()
	if codex_db != null:
		codex_db.reload_database()

	_append_log("[color=#7CFC00]Бази даних ItemDB, MonsterDB, NpcDB, RecipeDB та CodexDB перезавантажено з CSV.[/color]")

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
	if _status_label == null:
		return

	var player: Player = _find_player()
	if player == null:
		_status_label.text = "Гравець не знайдений (відкрийте сцену world.tscn)."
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

	_status_label.text = (
		"Pos: (%d, %d) | Чанк: %d | %s\nLv.%d (XP: %d/%d) | HP: %d/%d | Шкода: %d | Золото: %d | Сумка: %d"
		% [
			int(player.global_position.x),
			int(player.global_position.y),
			chunk_idx,
			time_str,
			lvl,
			xp_cur,
			xp_next,
			hp_cur,
			hp_max,
			dmg,
			player.gold,
			player.inventory.size()
		]
	)

func _find_player() -> Player:
	var found: Node = get_tree().get_first_node_in_group("Player")
	if found is Player and is_instance_valid(found):
		return found as Player
	return null

func _append_log(bbcode_line: String) -> void:
	if _log_output != null:
		_log_output.append_text(bbcode_line + "\n")
