extends Node2D
class_name NightLight

## Компонент автоматичного нічного освітлення для вуличних ліхтарів, смолоскипів і вікон будинків.
## Використовує режим BLEND_MODE_MIX із контролем альфа-каналу, що гарантує відсутність пересвіту
## навіть коли в одній точці перетинаються 10–20 ліхтарів і смолоскипів NPC.

@export_category("Посилання на візуал (опціонально)")
## Точкове 2D-світло ліхтаря або вікна (якщо не задано — шукається серед дочірніх вузлів)
@export var point_light: PointLight2D
## Спрайт освітленого вікна або полум'я (за бажанням)
@export var glow_sprite: CanvasItem

@export_category("Параметри світіння (без пересвіту)")
## Сила проявлення теплого світла вночі (0.0 .. 0.95 — керує змішуванням у режимі MIX без засвіту)
@export_range(0.0, 0.95, 0.01) var night_energy: float = 0.80
## Тривалість плавного вмикання/вимикання світла (у секундах)
@export var fade_duration: float = 1.5
## Обмеження глибини Z-шарів (земля, будівлі, дерева й персонажі освітлюються, а далекі гори й хмари лишаються нічними)
@export var affect_z_min: int = -35
@export var affect_z_max: int = 15
## Легке живе дихання вогню (м'яке мерехтіння сили та радіусу)
@export var enable_flicker: bool = true
@export var flicker_amplitude: float = 0.06
@export var flicker_speed: float = 5.5

var _is_lit: bool = false
var _current_mix_alpha: float = 0.0
var _base_light_rgb: Color = Color(1.0, 0.84, 0.56)
var _base_texture_scale: float = 1.65
var _base_glow_scale: Vector2 = Vector2.ONE
var _flicker_seed: float = 0.0
var _active_tween: Tween = null

func _ready() -> void:
	_flicker_seed = randf() * 100.0

	if point_light == null:
		point_light = _find_child_point_light()
	if glow_sprite is Node2D:
		_base_glow_scale = (glow_sprite as Node2D).scale

	_configure_safe_light_mode()

	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		tm.night_started.connect(_on_night_started)
		tm.day_started.connect(_on_day_started)
		tm.time_updated.connect(_on_time_updated)
		_set_lit_state(tm.is_night(), true)
	else:
		_set_lit_state(false, true)

## Налаштовує режим BLEND_MODE_MIX та діапазон Z-шарів, щоб виключити пересвіт і засвітлення неба/гір
func _configure_safe_light_mode() -> void:
	if point_light == null:
		return
	_base_light_rgb = Color(point_light.color.r, point_light.color.g, point_light.color.b, 1.0)
	_base_texture_scale = maxf(0.1, point_light.texture_scale)
	# MIX-режим з енергією 1.0 математично не може перевищити яскравість 1.0 при накладанні багатьох джерел
	point_light.blend_mode = Light2D.BLEND_MODE_MIX
	point_light.energy = 1.0
	point_light.range_layer_min = 0
	point_light.range_layer_max = 0
	point_light.range_z_min = affect_z_min
	point_light.range_z_max = affect_z_max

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
	if point_light == null or not is_instance_valid(point_light):
		set_process(false)
		return
	if not _is_lit and _current_mix_alpha <= 0.001:
		set_process(false)
		return

	var alpha_now: float = _current_mix_alpha
	var scale_now: float = _base_texture_scale
	var r_now: float = _base_light_rgb.r
	var g_now: float = _base_light_rgb.g
	var b_now: float = _base_light_rgb.b
	if _is_lit and enable_flicker:
		_flicker_seed += delta * flicker_speed
		# Трьохгармонійна хвиля живого полум'я (плавне дихання + дрібне потріскування)
		var wave: float = (
			sin(_flicker_seed) * 0.55
			+ sin(_flicker_seed * 2.17 + 1.3) * 0.30
			+ sin(_flicker_seed * 4.63 + 2.7) * 0.15
		)
		alpha_now = clampf(_current_mix_alpha + wave * flicker_amplitude, 0.0, 0.95)
		scale_now = _base_texture_scale * (1.0 + wave * 0.028)
		# Легкий живий зсув теплоти полум'я (золото ↔ бурштин)
		g_now = clampf(_base_light_rgb.g + wave * 0.032, 0.0, 1.0)
		b_now = clampf(_base_light_rgb.b + wave * 0.045, 0.0, 1.0)
		if glow_sprite != null and is_instance_valid(glow_sprite) and glow_sprite.visible:
			if glow_sprite is Node2D:
				(glow_sprite as Node2D).scale = _base_glow_scale * (1.0 + wave * 0.035)

	point_light.color = Color(r_now, g_now, b_now, alpha_now)
	point_light.texture_scale = scale_now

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

## Плавне або миттєве перемикання стану ліхтаря/вікна через альфа-змішування (без темного артефакту)
func _set_lit_state(lit: bool, instant: bool) -> void:
	_is_lit = lit
	var target_mix: float = clampf(night_energy, 0.0, 0.95) if lit else 0.0
	var target_alpha: float = 1.0 if lit else 0.0

	if _active_tween != null and is_instance_valid(_active_tween):
		_active_tween.kill()

	if instant:
		_current_mix_alpha = target_mix
		if point_light != null:
			point_light.color = Color(_base_light_rgb.r, _base_light_rgb.g, _base_light_rgb.b, target_mix)
			point_light.enabled = lit
		if glow_sprite != null:
			glow_sprite.modulate.a = target_alpha
			glow_sprite.visible = lit
		set_process(lit)
		return

	set_process(true)
	if point_light != null and lit:
		point_light.enabled = true
	if glow_sprite != null and lit:
		glow_sprite.visible = true

	_active_tween = create_tween()
	_active_tween.set_parallel(true)
	_active_tween.tween_property(self, "_current_mix_alpha", target_mix, fade_duration)

	if glow_sprite != null:
		_active_tween.tween_property(glow_sprite, "modulate:a", target_alpha, fade_duration)

	if not lit:
		_active_tween.chain().tween_callback(func() -> void:
			if point_light != null and is_instance_valid(point_light):
				point_light.enabled = false
			if glow_sprite != null and is_instance_valid(glow_sprite):
				glow_sprite.visible = false
			set_process(false)
		)
