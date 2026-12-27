extends Node
class_name GameSettings

## Сигнал зміни будь-якого налаштування (гра, звук, графіка, елементи HUD, керування)
signal settings_changed
## Сигнал перемикання режиму приховування всього інтерфейсу (F9 / L3)
signal hud_hidden_changed(is_hidden: bool)

enum WindowModeOption {
	FULLSCREEN = 0,  # Повний екран (ексклюзивний)
	BORDERLESS = 1,  # Без рамок (Borderless Fullscreen)
	WINDOWED = 2     # Віконний режим
}

enum TextSizeOption {
	NORMAL = 0,  # Стандартний розмір шрифту (100%)
	LARGE = 1    # Великий шрифт (+15%) для комфортного читання
}

const SETTINGS_FILE_PATH: String = "user://settings.cfg"

## Доступні роздільні здатності для ПК (у віконному режимі)
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160)
]

## Доступні варіанти ліміту FPS (0 = без обмежень)
const FPS_OPTIONS: Array[int] = [0, 30, 60, 120, 144]

## Стандартні прив'язки клавіш ПК (фізичні коди клавіш — працюють однаково на QWERTY, AZERTY та кирилиці)
const DEFAULT_KEY_BINDINGS: Dictionary = {
	"ui_left": KEY_A,
	"ui_right": KEY_D,
	"attack": KEY_SPACE,
	"interact": KEY_E,
	"pickup_loot": KEY_F,
	"inventory": KEY_I,
	"codex": KEY_K,
	"toggle_hud": KEY_F9
}

## Порядок дій у списку перепризначення клавіш
const REBINDABLE_ACTIONS: Array[String] = [
	"ui_left",
	"ui_right",
	"attack",
	"interact",
	"pickup_loot",
	"inventory",
	"codex",
	"toggle_hud"
]

static var _instance: GameSettings = null

# --- ГРА ТА МОВА ---
var language: String = "uk"
var adaptive_hud: bool = false
var show_tutorial_hints: bool = true
var screen_shake_enabled: bool = true
var auto_hp_threshold_percent: int = 80
var auto_mp_threshold_percent: int = 70

# --- ЗВУК ---
var master_volume: float = 1.0
var music_volume: float = 0.8
var sfx_volume: float = 0.9
var mute_all: bool = false

# --- ГРАФІКА ---
var window_mode: int = WindowModeOption.BORDERLESS
var fullscreen: bool = true
var resolution_index: int = 1
var vsync: bool = true
var max_fps: int = 0
var brightness: float = 1.0
var show_hit_sparks: bool = true

# --- ІНТЕРФЕЙС / HUD ---
var text_size_mode: int = TextSizeOption.NORMAL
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
var key_bindings: Dictionary = DEFAULT_KEY_BINDINGS.duplicate()
var gamepad_enabled: bool = true
var gamepad_vibration: bool = true
var gamepad_deadzone: float = 0.22

# Тимчасовий стан приховування всього UI під час гри (клавіша F9)
var hud_hidden: bool = false

## Повертає активний множник розміру шрифту інтерфейсу (1.0 або 1.15)
func get_text_scale_multiplier() -> float:
	return 1.15 if text_size_mode == TextSizeOption.LARGE else 1.0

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

## Повертає читабельну назву поточної клавіші для дії (наприклад "E", "Space", "F9")
func get_action_key_label(action_name: String) -> String:
	var code: int = int(key_bindings.get(action_name, DEFAULT_KEY_BINDINGS.get(action_name, KEY_NONE)))
	if code <= 0:
		return "—"
	return OS.get_keycode_string(code as Key)

## Перепризначає клавішу для дії; якщо клавіша вже зайнята іншою дією — міняє їх місцями
func set_key_binding(action_name: String, new_physical_keycode: int) -> void:
	if not DEFAULT_KEY_BINDINGS.has(action_name) or new_physical_keycode <= 0:
		return
	var old_code: int = int(key_bindings.get(action_name, DEFAULT_KEY_BINDINGS[action_name]))
	for other_action: String in REBINDABLE_ACTIONS:
		if other_action != action_name and int(key_bindings.get(other_action, 0)) == new_physical_keycode:
			key_bindings[other_action] = old_code
			break
	key_bindings[action_name] = new_physical_keycode
	setup_input_bindings()
	settings_changed.emit()

## Скидання лише прив'язок клавіш ПК до стандартних
func reset_key_bindings() -> void:
	key_bindings = DEFAULT_KEY_BINDINGS.duplicate()
	setup_input_bindings()
	settings_changed.emit()

## Завантаження налаштувань із user://settings.cfg
func load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SETTINGS_FILE_PATH) != OK:
		return

	language = LocalizationManager.normalize_locale(str(cfg.get_value("general", "language", "uk")))
	adaptive_hud = bool(cfg.get_value("general", "adaptive_hud", false))
	show_tutorial_hints = bool(cfg.get_value("general", "show_tutorial_hints", true))
	screen_shake_enabled = bool(cfg.get_value("general", "screen_shake_enabled", true))
	auto_hp_threshold_percent = clampi(int(cfg.get_value("general", "auto_hp_threshold_percent", 80)), 10, 95)
	auto_mp_threshold_percent = clampi(int(cfg.get_value("general", "auto_mp_threshold_percent", 70)), 10, 95)

	master_volume = clampf(float(cfg.get_value("audio", "master_volume", 1.0)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("audio", "music_volume", 0.8)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.9)), 0.0, 1.0)
	mute_all = bool(cfg.get_value("audio", "mute_all", false))

	if cfg.has_section_key("graphics", "window_mode"):
		window_mode = clampi(int(cfg.get_value("graphics", "window_mode", WindowModeOption.BORDERLESS)), 0, 2)
		fullscreen = (window_mode != WindowModeOption.WINDOWED)
	else:
		fullscreen = bool(cfg.get_value("graphics", "fullscreen", true))
		window_mode = WindowModeOption.BORDERLESS if fullscreen else WindowModeOption.WINDOWED
	resolution_index = clampi(int(cfg.get_value("graphics", "resolution_index", 2)), 0, RESOLUTIONS.size() - 1)
	vsync = bool(cfg.get_value("graphics", "vsync", true))
	max_fps = maxi(0, int(cfg.get_value("graphics", "max_fps", 0)))
	brightness = clampf(float(cfg.get_value("graphics", "brightness", 1.0)), 0.65, 1.45)
	show_hit_sparks = bool(cfg.get_value("graphics", "show_hit_sparks", true))

	text_size_mode = clampi(int(cfg.get_value("ui", "text_size_mode", TextSizeOption.NORMAL)), 0, 1)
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

	key_bindings = DEFAULT_KEY_BINDINGS.duplicate()
	for act_name: String in REBINDABLE_ACTIONS:
		var saved_code: int = int(cfg.get_value("keybinds", act_name, DEFAULT_KEY_BINDINGS[act_name]))
		if saved_code > 0:
			key_bindings[act_name] = saved_code

## Збереження налаштувань у user://settings.cfg
func save_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()

	cfg.set_value("general", "language", language)
	cfg.set_value("general", "adaptive_hud", adaptive_hud)
	cfg.set_value("general", "show_tutorial_hints", show_tutorial_hints)
	cfg.set_value("general", "screen_shake_enabled", screen_shake_enabled)
	cfg.set_value("general", "auto_hp_threshold_percent", auto_hp_threshold_percent)
	cfg.set_value("general", "auto_mp_threshold_percent", auto_mp_threshold_percent)

	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "mute_all", mute_all)

	cfg.set_value("graphics", "window_mode", window_mode)
	cfg.set_value("graphics", "fullscreen", window_mode != WindowModeOption.WINDOWED)
	cfg.set_value("graphics", "resolution_index", resolution_index)
	cfg.set_value("graphics", "vsync", vsync)
	cfg.set_value("graphics", "max_fps", max_fps)
	cfg.set_value("graphics", "brightness", brightness)
	cfg.set_value("graphics", "show_hit_sparks", show_hit_sparks)

	cfg.set_value("ui", "text_size_mode", text_size_mode)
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

	for act_name: String in REBINDABLE_ACTIONS:
		cfg.set_value("keybinds", act_name, int(key_bindings.get(act_name, DEFAULT_KEY_BINDINGS[act_name])))

	var err: Error = cfg.save(SETTINGS_FILE_PATH)
	if err != OK:
		push_warning("GameSettings: Не вдалося зберегти налаштування -> " + SETTINGS_FILE_PATH)

## Серіалізація поточних налаштувань у словник (для знімка перед редагуванням і відкату змін)
func to_dict() -> Dictionary:
	return {
		"language": language,
		"adaptive_hud": adaptive_hud,
		"show_tutorial_hints": show_tutorial_hints,
		"screen_shake_enabled": screen_shake_enabled,
		"auto_hp_threshold_percent": auto_hp_threshold_percent,
		"auto_mp_threshold_percent": auto_mp_threshold_percent,
		"master_volume": master_volume,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"mute_all": mute_all,
		"window_mode": window_mode,
		"resolution_index": resolution_index,
		"vsync": vsync,
		"max_fps": max_fps,
		"brightness": brightness,
		"show_hit_sparks": show_hit_sparks,
		"text_size_mode": text_size_mode,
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
		"gamepad_deadzone": gamepad_deadzone,
		"key_bindings": key_bindings.duplicate()
	}

## Відновлення налаштувань зі словника (наприклад, при скасуванні незбережених змін)
func from_dict(data: Dictionary, apply_immediately: bool = true) -> void:
	if data.is_empty():
		return
	language = LocalizationManager.normalize_locale(str(data.get("language", language)))
	adaptive_hud = bool(data.get("adaptive_hud", adaptive_hud))
	show_tutorial_hints = bool(data.get("show_tutorial_hints", show_tutorial_hints))
	screen_shake_enabled = bool(data.get("screen_shake_enabled", screen_shake_enabled))
	auto_hp_threshold_percent = clampi(int(data.get("auto_hp_threshold_percent", auto_hp_threshold_percent)), 10, 95)
	auto_mp_threshold_percent = clampi(int(data.get("auto_mp_threshold_percent", auto_mp_threshold_percent)), 10, 95)

	master_volume = clampf(float(data.get("master_volume", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(data.get("music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(data.get("sfx_volume", sfx_volume)), 0.0, 1.0)
	mute_all = bool(data.get("mute_all", mute_all))

	window_mode = clampi(int(data.get("window_mode", window_mode)), 0, 2)
	fullscreen = (window_mode != WindowModeOption.WINDOWED)
	resolution_index = clampi(int(data.get("resolution_index", resolution_index)), 0, RESOLUTIONS.size() - 1)
	vsync = bool(data.get("vsync", vsync))
	max_fps = maxi(0, int(data.get("max_fps", max_fps)))
	brightness = clampf(float(data.get("brightness", brightness)), 0.65, 1.45)
	show_hit_sparks = bool(data.get("show_hit_sparks", show_hit_sparks))

	text_size_mode = clampi(int(data.get("text_size_mode", text_size_mode)), 0, 1)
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

	var kb_raw: Variant = data.get("key_bindings", null)
	if kb_raw is Dictionary:
		key_bindings = (kb_raw as Dictionary).duplicate()

	if apply_immediately:
		apply_all()

## Скидання всіх параметрів до стандартних значень (save_immediately = false для прев'ю до збереження)
func reset_to_defaults(save_immediately: bool = true) -> void:
	language = LocalizationManager.DEFAULT_LOCALE
	adaptive_hud = false
	show_tutorial_hints = true
	screen_shake_enabled = true
	auto_hp_threshold_percent = 80
	auto_mp_threshold_percent = 70

	master_volume = 1.0
	music_volume = 0.8
	sfx_volume = 0.9
	mute_all = false

	window_mode = WindowModeOption.BORDERLESS
	fullscreen = true
	resolution_index = 1
	vsync = true
	max_fps = 0
	brightness = 1.0
	show_hit_sparks = true

	text_size_mode = TextSizeOption.NORMAL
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

	key_bindings = DEFAULT_KEY_BINDINGS.duplicate()
	gamepad_enabled = true
	gamepad_vibration = true
	gamepad_deadzone = 0.22

	apply_all()
	if save_immediately:
		save_settings()

## Застосування всіх налаштувань до рушія Godot
func apply_all() -> void:
	apply_language()
	apply_audio()
	apply_graphics()
	setup_input_bindings()
	settings_changed.emit()

## Миттєве застосування обраної мови гри без перезавантаження сцени
func apply_language() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null:
		lm.set_language(language)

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

## Застосування параметрів графіки (режим вікна, роздільність, VSync, ліміт FPS, гамма)
func apply_graphics() -> void:
	fullscreen = (window_mode != WindowModeOption.WINDOWED)
	Engine.max_fps = max_fps
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	)

	var dm: Node = get_node_or_null("/root/DisplayManager")
	if dm != null and dm.has_method("apply_gamma"):
		dm.call("apply_gamma", brightness)

	# На мобільних платформах не змінюємо режим вікна ПК
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		return

	if dm != null:
		match window_mode:
			WindowModeOption.FULLSCREEN:
				if dm.has_method("set_exclusive_fullscreen_mode"):
					dm.call("set_exclusive_fullscreen_mode")
			WindowModeOption.BORDERLESS:
				if dm.has_method("set_borderless_mode"):
					dm.call("set_borderless_mode")
			_:
				var res: Vector2i = RESOLUTIONS[clampi(resolution_index, 0, RESOLUTIONS.size() - 1)]
				if dm.has_method("set_windowed_mode"):
					dm.call("set_windowed_mode", res)

## Налаштування прив'язок клавіатури (з урахуванням перепризначення) та геймпада
func setup_input_bindings() -> void:
	for required_act: String in ["toggle_hud", "codex", "interact", "pickup_loot", "inventory", "attack"]:
		if not InputMap.has_action(required_act):
			InputMap.add_action(required_act)

	# 1. Застосовуємо перепризначувані клавіші ПК (зберігаючи стрілки для руху та ЛКМ для атаки)
	for act_name: String in REBINDABLE_ACTIONS:
		if not InputMap.has_action(act_name):
			continue
		var target_code: int = int(key_bindings.get(act_name, DEFAULT_KEY_BINDINGS[act_name]))
		var existing_events: Array[InputEvent] = InputMap.action_get_events(act_name)
		for ev: InputEvent in existing_events:
			if ev is InputEventKey:
				var kev: InputEventKey = ev as InputEventKey
				var kcode: int = kev.physical_keycode if kev.physical_keycode != KEY_NONE else kev.keycode
				if act_name == "ui_left" and kcode == KEY_LEFT:
					continue
				if act_name == "ui_right" and kcode == KEY_RIGHT:
					continue
				InputMap.action_erase_event(act_name, ev)

		if target_code > 0:
			var new_key: InputEventKey = InputEventKey.new()
			new_key.physical_keycode = target_code as Key
			if not InputMap.action_has_event(act_name, new_key):
				InputMap.action_add_event(act_name, new_key)

	# Гарантуємо, що стрілки вліво/вправо завжди лишаються резервним керуванням
	_ensure_key_present("ui_left", KEY_LEFT)
	_ensure_key_present("ui_right", KEY_RIGHT)

	# 2. Очищаємо старі події геймпада перед повторним додаванням
	var managed_actions: Array[String] = ["ui_left", "ui_right", "attack", "interact", "pickup_loot", "inventory", "codex", "ui_cancel", "toggle_hud"]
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

	_add_joy_axis("ui_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis("ui_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_button("ui_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy_button("ui_right", JOY_BUTTON_DPAD_RIGHT)
	_add_joy_button("attack", JOY_BUTTON_X)
	_add_joy_button("attack", JOY_BUTTON_RIGHT_SHOULDER)
	_add_joy_button("interact", JOY_BUTTON_A)
	_add_joy_button("pickup_loot", JOY_BUTTON_LEFT_SHOULDER)
	_add_joy_button("inventory", JOY_BUTTON_Y)
	_add_joy_button("inventory", JOY_BUTTON_BACK)
	_add_joy_button("ui_cancel", JOY_BUTTON_START)
	_add_joy_button("ui_cancel", JOY_BUTTON_B)
	_add_joy_button("toggle_hud", JOY_BUTTON_LEFT_STICK)

func _ensure_key_present(action_name: String, key_code: Key) -> void:
	if not InputMap.has_action(action_name):
		return
	var ev: InputEventKey = InputEventKey.new()
	ev.physical_keycode = key_code
	if not InputMap.action_has_event(action_name, ev):
		InputMap.action_add_event(action_name, ev)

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
		return LocalizationManager.t("SET_GAMEPAD_NONE")
	var names: Array[String] = []
	for pad_id: int in pads:
		names.append(Input.get_joy_name(pad_id))
	return LocalizationManager.tf("SET_GAMEPAD_CONNECTED", [", ".join(names)])
