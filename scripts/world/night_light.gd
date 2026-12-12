extends Node2D
class_name NightLight

## Компонент автоматичного нічного освітлення для вуличних ліхтарів, смолоскипів і вікон будинків.
## Додай цей скрипт до вузла ліхтаря або вікна в world.tscn — світло вмикатиметься вночі саме.

@export_category("Посилання на візуал (опціонально)")
## Точкове 2D-світло ліхтаря або вікна (якщо не задано — шукається серед дочірніх вузлів)
@export var point_light: PointLight2D
## Спрайт освітленого вікна або полум'я (за бажанням)
@export var glow_sprite: CanvasItem

@export_category("Параметри світіння")
## Яскравість PointLight2D уночі
@export var night_energy: float = 1.25
## Тривалість плавного вмикання/вимикання світла (у секундах)
@export var fade_duration: float = 1.5
## Легке мерехтіння живого вогню (для ліхтарів і смолоскипів)
@export var enable_flicker: bool = true
@export var flicker_amplitude: float = 0.12
@export var flicker_speed: float = 7.0

var _is_lit: bool = false
var _base_energy_current: float = 0.0
var _flicker_seed: float = 0.0
var _active_tween: Tween = null

func _ready() -> void:
	_flicker_seed = randf() * 100.0

	if point_light == null:
		point_light = _find_child_point_light()

	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		tm.night_started.connect(_on_night_started)
		tm.day_started.connect(_on_day_started)
		tm.time_updated.connect(_on_time_updated)
		_set_lit_state(tm.is_night(), true)
	else:
		_set_lit_state(false, true)

func _exit_tree() -> void:
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		if tm.night_started.is_connected(_on_night_started):
			tm.night_started.disconnect(_on_night_started)
		if tm.day_started.is_connected(_on_day_started):
			tm.day_started.disconnect(_on_day_started)
		if tm.time_updated.is_connected(_on_time_updated):
			tm.time_updated.disconnect(_on_time_updated)

func _process(delta: float) -> void:
	if not _is_lit or not enable_flicker or point_light == null or not is_instance_valid(point_light):
		return
	_flicker_seed += delta * flicker_speed
	var wave: float = (sin(_flicker_seed) * 0.6 + sin(_flicker_seed * 2.3) * 0.4) * flicker_amplitude
	point_light.energy = maxf(0.0, _base_energy_current + wave)

func _find_child_point_light() -> PointLight2D:
	for child: Node in get_children():
		if child is PointLight2D:
			return child as PointLight2D
	return null

func _on_night_started(_day_number: int) -> void:
	_set_lit_state(true, false)

func _on_day_started(_day_number: int) -> void:
	_set_lit_state(false, false)

func _on_time_updated(_hour: float, _day: int) -> void:
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		var should_be_lit: bool = tm.is_night()
		if should_be_lit != _is_lit:
			_set_lit_state(should_be_lit, false)

## Плавне або миттєве перемикання стану ліхтаря/вікна
func _set_lit_state(lit: bool, instant: bool) -> void:
	_is_lit = lit
	var target_energy: float = night_energy if lit else 0.0
	var target_alpha: float = 1.0 if lit else 0.0

	if _active_tween != null and is_instance_valid(_active_tween):
		_active_tween.kill()

	if instant:
		_base_energy_current = target_energy
		if point_light != null:
			point_light.energy = target_energy
			point_light.enabled = lit
		if glow_sprite != null:
			glow_sprite.modulate.a = target_alpha
			glow_sprite.visible = lit
		return

	if point_light != null and lit:
		point_light.enabled = true
	if glow_sprite != null and lit:
		glow_sprite.visible = true

	_active_tween = create_tween()
	_active_tween.set_parallel(true)
	_active_tween.tween_property(self, "_base_energy_current", target_energy, fade_duration)

	if point_light != null:
		_active_tween.tween_property(point_light, "energy", target_energy, fade_duration)
	if glow_sprite != null:
		_active_tween.tween_property(glow_sprite, "modulate:a", target_alpha, fade_duration)

	if not lit:
		_active_tween.chain().tween_callback(func() -> void:
			if point_light != null and is_instance_valid(point_light):
				point_light.enabled = false
			if glow_sprite != null and is_instance_valid(glow_sprite):
				glow_sprite.visible = false
		)
