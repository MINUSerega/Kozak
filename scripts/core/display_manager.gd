extends Node

var localization_manager: LocalizationManager = null
var settings: GameSettings = null
var time_manager: TimeManager = null
var save_manager: SaveManager = null
var npc_db: NpcDB = null
var recipe_db: RecipeDB = null
var codex_db: CodexDB = null
var promo_manager: PromoCodeManager = null

# Екранний шар гамма-корекції (активується лише коли яскравість != 1.0, щоб мати 0 навантаження за замовчуванням)
var _gamma_layer: CanvasLayer = null
var _gamma_rect: ColorRect = null
var _gamma_material: ShaderMaterial = null

func _ready() -> void:
	# Дозволяємо менеджеру працювати навіть якщо гра на паузі
	process_mode = Node.PROCESS_MODE_ALWAYS

	_setup_gamma_overlay()

	localization_manager = LocalizationManager.new()
	localization_manager.name = "LocalizationManager"
	add_child(localization_manager)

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

	promo_manager = PromoCodeManager.new()
	promo_manager.name = "PromoCodeManager"
	add_child(promo_manager)

func _setup_gamma_overlay() -> void:
	_gamma_layer = CanvasLayer.new()
	_gamma_layer.name = "GammaOverlayLayer"
	_gamma_layer.layer = 120
	_gamma_layer.visible = false
	add_child(_gamma_layer)

	var shader: Shader = Shader.new()
	shader.code = """
shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float gamma_value = 1.0;

void fragment() {
	vec4 col = texture(screen_texture, SCREEN_UV);
	vec3 adj = pow(max(col.rgb, vec3(0.0)), vec3(1.0 / max(gamma_value, 0.2)));
	COLOR = vec4(clamp(adj, 0.0, 1.0), 1.0);
}
"""
	_gamma_material = ShaderMaterial.new()
	_gamma_material.shader = shader
	_gamma_material.set_shader_parameter("gamma_value", 1.0)

	_gamma_rect = ColorRect.new()
	_gamma_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gamma_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gamma_rect.material = _gamma_material
	_gamma_layer.add_child(_gamma_rect)

## Застосовує гамма-корекцію (1.0 = стандарт, вимикає оверлей для 0% навантаження GPU)
func apply_gamma(gamma_value: float) -> void:
	if _gamma_layer == null or _gamma_material == null:
		return
	var clamped: float = clampf(gamma_value, 0.65, 1.45)
	if absf(clamped - 1.0) < 0.015:
		_gamma_layer.visible = false
	else:
		_gamma_material.set_shader_parameter("gamma_value", clamped)
		_gamma_layer.visible = true

func _input(event: InputEvent) -> void:
	# Швидке перемикання повноекранного режиму на F11 для тестування
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_F11:
			toggle_fullscreen()

## Змінює режим з повноекранного на віконний і навпаки
func toggle_fullscreen() -> void:
	var current_mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	if current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN or current_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		var target_res: Vector2i = get_best_windowed_resolution()
		if settings != null:
			var idx: int = clampi(settings.resolution_index, 0, GameSettings.RESOLUTIONS.size() - 1)
			var saved_res: Vector2i = GameSettings.RESOLUTIONS[idx]
			var usable: Rect2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
			if saved_res.x <= usable.size.x - 16 and saved_res.y <= usable.size.y - 44:
				target_res = saved_res
		set_windowed_mode(target_res)
	else:
		set_borderless_mode()

## Повертає найбільшу стандартну роздільність із GameSettings.RESOLUTIONS, що комфортно вміщається у вікно з рамкою Windows
func get_best_windowed_resolution() -> Vector2i:
	var screen_idx: int = DisplayServer.window_get_current_screen()
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(screen_idx)
	var max_w: int = usable.size.x - 24
	var max_h: int = usable.size.y - 52
	var best: Vector2i = GameSettings.RESOLUTIONS[0]
	for res: Vector2i in GameSettings.RESOLUTIONS:
		if res.x <= max_w and res.y <= max_h:
			best = res
	return best

## Вмикає ексклюзивний повноекранний режим
func set_exclusive_fullscreen_mode() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	if settings != null and settings.window_mode != GameSettings.WindowModeOption.FULLSCREEN:
		settings.window_mode = GameSettings.WindowModeOption.FULLSCREEN
		settings.fullscreen = true
		settings.save_settings()

## Вмикає повноекранний режим без рамок (Borderless — зручно на 2 моніторах)
func set_borderless_mode() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if settings != null and settings.window_mode != GameSettings.WindowModeOption.BORDERLESS:
		settings.window_mode = GameSettings.WindowModeOption.BORDERLESS
		settings.fullscreen = true
		settings.save_settings()

## Зворотна сумісність: вмикає повноекранний режим без рамок
func set_fullscreen_mode() -> void:
	set_borderless_mode()

## Вмикає віконний режим із гарантованим розміром і центруванням (з урахуванням затримки Windows при виході з повного екрана)
func set_windowed_mode(target_size: Vector2i = Vector2i.ZERO) -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

	var final_size: Vector2i = target_size if target_size.x > 0 and target_size.y > 0 else get_best_windowed_resolution()
	_apply_windowed_rect(final_size)
	# Повторно застосовуємо на наступному кадрі, щоб Windows DWM не перезаписав розмір після виходу з Fullscreen
	call_deferred("_apply_windowed_rect_deferred", final_size)

	if settings != null and settings.window_mode != GameSettings.WindowModeOption.WINDOWED:
		settings.window_mode = GameSettings.WindowModeOption.WINDOWED
		settings.fullscreen = false
		settings.save_settings()

## Змінює фізичний розмір вікна гри
func set_resolution(width: int, height: int) -> void:
	var new_size: Vector2i = Vector2i(width, height)
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
		_apply_windowed_rect(new_size)
		call_deferred("_apply_windowed_rect_deferred", new_size)
	else:
		DisplayServer.window_set_size(new_size)

func _apply_windowed_rect_deferred(target_size: Vector2i) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if settings != null and settings.window_mode != GameSettings.WindowModeOption.WINDOWED:
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	_apply_windowed_rect(target_size)

func _apply_windowed_rect(target_size: Vector2i) -> void:
	var screen_idx: int = DisplayServer.window_get_current_screen()
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(screen_idx)
	# Залишаємо мінімальний запас під заголовок вікна Windows, щоб рамку завжди було видно
	var clamped_w: int = clampi(target_size.x, 640, maxi(640, usable.size.x - 16))
	var clamped_h: int = clampi(target_size.y, 360, maxi(360, usable.size.y - 44))
	var final_size: Vector2i = Vector2i(clamped_w, clamped_h)
	DisplayServer.window_set_size(final_size)
	_center_window(final_size)

## Допоміжна функція для ідеального центрування вікна в межах робочої області активного монітора
func _center_window(known_size: Vector2i = Vector2i.ZERO) -> void:
	var screen_idx: int = DisplayServer.window_get_current_screen()
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(screen_idx)
	var window_size: Vector2i = known_size if known_size.x > 0 and known_size.y > 0 else DisplayServer.window_get_size()

	var centered_pos: Vector2i = usable.position + (usable.size - window_size) / 2
	centered_pos.x = maxi(usable.position.x + 8, centered_pos.x)
	centered_pos.y = maxi(usable.position.y + 34, centered_pos.y)

	DisplayServer.window_set_position(centered_pos)
