extends CanvasLayer

# --- ГОЛОВНІ КОНТЕЙНЕРИ UI ---
@onready var gameplay_hud: Control = $GameplayHUD as Control
@onready var death_screen: Control = $DeathScreen as Control
@onready var windows: Control = $Windows as Control
@onready var system_menu: Control = $SystemMenu as Control

# --- ЕЛЕМЕНТИ HUD ТА ЕКРАНУ СМЕРТІ ---
@onready var health_bar: Range = $GameplayHUD/HUDHealthBar as Range
@onready var btn_respawn: BaseButton = $DeathScreen/RespawnButton as BaseButton
@onready var btn_inventory_open: BaseButton = $GameplayHUD/BtnInventoryOpen as BaseButton

# --- СІТКА ІНВЕНТАРЮ ---
@onready var inventory_background: Control = $Windows/InventoryBackground as Control
@onready var inventory_grid: GridContainer = $Windows/InventoryBackground/GridContainer as GridContainer

# --- МЕНЮ ПАУЗИ ---
@onready var pause_menu: Control = $SystemMenu/PauseMenu as Control
@onready var btn_resume: BaseButton = $SystemMenu/PauseMenu/VBoxContainer/BtnResume as BaseButton
@onready var btn_settings: BaseButton = $SystemMenu/PauseMenu/VBoxContainer/BtnSettings as BaseButton
@onready var btn_quit: BaseButton = $SystemMenu/PauseMenu/VBoxContainer/BtnQuit as BaseButton

var player_node: Player = null
var game_paused: bool = false
var selected_slot_index: int = -1
var _fps_timer: float = 0.0

# Програмні модулі інтерфейсу
var _character_window: CharacterWindow = null
var _item_action_card: ItemActionCard = null
var _touch_controls: TouchControls = null
var _settings_window: SettingsWindow = null
var _dialogue_window: NpcDialogueWindow = null
var _shop_window: ShopWindow = null
var _blacksmith_window: BlacksmithWindow = null
var _codex_window: CodexWindow = null
var _active_npc: NpcBase = null
var _hud_info_label: Label = null
var _hud_clock_label: Label = null
var _fps_label: Label = null
var _autosave_label: Label = null

func _ready() -> void:
	add_to_group("GameUI")

	# 1. Ховаємо зайві вікна на старті
	if gameplay_hud != null:
		gameplay_hud.show()
	if death_screen != null:
		death_screen.hide()
	if windows != null:
		windows.hide()
	if system_menu != null:
		system_menu.hide()

	# 2. Гарантуємо перехоплення кліків миші елементами UI (щоб не було випадкових атак)
	if inventory_background != null:
		inventory_background.mouse_filter = Control.MOUSE_FILTER_STOP
	if btn_inventory_open != null:
		btn_inventory_open.mouse_filter = Control.MOUSE_FILTER_STOP
		btn_inventory_open.focus_mode = Control.FOCUS_NONE

	# 3. Підключаємо кнопки
	if btn_respawn != null:
		btn_respawn.pressed.connect(_on_respawn_pressed)
	if btn_resume != null:
		btn_resume.pressed.connect(toggle_pause)
	if btn_settings != null:
		btn_settings.pressed.connect(_on_settings_pressed)
	if btn_quit != null:
		btn_quit.pressed.connect(_on_quit_pressed)
	if btn_inventory_open != null:
		btn_inventory_open.pressed.connect(toggle_inventory)

	# 4. Створюємо touch-friendly модулі та вікно налаштувань
	_setup_dynamic_ui_panels()
	_setup_inventory_slot_interactions()

	# 5. Підписуємося на глобальні налаштування, ігровий час та збереження
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		settings.settings_changed.connect(_apply_ui_settings)
		settings.hud_hidden_changed.connect(_on_hud_hidden_changed)
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		tm.time_updated.connect(_on_time_updated)
		_refresh_clock_label()
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.game_saved.connect(_on_game_saved)
	_apply_ui_settings()

	# 6. Шукаємо гравця і підключаємо сигнали
	await get_tree().process_frame
	var found_player: Node = get_tree().get_first_node_in_group("Player")
	if found_player is Player:
		player_node = found_player as Player

	if player_node != null and is_instance_valid(player_node):
		player_node.health_changed.connect(_on_health_changed)
		player_node.player_died.connect(_on_player_died)
		player_node.inventory_updated.connect(_on_inventory_or_equipment_changed)
		player_node.equipment_changed.connect(_on_inventory_or_equipment_changed)
		player_node.gold_changed.connect(_on_player_meta_changed)
		player_node.level_changed.connect(_on_player_meta_changed)
		player_node.experience_changed.connect(_on_experience_changed)

		if player_node.stats != null:
			player_node.stats.stats_recalculated.connect(_on_stats_changed)
		if player_node.experience != null:
			player_node.experience.stat_points_changed.connect(_on_player_meta_changed)

		if player_node.stats != null and player_node.health != null and health_bar != null:
			health_bar.max_value = player_node.stats.get_stat("max_health")
			health_bar.value = player_node.health.current_health

		_refresh_all_ui()

func _process(delta: float) -> void:
	if _fps_label == null or not _fps_label.visible:
		return
	_fps_timer += delta
	if _fps_timer >= 0.3:
		_fps_timer = 0.0
		_fps_label.text = "FPS: %d" % Engine.get_frames_per_second()

## Створення вікна характеристик, картки предмета, сенсорних кнопок, FPS та налаштувань
func _setup_dynamic_ui_panels() -> void:
	if windows != null:
		_character_window = CharacterWindow.new()
		_character_window.mouse_filter = Control.MOUSE_FILTER_STOP
		_character_window.unequip_requested.connect(_on_unequip_requested)
		_character_window.allocate_stat_requested.connect(_on_allocate_stat_requested)
		_character_window.open_codex_requested.connect(toggle_codex)
		windows.add_child(_character_window)

		_item_action_card = ItemActionCard.new()
		_item_action_card.mouse_filter = Control.MOUSE_FILTER_STOP
		_item_action_card.equip_requested.connect(_on_equip_requested)
		_item_action_card.use_requested.connect(_on_use_requested)
		_item_action_card.drop_requested.connect(_on_drop_requested)
		_item_action_card.card_closed.connect(_on_item_card_closed)
		windows.add_child(_item_action_card)

	if gameplay_hud != null:
		_hud_info_label = Label.new()
		_hud_info_label.name = "HUDLevelGoldLabel"
		_hud_info_label.position = Vector2(64.0, 42.0)
		_hud_info_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hud_info_label.add_theme_font_size_override("font_size", 15)
		_hud_info_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
		_hud_info_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.05))
		_hud_info_label.add_theme_constant_override("outline_size", 3)
		_hud_info_label.text = "Рівень 1  |  XP: 0/100  |  Золото: 0"
		gameplay_hud.add_child(_hud_info_label)

		_fps_label = Label.new()
		_fps_label.name = "HUDFpsLabel"
		_fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_fps_label.anchor_left = 1.0
		_fps_label.anchor_right = 1.0
		_fps_label.offset_left = -130.0
		_fps_label.offset_right = -20.0
		_fps_label.offset_top = 16.0
		_fps_label.offset_bottom = 44.0
		_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fps_label.add_theme_font_size_override("font_size", 16)
		_fps_label.add_theme_color_override("font_color", Color(0.65, 1.0, 0.55))
		_fps_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.05))
		_fps_label.add_theme_constant_override("outline_size", 3)
		_fps_label.text = "FPS: 60"
		_fps_label.visible = false
		gameplay_hud.add_child(_fps_label)

		_touch_controls = TouchControls.new()
		_touch_controls.move_axis_changed.connect(_on_touch_move_axis)
		_touch_controls.attack_pressed.connect(_on_touch_attack_pressed)
		gameplay_hud.add_child(_touch_controls)

		# Годинник ігрового часу зверху по центру екрана
		_hud_clock_label = Label.new()
		_hud_clock_label.name = "HUDClockLabel"
		_hud_clock_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_hud_clock_label.anchor_left = 0.5
		_hud_clock_label.anchor_right = 0.5
		_hud_clock_label.anchor_top = 0.0
		_hud_clock_label.anchor_bottom = 0.0
		_hud_clock_label.offset_left = -180.0
		_hud_clock_label.offset_right = 180.0
		_hud_clock_label.offset_top = 14.0
		_hud_clock_label.offset_bottom = 44.0
		_hud_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hud_clock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hud_clock_label.add_theme_font_size_override("font_size", 16)
		_hud_clock_label.add_theme_color_override("font_color", Color(0.98, 0.93, 0.76))
		_hud_clock_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.05))
		_hud_clock_label.add_theme_constant_override("outline_size", 3)
		_hud_clock_label.text = "День 1 • 08:00 (День)"
		gameplay_hud.add_child(_hud_clock_label)

		# Ненав'язливий індикатор автозбереження у верхньому лівому/нижньому куті HUD
		_autosave_label = Label.new()
		_autosave_label.name = "HUDAutosaveLabel"
		_autosave_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_autosave_label.anchor_left = 1.0
		_autosave_label.anchor_right = 1.0
		_autosave_label.anchor_top = 0.0
		_autosave_label.anchor_bottom = 0.0
		_autosave_label.offset_left = -240.0
		_autosave_label.offset_right = -20.0
		_autosave_label.offset_top = 46.0
		_autosave_label.offset_bottom = 74.0
		_autosave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_autosave_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_autosave_label.add_theme_font_size_override("font_size", 14)
		_autosave_label.add_theme_color_override("font_color", Color(0.62, 0.96, 0.68))
		_autosave_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.05))
		_autosave_label.add_theme_constant_override("outline_size", 3)
		_autosave_label.text = "Автозбереження ✓"
		_autosave_label.hide()
		gameplay_hud.add_child(_autosave_label)

	_dialogue_window = NpcDialogueWindow.new()
	_dialogue_window.trade_requested.connect(_on_npc_trade_requested)
	_dialogue_window.workshop_requested.connect(_on_npc_workshop_requested)
	_dialogue_window.closed.connect(_on_npc_dialogue_closed)
	add_child(_dialogue_window)

	_shop_window = ShopWindow.new()
	_shop_window.closed.connect(_on_npc_shop_closed)
	add_child(_shop_window)

	_blacksmith_window = BlacksmithWindow.new()
	_blacksmith_window.closed.connect(_on_npc_shop_closed)
	add_child(_blacksmith_window)

	_codex_window = CodexWindow.new()
	_codex_window.closed.connect(_on_codex_closed)
	add_child(_codex_window)

	_settings_window = SettingsWindow.new()
	add_child(_settings_window)

## Застосування всіх перемикачів видимості інтерфейсу з GameSettings
func _apply_ui_settings() -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings == null:
		return

	var hide_all: bool = settings.hud_hidden
	if gameplay_hud != null:
		gameplay_hud.visible = not hide_all
	if hide_all and windows != null:
		windows.hide()

	if health_bar != null:
		health_bar.visible = settings.show_hud_health_bar
	if _hud_info_label != null:
		_hud_info_label.visible = settings.show_hud_info_bar
	if _hud_clock_label != null:
		_hud_clock_label.visible = settings.show_hud_info_bar
	if btn_inventory_open != null:
		btn_inventory_open.visible = settings.show_inventory_button
	if _fps_label != null:
		_fps_label.visible = settings.show_fps_counter
	if _touch_controls != null:
		_touch_controls.set_force_enabled(settings.force_touch_controls)

	_sync_touch_controls_state()

func _on_hud_hidden_changed(_is_hidden: bool) -> void:
	_apply_ui_settings()

func _on_time_updated(_hour: float, _day: int) -> void:
	_refresh_clock_label()

func _refresh_clock_label() -> void:
	if _hud_clock_label == null:
		return
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		_hud_clock_label.text = "%s (%s)" % [tm.get_formatted_time(), tm.get_phase_name_uk()]

func _on_game_saved(_slot: int, success: bool) -> void:
	if not success or _autosave_label == null:
		return
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.hud_hidden:
		return
	_autosave_label.modulate.a = 1.0
	_autosave_label.show()
	var tween: Tween = create_tween()
	tween.tween_interval(1.2)
	tween.tween_property(_autosave_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(_autosave_label.hide)

func _exit_tree() -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		if settings.settings_changed.is_connected(_apply_ui_settings):
			settings.settings_changed.disconnect(_apply_ui_settings)
		if settings.hud_hidden_changed.is_connected(_on_hud_hidden_changed):
			settings.hud_hidden_changed.disconnect(_on_hud_hidden_changed)
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null and tm.time_updated.is_connected(_on_time_updated):
		tm.time_updated.disconnect(_on_time_updated)
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null and save_mgr.game_saved.is_connected(_on_game_saved):
		save_mgr.game_saved.disconnect(_on_game_saved)

## Примусове увімкнення/вимкнення мобільних кнопок (для тесту на ПК з Адмін-панелі)
func set_touch_controls_override(enabled: bool) -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		settings.force_touch_controls = enabled
		settings.save_settings()
		settings.settings_changed.emit()
	elif _touch_controls != null:
		_touch_controls.set_force_enabled(enabled)

func _on_touch_move_axis(axis: float) -> void:
	if player_node != null and is_instance_valid(player_node):
		player_node.set_touch_move_axis(axis)

func _on_touch_attack_pressed() -> void:
	if player_node != null and is_instance_valid(player_node):
		player_node.perform_attack()

func _sync_touch_controls_state() -> void:
	if _touch_controls == null:
		return
	var settings: GameSettings = GameSettings.get_instance()
	var hide_all: bool = settings != null and settings.hud_hidden
	var inv_open: bool = windows != null and windows.visible
	var dead_open: bool = death_screen != null and death_screen.visible
	var settings_open: bool = _settings_window != null and _settings_window.visible
	var npc_ui_open: bool = _is_any_npc_window_open()
	var codex_open: bool = _codex_window != null and _codex_window.visible
	_touch_controls.set_gameplay_active(not hide_all and not inv_open and not game_paused and not dead_open and not settings_open and not npc_ui_open and not codex_open)

func _is_any_npc_window_open() -> bool:
	return (
		(_dialogue_window != null and _dialogue_window.visible)
		or (_shop_window != null and _shop_window.visible)
		or (_blacksmith_window != null and _blacksmith_window.visible)
	)

## Відкриття вікна діалогу з NPC (викликається з NpcBase по клавіші E)
func open_npc_dialogue(npc: NpcBase) -> void:
	if npc == null or not is_instance_valid(npc) or game_paused:
		return
	if windows != null and windows.visible:
		toggle_inventory()
	_active_npc = npc
	if _dialogue_window != null:
		_dialogue_window.open_dialogue(npc)
	_sync_touch_controls_state()

## Закриття діалогу, крамниці та кузні NPC із завершенням стану взаємодії
func close_npc_windows() -> void:
	if _dialogue_window != null and _dialogue_window.visible:
		_dialogue_window.hide()
	if _shop_window != null and _shop_window.visible:
		_shop_window.hide()
	if _blacksmith_window != null and _blacksmith_window.visible:
		_blacksmith_window.hide()
	if _active_npc != null and is_instance_valid(_active_npc):
		_active_npc.end_interaction()
	_active_npc = null
	_sync_touch_controls_state()

func _on_npc_trade_requested(npc: NpcBase) -> void:
	if _shop_window != null and player_node != null and is_instance_valid(player_node):
		_active_npc = npc
		_shop_window.open_shop(npc, player_node)
	_sync_touch_controls_state()

func _on_npc_workshop_requested(npc: NpcBase) -> void:
	if _blacksmith_window != null and player_node != null and is_instance_valid(player_node):
		_active_npc = npc
		_blacksmith_window.open_workshop(npc, player_node)
	_sync_touch_controls_state()

func _on_npc_dialogue_closed() -> void:
	if (_shop_window != null and _shop_window.visible) or (_blacksmith_window != null and _blacksmith_window.visible):
		return
	if _active_npc != null and is_instance_valid(_active_npc):
		_active_npc.end_interaction()
	_active_npc = null
	_sync_touch_controls_state()

func _on_npc_shop_closed() -> void:
	if _active_npc != null and is_instance_valid(_active_npc):
		_active_npc.end_interaction()
	_active_npc = null
	_sync_touch_controls_state()

## Відкриття або закриття вікна Кодексу / Колекції (клавіша K або кнопка у вікні Персонажа)
func toggle_codex() -> void:
	if _codex_window == null or player_node == null or not is_instance_valid(player_node):
		return
	if _codex_window.visible:
		_codex_window.close_codex()
	else:
		var settings: GameSettings = GameSettings.get_instance()
		if settings != null and settings.hud_hidden:
			settings.toggle_hud_hidden()
		if windows != null and windows.visible:
			toggle_inventory()
		close_npc_windows()
		_codex_window.open_codex(player_node)
		_sync_touch_controls_state()

func _on_codex_closed() -> void:
	_sync_touch_controls_state()

## Підключення обробки кліків і тапів до кожного слота інвентарю
func _setup_inventory_slot_interactions() -> void:
	if inventory_grid == null:
		return

	var slots: Array[Node] = inventory_grid.get_children()
	for i: int in range(slots.size()):
		var slot: Control = slots[i] as Control
		if slot == null:
			continue
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		slot.gui_input.connect(_on_slot_gui_input.bind(i))

func _on_slot_gui_input(event: InputEvent, slot_index: int) -> void:
	var is_tap_or_click: bool = false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			is_tap_or_click = true
	elif event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			is_tap_or_click = true

	if not is_tap_or_click:
		return

	get_viewport().set_input_as_handled()
	_select_inventory_slot(slot_index)

## Вибір слота інвентарю з відкриттям touch-friendly картки дій
func _select_inventory_slot(slot_index: int) -> void:
	if player_node == null or not is_instance_valid(player_node):
		return

	if slot_index < 0 or slot_index >= player_node.inventory.size():
		selected_slot_index = -1
		if _item_action_card != null:
			_item_action_card.close_card()
		update_inventory_visuals()
		return

	selected_slot_index = slot_index
	if _item_action_card != null:
		_item_action_card.show_item(slot_index, player_node.inventory[slot_index])
	update_inventory_visuals()

## Оновлення відображення всіх слотів інвентарю та підсвічування обраного слота
func update_inventory_visuals() -> void:
	if inventory_grid == null or player_node == null or not is_instance_valid(player_node):
		return

	var slots: Array[Node] = inventory_grid.get_children()
	var items: Array[ItemData] = player_node.inventory

	for i: int in range(slots.size()):
		var slot: Control = slots[i] as Control
		if slot == null:
			continue

		var icon_node: TextureRect = slot.get_node_or_null("Icon") as TextureRect
		var amount_label: Label = slot.get_node_or_null("AmountLabel") as Label

		if icon_node == null and slot is TextureRect:
			icon_node = slot as TextureRect

		if i < items.size():
			var item: ItemData = items[i]
			if icon_node != null:
				icon_node.texture = item.icon
			slot.tooltip_text = (item as EquipmentData).get_display_name() if item is EquipmentData else item.name

			if amount_label != null:
				if item.quantity > 1:
					amount_label.text = str(item.quantity)
					amount_label.show()
				else:
					amount_label.hide()
		else:
			if icon_node != null:
				icon_node.texture = null
			slot.tooltip_text = ""
			if amount_label != null:
				amount_label.hide()

		slot.modulate = Color(1.25, 1.12, 0.72, 1.0) if (i == selected_slot_index and i < items.size()) else Color.WHITE

	if selected_slot_index >= items.size():
		selected_slot_index = -1
		if _item_action_card != null:
			_item_action_card.close_card()
	elif selected_slot_index >= 0 and _item_action_card != null and _item_action_card.visible:
		_item_action_card.show_item(selected_slot_index, items[selected_slot_index])

## Оновлення HUD-рядка рівня, досвіду та золота
func _refresh_hud_info() -> void:
	if _hud_info_label == null or player_node == null or not is_instance_valid(player_node):
		return
	var lvl: int = player_node.experience.current_level if player_node.experience != null else 1
	var xp_cur: int = player_node.experience.current_xp if player_node.experience != null else 0
	var xp_next: int = player_node.experience.get_xp_for_next_level() if player_node.experience != null else 100
	var free_pts: int = player_node.experience.unspent_stat_points if player_node.experience != null else 0
	var pts_suffix: String = "  (+%d очок!)" % free_pts if free_pts > 0 else ""
	_hud_info_label.text = "Рівень %d%s  |  XP: %d/%d  |  Золото: %d" % [lvl, pts_suffix, xp_cur, xp_next, player_node.gold]

func _refresh_all_ui() -> void:
	update_inventory_visuals()
	_refresh_hud_info()
	if _character_window != null and player_node != null:
		_character_window.refresh_from_player(player_node)

# --- ОБРОБНИКИ ДІЙ ІЗ ПРЕДМЕТАМИ ТА ХАРАКТЕРИСТИКАМИ ---
func _on_equip_requested(slot_index: int) -> void:
	if player_node != null and is_instance_valid(player_node):
		if player_node.equip_from_inventory(slot_index):
			selected_slot_index = -1
			if _item_action_card != null:
				_item_action_card.close_card()
			_refresh_all_ui()

func _on_use_requested(slot_index: int) -> void:
	if player_node != null and is_instance_valid(player_node):
		player_node.use_consumable_from_inventory(slot_index)
		_refresh_all_ui()

func _on_drop_requested(slot_index: int) -> void:
	if player_node != null and is_instance_valid(player_node):
		if player_node.drop_from_inventory(slot_index):
			selected_slot_index = -1
			if _item_action_card != null:
				_item_action_card.close_card()
			_refresh_all_ui()

func _on_item_card_closed() -> void:
	selected_slot_index = -1
	update_inventory_visuals()

func _on_unequip_requested(slot_type: int) -> void:
	if player_node != null and is_instance_valid(player_node):
		player_node.unequip_to_inventory(slot_type)
		_refresh_all_ui()

func _on_allocate_stat_requested(stat_name: String) -> void:
	if player_node != null and is_instance_valid(player_node) and player_node.experience != null:
		player_node.experience.allocate_stat_point(stat_name, 1)
		_refresh_all_ui()

# --- ОБРОБКА ВВОДУ ---
func _input(event: InputEvent) -> void:
	if player_node == null or not is_instance_valid(player_node) or player_node.is_dead:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return

	if event.is_action_pressed("ui_cancel"):
		if _settings_window != null and _settings_window.visible:
			_settings_window.close_settings()
			get_viewport().set_input_as_handled()
			return
		if _codex_window != null and _codex_window.visible:
			_codex_window.close_codex()
			get_viewport().set_input_as_handled()
			return
		if _is_any_npc_window_open():
			close_npc_windows()
			get_viewport().set_input_as_handled()
			return
		if windows != null and windows.visible:
			toggle_inventory()
		else:
			toggle_pause()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("codex"):
		if not game_paused and (_settings_window == null or not _settings_window.visible):
			toggle_codex()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("inventory"):
		var codex_open: bool = _codex_window != null and _codex_window.visible
		if not game_paused and not _is_any_npc_window_open() and not codex_open and (_settings_window == null or not _settings_window.visible):
			toggle_inventory()
			get_viewport().set_input_as_handled()

func toggle_inventory() -> void:
	if windows == null:
		return
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.hud_hidden:
		settings.toggle_hud_hidden()

	windows.visible = not windows.visible
	if windows.visible:
		_refresh_all_ui()
	else:
		selected_slot_index = -1
		if _item_action_card != null:
			_item_action_card.close_card()
	_sync_touch_controls_state()

func toggle_pause() -> void:
	game_paused = not game_paused
	get_tree().paused = game_paused
	if system_menu != null:
		system_menu.visible = game_paused
	if not game_paused and _settings_window != null:
		_settings_window.close_settings()
	_sync_touch_controls_state()

# --- РЕАКЦІЇ НА СТАН ГРАВЦЯ ---
func _on_health_changed(new_health: float) -> void:
	if health_bar != null:
		if player_node != null and is_instance_valid(player_node) and player_node.stats != null:
			health_bar.max_value = player_node.stats.get_stat("max_health")
		health_bar.value = new_health
	if _character_window != null and windows != null and windows.visible and player_node != null:
		_character_window.refresh_from_player(player_node)

func _on_inventory_or_equipment_changed() -> void:
	_refresh_all_ui()

func _on_player_meta_changed(_value: int) -> void:
	_refresh_all_ui()

func _on_experience_changed(_cur_xp: int, _next_xp: int) -> void:
	_refresh_hud_info()
	if _character_window != null and windows != null and windows.visible and player_node != null:
		_character_window.refresh_from_player(player_node)

func _on_stats_changed() -> void:
	if _character_window != null and windows != null and windows.visible and player_node != null:
		_character_window.refresh_from_player(player_node)

func _on_player_died() -> void:
	selected_slot_index = -1
	close_npc_windows()
	if _codex_window != null and _codex_window.visible:
		_codex_window.close_codex()
	if _item_action_card != null:
		_item_action_card.close_card()
	if _settings_window != null:
		_settings_window.close_settings()
	if windows != null:
		windows.hide()
	if system_menu != null:
		system_menu.hide()
	if death_screen != null:
		death_screen.show()
	_sync_touch_controls_state()

# --- ОБРОБНИКИ КНОПОК ---
func _on_settings_pressed() -> void:
	if _settings_window != null:
		_settings_window.open_settings()
	_sync_touch_controls_state()

func _on_respawn_pressed() -> void:
	if death_screen != null:
		death_screen.hide()
	if player_node != null and is_instance_valid(player_node):
		player_node.respawn()
	_sync_touch_controls_state()

func _on_quit_pressed() -> void:
	# Миттєве автозбереження перед виходом у головне меню
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave(true)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ui/MainMenu.tscn")
