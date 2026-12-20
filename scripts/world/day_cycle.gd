extends Node2D

## Параметр сумісності зі старою версією інспектора (фактичний час керується TimeManager)
@export var rotation_speed: float = 10.0

@export_category("Адаптивна дуга Сонця та Місяця (у частках екрана)")
## Відступ від лівого та правого країв екрана (0.0 = рівно по краю монітора, -0.04 = виходить з-за краю)
@export_range(-0.15, 0.15, 0.01) var horizontal_edge_margin: float = -0.02
## Лінія горизонту у частках висоти екрана (0.82 = 82% від верху екрана)
@export_range(0.50, 1.10, 0.01) var horizon_y_ratio: float = 0.82
## Найвища точка зеніту у частках висоти екрана (0.14 = 14% від верхнього краю)
@export_range(0.05, 0.45, 0.01) var zenith_y_ratio: float = 0.14

@export_category("Збалансована сила 2D-освітлення (без пересвіту текстур)")
## Енергія денного світла: разом із CanvasModulate (~0.92) дає рівно 1.0 без пересвіту
@export_range(0.0, 0.5, 0.01) var max_sun_light_energy: float = 0.08
## Енергія теплого світанку/заходу (додає м'яке золоте сяйво)
@export_range(0.0, 0.5, 0.01) var twilight_light_energy: float = 0.14
## Енергія м'якого місячного світла вночі
@export_range(0.0, 0.5, 0.01) var max_moon_light_energy: float = 0.04

@onready var sun_sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var moon_sprite: Sprite2D = get_node_or_null("Sprite2D2") as Sprite2D
@onready var directional_light: DirectionalLight2D = get_node_or_null("Sprite2D/DirectionalLight2D") as DirectionalLight2D

var _canvas_modulate: CanvasModulate = null
var _sky_backdrop: ColorRect = null

func _ready() -> void:
	rotation_degrees = 0.0
	_resolve_world_lighting_nodes()
	_ensure_sky_backdrop()

	# Автоматичний перерахунок дуги при зміні розміру вікна або формату екрана (16:9, 21:9, 32:9, iPad)
	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_size_changed):
		vp.size_changed.connect(_on_viewport_size_changed)

	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		tm.time_updated.connect(_on_time_updated)
		_update_visuals_for_hour(tm.time_of_day)
	else:
		_update_visuals_for_hour(12.0)

func _exit_tree() -> void:
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null and tm.time_updated.is_connected(_on_time_updated):
		tm.time_updated.disconnect(_on_time_updated)
	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(_on_viewport_size_changed):
		vp.size_changed.disconnect(_on_viewport_size_changed)

func _on_viewport_size_changed() -> void:
	var tm: TimeManager = TimeManager.get_instance()
	_update_visuals_for_hour(tm.time_of_day if tm != null else 12.0)

func _resolve_world_lighting_nodes() -> void:
	var sky_layer: Node = get_parent()
	if sky_layer == null:
		return
	var world_root: Node = sky_layer.get_parent()
	if world_root == null:
		return

	_canvas_modulate = world_root.get_node_or_null("CanvasModulate") as CanvasModulate
	if _canvas_modulate == null:
		_canvas_modulate = CanvasModulate.new()
		_canvas_modulate.name = "CanvasModulate"
		world_root.add_child.call_deferred(_canvas_modulate)
	else:
		_canvas_modulate.visible = true

## Створює адаптивний фон неба позаду сонця й місяця у SkyLayer
func _ensure_sky_backdrop() -> void:
	var sky_layer: Node = get_parent()
	if sky_layer == null:
		return

	_sky_backdrop = sky_layer.get_node_or_null("DynamicSkyBackdrop") as ColorRect
	if _sky_backdrop == null:
		_sky_backdrop = ColorRect.new()
		_sky_backdrop.name = "DynamicSkyBackdrop"
		_sky_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_sky_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		call_deferred("_attach_sky_backdrop_deferred", sky_layer, _sky_backdrop)

func _attach_sky_backdrop_deferred(sky_layer: Node, backdrop: ColorRect) -> void:
	if not is_instance_valid(sky_layer) or not is_instance_valid(backdrop):
		return
	if backdrop.get_parent() == null:
		sky_layer.add_child(backdrop)
	sky_layer.move_child(backdrop, 0)

func _on_time_updated(hour: float, _day: int) -> void:
	_update_visuals_for_hour(hour)

## Оновлення адаптивної дуги (від лівого до правого краю будь-якого екрана) та 2D-освітлення
func _update_visuals_for_hour(hour: float) -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return

	# Усі координати рахуються у відсотках від реального вікна гравця (16:9, 21:9, 32:9, 20:9, 4:3)
	var center_x: float = viewport_size.x * 0.5
	var effective_rx: float = viewport_size.x * (0.5 - horizontal_edge_margin)
	var effective_horizon_y: float = viewport_size.y * horizon_y_ratio
	var zenith_y: float = viewport_size.y * zenith_y_ratio
	var effective_ry: float = maxf(80.0, effective_horizon_y - zenith_y)

	position = Vector2(center_x, effective_horizon_y)

	# 1. Сонце: сходить з лівого краю о 05:30, у зеніті о 12:30, сідає за правий край о 19:30
	var sun_visible: bool = hour >= 5.5 and hour <= 19.5
	var sun_progress: float = clampf((hour - 5.5) / 14.0, 0.0, 1.0)
	var sun_elevation: float = sin(sun_progress * PI) if sun_visible else 0.0

	if sun_sprite != null:
		sun_sprite.visible = sun_visible
		if sun_visible:
			var sun_angle: float = PI + sun_progress * PI
			sun_sprite.position = Vector2(cos(sun_angle) * effective_rx, sin(sun_angle) * effective_ry)
			sun_sprite.modulate = _get_sun_tint(sun_elevation)

	# 2. Місяць: сходить з лівого краю о 19:30, у зеніті о 00:30, сідає за правий край о 05:30
	var moon_visible: bool = hour >= 19.5 or hour <= 5.5
	var moon_hours_elapsed: float = (hour - 19.5) if hour >= 19.5 else (hour + 4.5)
	var moon_progress: float = clampf(moon_hours_elapsed / 10.0, 0.0, 1.0)
	var moon_elevation: float = sin(moon_progress * PI) if moon_visible else 0.0

	if moon_sprite != null:
		moon_sprite.visible = moon_visible
		if moon_visible:
			var moon_angle: float = PI + moon_progress * PI
			moon_sprite.position = Vector2(cos(moon_angle) * effective_rx, sin(moon_angle) * effective_ry)
			moon_sprite.modulate = Color(0.85, 0.92, 1.0, clampf(moon_elevation * 2.5, 0.0, 1.0))

	# 3. Глобальне освітлення CanvasModulate та колір неба
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		if _canvas_modulate != null and is_instance_valid(_canvas_modulate):
			_canvas_modulate.visible = true
			_canvas_modulate.color = tm.get_ambient_color()
		if _sky_backdrop != null and is_instance_valid(_sky_backdrop):
			_sky_backdrop.color = tm.get_sky_color()

	# 4. Збалансоване 2D-світло без пересвіту (сума CanvasModulate + Light <= 1.0)
	if directional_light != null and is_instance_valid(directional_light):
		if sun_visible and sun_elevation > 0.02:
			directional_light.enabled = true
			# На світанку/заході світло тепліше й помітніше, у полудень — легкий баланс до 1.0
			var twilight_factor: float = 1.0 - clampf(sun_elevation * 2.2, 0.0, 1.0)
			directional_light.energy = lerpf(max_sun_light_energy, twilight_light_energy, twilight_factor) * clampf(sun_elevation * 3.0, 0.0, 1.0)
			directional_light.color = Color(1.0, 0.68, 0.40).lerp(Color(1.0, 0.97, 0.90), clampf(sun_elevation * 2.0, 0.0, 1.0))
		elif moon_visible and moon_elevation > 0.02:
			directional_light.enabled = true
			directional_light.energy = lerpf(0.02, max_moon_light_energy, moon_elevation)
			directional_light.color = Color(0.55, 0.70, 1.0)
		else:
			directional_light.enabled = false

func _get_sun_tint(elevation: float) -> Color:
	var horizon_tint: Color = Color(1.0, 0.55, 0.30, clampf(elevation * 3.0, 0.0, 1.0))
	var zenith_tint: Color = Color(1.0, 0.97, 0.86, 1.0)
	return horizon_tint.lerp(zenith_tint, clampf(elevation * 1.8, 0.0, 1.0))
