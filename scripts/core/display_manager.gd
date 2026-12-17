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
		set_windowed_mode()
	else:
		set_borderless_mode()

## Вмикає ексклюзивний повноекранний режим
func set_exclusive_fullscreen_mode() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	if settings != null and settings.window_mode != GameSettings.WindowModeOption.FULLSCREEN:
		settings.window_mode = GameSettings.WindowModeOption.FULLSCREEN
		settings.fullscreen = true
		settings.save_settings()

## Вмикає повноекранний режим без рамок (Borderless — зручно на 2 моніторах)
func set_borderless_mode() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if settings != null and settings.window_mode != GameSettings.WindowModeOption.BORDERLESS:
		settings.window_mode = GameSettings.WindowModeOption.BORDERLESS
		settings.fullscreen = true
		settings.save_settings()

## Зворотна сумісність: вмикає повноекранний режим без рамок
func set_fullscreen_mode() -> void:
	set_borderless_mode()

## Вмикає віконний режим та автоматично центрує вікно по центру монітора
func set_windowed_mode() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	_center_window()
	if settings != null and settings.window_mode != GameSettings.WindowModeOption.WINDOWED:
		settings.window_mode = GameSettings.WindowModeOption.WINDOWED
		settings.fullscreen = false
		settings.save_settings()

## Змінює фізичний розмір вікна гри
func set_resolution(width: int, height: int) -> void:
	var new_size: Vector2i = Vector2i(width, height)
	DisplayServer.window_set_size(new_size)

	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
		_center_window()

## Допоміжна функція для ідеального центрування вікна на екрані
func _center_window() -> void:
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	var window_size: Vector2i = DisplayServer.window_get_size()

	var centered_pos: Vector2i = (screen_size - window_size) / 2
	centered_pos.x = maxi(0, centered_pos.x)
	centered_pos.y = maxi(0, centered_pos.y)

	DisplayServer.window_set_position(centered_pos)
