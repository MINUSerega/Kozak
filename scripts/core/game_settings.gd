extends Node
class_name GameSettings

## Сигнал зміни будь-якого налаштування (звук, графіка, елементи HUD, керування)
signal settings_changed
## Сигнал перемикання режиму приховування всього інтерфейсу (F9 / L3)
signal hud_hidden_changed(is_hidden: bool)

const SETTINGS_FILE_PATH: String = "user://settings.cfg"

## Доступні роздільні здатності для ПК
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160)
]

## Доступні варіанти ліміту FPS (0 = без обмежень)
const FPS_OPTIONS: Array[int] = [0, 30, 60, 120, 144]

static var _instance: GameSettings = null

# --- ЗВУК ---
var master_volume: float = 1.0
var music_volume: float = 0.8
var sfx_volume: float = 0.9
var mute_all: bool = false

# --- ГРАФІКА ---
var fullscreen: bool = true
var resolution_index: int = 2
var vsync: bool = true
var max_fps: int = 0

# --- ІНТЕРФЕЙС / HUD ---
var show_damage_dealt: bool = true
var show_damage_taken: bool = true
var show_heal_numbers: bool = true
var show_evade_text: bool = true
var show_hud_health_bar: bool = true
var show_overhead_health_bar: bool = true
var show_hud_info_bar: bool = true
var show_inventory_button: bool = true
var show_enemy_bars: bool = true
var show_fps_counter: bool = false
var force_touch_controls: bool = false
var show_character_panel: bool = true

# --- КЕРУВАННЯ ТА ГЕЙМПАД ---
var gamepad_enabled: bool = true
var gamepad_vibration: bool = true
var gamepad_deadzone: float = 0.22

# Тимчасовий стан приховування всього UI під час гри (клавіша F9)
var hud_hidden: bool = false

## Повертає активний екземпляр налаштувань гри
static func get_instance() -> GameSettings:
	return _instance

func _ready() -> void:
	_instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	setup_input_bindings()
	apply_all()

func _input(event: InputEvent) -> void:
	# Гаряча клавіша приховування/показу всього інтерфейсу (F9, Alt+H або L3 на геймпаді)
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return

	if event.is_action_pressed("toggle_hud"):
		toggle_hud_hidden()
		get_viewport().set_input_as_handled()
		return

	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo and key_ev.alt_pressed and key_ev.physical_keycode == KEY_H:
			toggle_hud_hidden()
			get_viewport().set_input_as_handled()

## Перемикання повного приховування інтерфейсу (для скріншотів та чистого екрана)
func toggle_hud_hidden() -> void:
	hud_hidden = not hud_hidden
	hud_hidden_changed.emit(hud_hidden)

## Завантаження налаштувань із user://settings.cfg
func load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SETTINGS_FILE_PATH) != OK:
		return

	master_volume = clampf(float(cfg.get_value("audio", "master_volume", 1.0)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("audio", "music_volume", 0.8)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.9)), 0.0, 1.0)
	mute_all = bool(cfg.get_value("audio", "mute_all", false))

	fullscreen = bool(cfg.get_value("graphics", "fullscreen", true))
	resolution_index = clampi(int(cfg.get_value("graphics", "resolution_index", 2)), 0, RESOLUTIONS.size() - 1)
	vsync = bool(cfg.get_value("graphics", "vsync", true))
	max_fps = maxi(0, int(cfg.get_value("graphics", "max_fps", 0)))

	show_damage_dealt = bool(cfg.get_value("ui", "show_damage_dealt", true))
	show_damage_taken = bool(cfg.get_value("ui", "show_damage_taken", true))
	show_heal_numbers = bool(cfg.get_value("ui", "show_heal_numbers", true))
	show_evade_text = bool(cfg.get_value("ui", "show_evade_text", true))
	show_hud_health_bar = bool(cfg.get_value("ui", "show_hud_health_bar", true))
	show_overhead_health_bar = bool(cfg.get_value("ui", "show_overhead_health_bar", true))
	show_hud_info_bar = bool(cfg.get_value("ui", "show_hud_info_bar", true))
	show_inventory_button = bool(cfg.get_value("ui", "show_inventory_button", true))
	show_enemy_bars = bool(cfg.get_value("ui", "show_enemy_bars", true))
	show_fps_counter = bool(cfg.get_value("ui", "show_fps_counter", false))
	force_touch_controls = bool(cfg.get_value("ui", "force_touch_controls", false))
	show_character_panel = bool(cfg.get_value("ui", "show_character_panel", true))

	gamepad_enabled = bool(cfg.get_value("controls", "gamepad_enabled", true))
	gamepad_vibration = bool(cfg.get_value("controls", "gamepad_vibration", true))
	gamepad_deadzone = clampf(float(cfg.get_value("controls", "gamepad_deadzone", 0.22)), 0.05, 0.5)

## Збереження налаштувань у user://settings.cfg
func save_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()

	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "mute_all", mute_all)

	cfg.set_value("graphics", "fullscreen", fullscreen)
	cfg.set_value("graphics", "resolution_index", resolution_index)
	cfg.set_value("graphics", "vsync", vsync)
	cfg.set_value("graphics", "max_fps", max_fps)

	cfg.set_value("ui", "show_damage_dealt", show_damage_dealt)
	cfg.set_value("ui", "show_damage_taken", show_damage_taken)
	cfg.set_value("ui", "show_heal_numbers", show_heal_numbers)
	cfg.set_value("ui", "show_evade_text", show_evade_text)
	cfg.set_value("ui", "show_hud_health_bar", show_hud_health_bar)
	cfg.set_value("ui", "show_overhead_health_bar", show_overhead_health_bar)
	cfg.set_value("ui", "show_hud_info_bar", show_hud_info_bar)
	cfg.set_value("ui", "show_inventory_button", show_inventory_button)
	cfg.set_value("ui", "show_enemy_bars", show_enemy_bars)
	cfg.set_value("ui", "show_fps_counter", show_fps_counter)
	cfg.set_value("ui", "force_touch_controls", force_touch_controls)
	cfg.set_value("ui", "show_character_panel", show_character_panel)

	cfg.set_value("controls", "gamepad_enabled", gamepad_enabled)
	cfg.set_value("controls", "gamepad_vibration", gamepad_vibration)
	cfg.set_value("controls", "gamepad_deadzone", gamepad_deadzone)

	var err: Error = cfg.save(SETTINGS_FILE_PATH)
	if err != OK:
		push_warning("GameSettings: Не вдалося зберегти налаштування -> " + SETTINGS_FILE_PATH)

## Серіалізація поточних налаштувань у словник (для знімка перед редагуванням і відкату змін)
func to_dict() -> Dictionary:
	return {
		"master_volume": master_volume,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"mute_all": mute_all,
		"fullscreen": fullscreen,
		"resolution_index": resolution_index,
		"vsync": vsync,
		"max_fps": max_fps,
		"show_damage_dealt": show_damage_dealt,
		"show_damage_taken": show_damage_taken,
		"show_heal_numbers": show_heal_numbers,
		"show_evade_text": show_evade_text,
		"show_hud_health_bar": show_hud_health_bar,
		"show_overhead_health_bar": show_overhead_health_bar,
		"show_hud_info_bar": show_hud_info_bar,
		"show_inventory_button": show_inventory_button,
		"show_enemy_bars": show_enemy_bars,
		"show_fps_counter": show_fps_counter,
		"force_touch_controls": force_touch_controls,
		"show_character_panel": show_character_panel,
		"gamepad_enabled": gamepad_enabled,
		"gamepad_vibration": gamepad_vibration,
		"gamepad_deadzone": gamepad_deadzone
	}

## Відновлення налаштувань зі словника (наприклад, при скасуванні незбережених змін)
func from_dict(data: Dictionary, apply_immediately: bool = true) -> void:
	if data.is_empty():
		return
	master_volume = clampf(float(data.get("master_volume", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(data.get("music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(data.get("sfx_volume", sfx_volume)), 0.0, 1.0)
	mute_all = bool(data.get("mute_all", mute_all))

	fullscreen = bool(data.get("fullscreen", fullscreen))
	resolution_index = clampi(int(data.get("resolution_index", resolution_index)), 0, RESOLUTIONS.size() - 1)
	vsync = bool(data.get("vsync", vsync))
	max_fps = maxi(0, int(data.get("max_fps", max_fps)))

	show_damage_dealt = bool(data.get("show_damage_dealt", show_damage_dealt))
	show_damage_taken = bool(data.get("show_damage_taken", show_damage_taken))
	show_heal_numbers = bool(data.get("show_heal_numbers", show_heal_numbers))
	show_evade_text = bool(data.get("show_evade_text", show_evade_text))
	show_hud_health_bar = bool(data.get("show_hud_health_bar", show_hud_health_bar))
	show_overhead_health_bar = bool(data.get("show_overhead_health_bar", show_overhead_health_bar))
	show_hud_info_bar = bool(data.get("show_hud_info_bar", show_hud_info_bar))
	show_inventory_button = bool(data.get("show_inventory_button", show_inventory_button))
	show_enemy_bars = bool(data.get("show_enemy_bars", show_enemy_bars))
	show_fps_counter = bool(data.get("show_fps_counter", show_fps_counter))
	force_touch_controls = bool(data.get("force_touch_controls", force_touch_controls))
	show_character_panel = bool(data.get("show_character_panel", show_character_panel))

	gamepad_enabled = bool(data.get("gamepad_enabled", gamepad_enabled))
	gamepad_vibration = bool(data.get("gamepad_vibration", gamepad_vibration))
	gamepad_deadzone = clampf(float(data.get("gamepad_deadzone", gamepad_deadzone)), 0.05, 0.5)

	if apply_immediately:
		apply_all()

## Скидання всіх параметрів до стандартних значень (save_immediately = false для прев'ю до збереження)
func reset_to_defaults(save_immediately: bool = true) -> void:
	master_volume = 1.0
	music_volume = 0.8
	sfx_volume = 0.9
	mute_all = false

	fullscreen = true
	resolution_index = 2
	vsync = true
	max_fps = 0

	show_damage_dealt = true
	show_damage_taken = true
	show_heal_numbers = true
	show_evade_text = true
	show_hud_health_bar = true
	show_overhead_health_bar = true
	show_hud_info_bar = true
	show_inventory_button = true
	show_enemy_bars = true
	show_fps_counter = false
	force_touch_controls = false

	gamepad_enabled = true
	gamepad_vibration = true
	gamepad_deadzone = 0.22

	apply_all()
	if save_immediately:
		save_settings()

## Застосування всіх налаштувань до рушія Godot
func apply_all() -> void:
	apply_audio()
	apply_graphics()
	setup_input_bindings()
	settings_changed.emit()

## Застосування гучності на звукові шини (Master, Music, SFX)
func apply_audio() -> void:
	_apply_bus_volume("Master", master_volume, mute_all)
	_apply_bus_volume("Music", music_volume, mute_all)
	_apply_bus_volume("SFX", sfx_volume, mute_all)

func _apply_bus_volume(bus_name: String, linear_vol: float, is_muted: bool) -> void:
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx == -1:
		return
	var clamped: float = clampf(linear_vol, 0.0, 1.0)
	AudioServer.set_bus_mute(bus_idx, is_muted or clamped <= 0.001)
	if clamped > 0.001:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(clamped))

## Застосування параметрів графіки (екран, VSync, ліміт FPS)
func apply_graphics() -> void:
	Engine.max_fps = max_fps
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	)

	# На мобільних платформах не змінюємо режим вікна ПК
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		return

	var dm: Node = get_node_or_null("/root/DisplayManager")
	if dm != null:
		if fullscreen:
			if dm.has_method("set_fullscreen_mode"):
				dm.call("set_fullscreen_mode")
		else:
			if dm.has_method("set_windowed_mode"):
				dm.call("set_windowed_mode")
			var res: Vector2i = RESOLUTIONS[clampi(resolution_index, 0, RESOLUTIONS.size() - 1)]
			if dm.has_method("set_resolution"):
				dm.call("set_resolution", res.x, res.y)

## Налаштування прив'язок клавіатури (F9) та геймпада (Xbox / PlayStation / Bluetooth)
func setup_input_bindings() -> void:
	if not InputMap.has_action("toggle_hud"):
		InputMap.add_action("toggle_hud")

	var key_f9: InputEventKey = InputEventKey.new()
	key_f9.physical_keycode = KEY_F9
	if not InputMap.action_has_event("toggle_hud", key_f9):
		InputMap.action_add_event("toggle_hud", key_f9)

	if not InputMap.has_action("codex"):
		InputMap.add_action("codex")
	var key_k: InputEventKey = InputEventKey.new()
	key_k.physical_keycode = KEY_K
	if not InputMap.action_has_event("codex", key_k):
		InputMap.action_add_event("codex", key_k)

	# Очищаємо старі події геймпада перед повторним додаванням (враховує gamepad_enabled і deadzone)
	var managed_actions: Array[String] = ["ui_left", "ui_right", "attack", "interact", "inventory", "ui_cancel", "toggle_hud"]
	for act_name: String in managed_actions:
		if not InputMap.has_action(act_name):
			continue
		var existing: Array[InputEvent] = InputMap.action_get_events(act_name)
		for ev: InputEvent in existing:
			if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
				InputMap.action_erase_event(act_name, ev)

	if not gamepad_enabled:
		return

	InputMap.action_set_deadzone("ui_left", gamepad_deadzone)
	InputMap.action_set_deadzone("ui_right", gamepad_deadzone)

	# Лівий стік + хрестовина (D-Pad) для руху
	_add_joy_axis("ui_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis("ui_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_button("ui_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy_button("ui_right", JOY_BUTTON_DPAD_RIGHT)

	# Атака: X / Square або RB / R1
	_add_joy_button("attack", JOY_BUTTON_X)
	_add_joy_button("attack", JOY_BUTTON_RIGHT_SHOULDER)

	# Взаємодія / Підбір луту: A / Cross
	_add_joy_button("interact", JOY_BUTTON_A)

	# Інвентар: Y / Triangle або Back / Select
	_add_joy_button("inventory", JOY_BUTTON_Y)
	_add_joy_button("inventory", JOY_BUTTON_BACK)

	# Пауза / Назад: Start / Options або B / Circle
	_add_joy_button("ui_cancel", JOY_BUTTON_START)
	_add_joy_button("ui_cancel", JOY_BUTTON_B)

	# Приховати / показати UI: L3 (натискання лівого стіка)
	_add_joy_button("toggle_hud", JOY_BUTTON_LEFT_STICK)

func _add_joy_button(action_name: String, button_idx: JoyButton) -> void:
	if not InputMap.has_action(action_name):
		return
	var ev: InputEventJoypadButton = InputEventJoypadButton.new()
	ev.button_index = button_idx
	if not InputMap.action_has_event(action_name, ev):
		InputMap.action_add_event(action_name, ev)

func _add_joy_axis(action_name: String, axis_idx: JoyAxis, axis_val: float) -> void:
	if not InputMap.has_action(action_name):
		return
	var ev: InputEventJoypadMotion = InputEventJoypadMotion.new()
	ev.axis = axis_idx
	ev.axis_value = axis_val
	if not InputMap.action_has_event(action_name, ev):
		InputMap.action_add_event(action_name, ev)

## Коротка вібрація геймпада при влучанні чи критичному ударі
func rumble_gamepad(weak_magnitude: float, strong_magnitude: float, duration: float) -> void:
	if not gamepad_enabled or not gamepad_vibration:
		return
	var pads: Array[int] = Input.get_connected_joypads()
	if pads.is_empty():
		return
	Input.start_joy_vibration(pads[0], clampf(weak_magnitude, 0.0, 1.0), clampf(strong_magnitude, 0.0, 1.0), duration)

## Повертає рядок зі списком підключених геймпадів для відображення в меню налаштувань
func get_connected_gamepad_summary() -> String:
	var pads: Array[int] = Input.get_connected_joypads()
	if pads.is_empty():
		return "Геймпад не підключено (підключіть по USB або Bluetooth — запрацює автоматично)"
	var names: Array[String] = []
	for pad_id: int in pads:
		names.append(Input.get_joy_name(pad_id))
	return "Підключено: " + ", ".join(names)
