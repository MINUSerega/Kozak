extends Node

var settings: GameSettings = null
var time_manager: TimeManager = null
var save_manager: SaveManager = null
var npc_db: NpcDB = null
var recipe_db: RecipeDB = null
var codex_db: CodexDB = null

func _ready() -> void:
	# Дозволяємо менеджеру працювати навіть якщо гра на паузі
	process_mode = Node.PROCESS_MODE_ALWAYS

	settings = GameSettings.new()
	settings.name = "GameSettings"
	add_child(settings)

	time_manager = TimeManager.new()
	time_manager.name = "TimeManager"
	add_child(time_manager)

	save_manager = SaveManager.new()
	save_manager.name = "SaveManager"
	add_child(save_manager)

	npc_db = NpcDB.new()
	npc_db.name = "NpcDB"
	add_child(npc_db)

	recipe_db = RecipeDB.new()
	recipe_db.name = "RecipeDB"
	add_child(recipe_db)

	codex_db = CodexDB.new()
	codex_db.name = "CodexDB"
	add_child(codex_db)

func _input(event: InputEvent) -> void:
	# Швидке перемикання повноекранного режиму на F11 для тестування
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and key_event.keycode == KEY_F11:
			toggle_fullscreen()

## Змінює режим з віконного на повноекранний і навпаки
func toggle_fullscreen() -> void:
	var current_mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	if current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN or current_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		set_windowed_mode()
	else:
		set_fullscreen_mode()

## Вмикає повноекранний режим (підлаштовується під монітор гравця)
func set_fullscreen_mode() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if settings != null and not settings.fullscreen:
		settings.fullscreen = true
		settings.save_settings()

## Вмикає віконний режим та автоматично центрує вікно по центру монітора
func set_windowed_mode() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	_center_window()
	if settings != null and settings.fullscreen:
		settings.fullscreen = false
		settings.save_settings()

## Змінює фізичний розмір вікна гри (наприклад, для кнопок налаштувань у меню)
## Виклик: display_manager.set_resolution(1920, 1080)
func set_resolution(width: int, height: int) -> void:
	var new_size: Vector2i = Vector2i(width, height)
	DisplayServer.window_set_size(new_size)
	
	# Якщо ми у віконному режимі, центруємо нове вікно, щоб воно не з'їхало за екран
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
		_center_window()

## Допоміжна функція для ідеального центрування вікна на екрані
func _center_window() -> void:
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	var window_size: Vector2i = DisplayServer.window_get_size()
	
	var centered_pos: Vector2i = (screen_size - window_size) / 2
	
	# Захист: якщо вікно більше за монітор, не дозволяємо йому піти у від'ємні координати
	centered_pos.x = maxi(0, centered_pos.x)
	centered_pos.y = maxi(0, centered_pos.y)
	
	DisplayServer.window_set_position(centered_pos)
