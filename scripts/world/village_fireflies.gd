extends Node2D
class_name VillageFireflies

## Атмосферні нічні світлячки у безпечній зоні села.
## Автоматично й плавно з'являються з настанням сутінків/ночі (TimeManager.is_night()) і згасають на світанку.

@export_category("Зона світлячків (над лінією землі Y = 0)")
@export var zone_width: float = 1900.0
@export var zone_height: float = 210.0
@export var near_firefly_count: int = 24
@export var far_firefly_count: int = 14
@export var fade_duration: float = 2.4

var _near_particles: CPUParticles2D = null
var _far_particles: CPUParticles2D = null
var _is_night_active: bool = false
var _fade_tween: Tween = null

static var _mat_firefly: CanvasItemMaterial = null
static var _tex_firefly: GradientTexture2D = null

func _ready() -> void:
	z_index = 6
	_build_emitters()

	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		tm.night_started.connect(_on_night_started)
		tm.day_started.connect(_on_day_started)
		tm.time_updated.connect(_on_time_updated)
		_set_night_state(tm.is_night(), true)
	else:
		_set_night_state(false, true)

func _exit_tree() -> void:
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		if tm.night_started.is_connected(_on_night_started):
			tm.night_started.disconnect(_on_night_started)
		if tm.day_started.is_connected(_on_day_started):
			tm.day_started.disconnect(_on_day_started)
		if tm.time_updated.is_connected(_on_time_updated):
			tm.time_updated.disconnect(_on_time_updated)

func _build_emitters() -> void:
	var mat: CanvasItemMaterial = _get_firefly_material()
	var tex: GradientTexture2D = _get_firefly_texture()

	# 1. Основний шар теплих жовто-зелених світлячків над травою та біля хат
	_near_particles = CPUParticles2D.new()
	_near_particles.name = "FirefliesNear"
	_near_particles.position = Vector2(0.0, -zone_height * 0.5 - 16.0)
	_near_particles.material = mat
	_near_particles.texture = tex
	_near_particles.amount = maxi(4, near_firefly_count)
	_near_particles.lifetime = 5.4
	_near_particles.lifetime_randomness = 0.40
	_near_particles.preprocess = 3.0
	_near_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_near_particles.emission_rect_extents = Vector2(zone_width * 0.5, zone_height * 0.5)
	_near_particles.direction = Vector2(0.0, -1.0)
	_near_particles.spread = 180.0
	_near_particles.gravity = Vector2(0.0, -2.5)
	_near_particles.initial_velocity_min = 6.0
	_near_particles.initial_velocity_max = 18.0
	_near_particles.tangential_accel_min = -10.0
	_near_particles.tangential_accel_max = 10.0
	_near_particles.orbit_velocity_min = -0.04
	_near_particles.orbit_velocity_max = 0.04
	_near_particles.scale_amount_min = 0.28
	_near_particles.scale_amount_max = 0.56

	# Живе пульсуюче мерехтіння кожного світлячка (плавне розгоряння → спалах → згасання)
	var near_grad: Gradient = Gradient.new()
	near_grad.offsets = PackedFloat32Array([0.0, 0.18, 0.38, 0.55, 0.76, 1.0])
	near_grad.colors = PackedColorArray([
		Color(0.86, 1.0, 0.52, 0.0),
		Color(0.92, 1.0, 0.58, 0.92),
		Color(1.0, 0.93, 0.48, 0.35),
		Color(0.94, 1.0, 0.62, 0.95),
		Color(0.88, 0.96, 0.48, 0.48),
		Color(0.82, 0.95, 0.42, 0.0)
	])
	_near_particles.color_ramp = near_grad
	add_child(_near_particles)

	# 2. Далекий шар дрібніших світлячків трохи вище крон і стріх
	_far_particles = CPUParticles2D.new()
	_far_particles.name = "FirefliesFar"
	_far_particles.position = Vector2(0.0, -zone_height * 0.85 - 40.0)
	_far_particles.material = mat
	_far_particles.texture = tex
	_far_particles.amount = maxi(4, far_firefly_count)
	_far_particles.lifetime = 6.8
	_far_particles.lifetime_randomness = 0.35
	_far_particles.preprocess = 3.5
	_far_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_far_particles.emission_rect_extents = Vector2(zone_width * 0.55, zone_height * 0.42)
	_far_particles.direction = Vector2(0.0, -1.0)
	_far_particles.spread = 180.0
	_far_particles.gravity = Vector2(0.0, -1.5)
	_far_particles.initial_velocity_min = 4.0
	_far_particles.initial_velocity_max = 11.0
	_far_particles.tangential_accel_min = -6.0
	_far_particles.tangential_accel_max = 6.0
	_far_particles.scale_amount_min = 0.16
	_far_particles.scale_amount_max = 0.34

	var far_grad: Gradient = Gradient.new()
	far_grad.offsets = PackedFloat32Array([0.0, 0.25, 0.60, 1.0])
	far_grad.colors = PackedColorArray([
		Color(1.0, 0.92, 0.55, 0.0),
		Color(1.0, 0.92, 0.55, 0.62),
		Color(0.88, 1.0, 0.58, 0.45),
		Color(0.84, 0.96, 0.50, 0.0)
	])
	_far_particles.color_ramp = far_grad
	add_child(_far_particles)

func _on_night_started(_day_number: int) -> void:
	_set_night_state(true, false)

func _on_day_started(_day_number: int) -> void:
	_set_night_state(false, false)

func _on_time_updated(_hour: float, _day: int) -> void:
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		var should_be_active: bool = tm.is_night()
		if should_be_active != _is_night_active:
			_set_night_state(should_be_active, false)

func _set_night_state(active: bool, instant: bool) -> void:
	_is_night_active = active
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()

	if instant:
		modulate.a = 1.0 if active else 0.0
		visible = active
		if _near_particles != null:
			_near_particles.emitting = active
		if _far_particles != null:
			_far_particles.emitting = active
		return

	if active:
		visible = true
		if _near_particles != null:
			_near_particles.emitting = true
		if _far_particles != null:
			_far_particles.emitting = true
		_fade_tween = create_tween()
		_fade_tween.tween_property(self, "modulate:a", 1.0, fade_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		if _near_particles != null:
			_near_particles.emitting = false
		if _far_particles != null:
			_far_particles.emitting = false
		_fade_tween = create_tween()
		_fade_tween.tween_property(self, "modulate:a", 0.0, fade_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_fade_tween.tween_callback(func() -> void:
			if not _is_night_active:
				visible = false
		)

static func _get_firefly_material() -> CanvasItemMaterial:
	if _mat_firefly == null:
		_mat_firefly = CanvasItemMaterial.new()
		_mat_firefly.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_mat_firefly.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _mat_firefly

static func _get_firefly_texture() -> GradientTexture2D:
	if _tex_firefly == null:
		var g: Gradient = Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.24, 0.58, 1.0])
		g.colors = PackedColorArray([
			Color(1.0, 1.0, 0.94, 1.0),
			Color(0.95, 1.0, 0.68, 0.72),
			Color(0.82, 0.96, 0.45, 0.18),
			Color(0.75, 0.92, 0.35, 0.0)
		])
		_tex_firefly = GradientTexture2D.new()
		_tex_firefly.gradient = g
		_tex_firefly.fill = GradientTexture2D.FILL_RADIAL
		_tex_firefly.fill_from = Vector2(0.5, 0.5)
		_tex_firefly.fill_to = Vector2(0.5, 0.0)
		_tex_firefly.width = 24
		_tex_firefly.height = 24
	return _tex_firefly
