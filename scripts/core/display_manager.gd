extends Node

func _ready() -> void:
	# Дозволяємо менеджеру працювати навіть якщо гра на паузі
	process_mode = Node.PROCESS_MODE_ALWAYS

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

## Вмикає віконний режим та автоматично центрує вікно по центру монітора
func set_windowed_mode() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	_center_window()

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
