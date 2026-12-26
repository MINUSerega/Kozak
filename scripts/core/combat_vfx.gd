extends RefCounted
class_name CombatVFX

## Універсальний генератор легких 2D-ефектів бою та пересування (CPUParticles2D — 100% сумісність із gl_compatibility / Android / iOS).
## Усі текстури й матеріали кешуються один раз за сесію без навантаження на пам'ять.

static var _mat_add_unshaded: CanvasItemMaterial = null
static var _tex_spark_streak: GradientTexture2D = null
static var _tex_soft_glow: GradientTexture2D = null
static var _tex_dust_puff: GradientTexture2D = null

## Спавнить спрямовані іскри в точці влучання (керовані перемикачем show_hit_sparks у Налаштуваннях)
static func spawn_hit_sparks(parent: Node, world_pos: Vector2, is_critical: bool = false, hit_dir_x: float = 0.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and not settings.show_hit_sparks:
		return

	var root: Node2D = Node2D.new()
	root.global_position = world_pos
	root.z_index = 12
	parent.add_child(root)

	var mat_add: CanvasItemMaterial = _get_mat_add_unshaded()

	# 1. Спрямований сніп іскор (у напрямку удару + живий розліт із гравітацією)
	var sparks: CPUParticles2D = CPUParticles2D.new()
	sparks.material = mat_add
	sparks.texture = _get_spark_streak_texture()
	sparks.one_shot = true
	sparks.explosiveness = 0.92
	sparks.amount = 18 if is_critical else 11
	sparks.lifetime = 0.34 if is_critical else 0.27
	sparks.lifetime_randomness = 0.35
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 6.0

	var dir_x: float = hit_dir_x if not is_zero_approx(hit_dir_x) else 0.0
	sparks.direction = Vector2(dir_x * 0.75, -0.55).normalized() if dir_x != 0.0 else Vector2(0.0, -1.0)
	sparks.spread = 78.0 if dir_x != 0.0 else 155.0
	sparks.gravity = Vector2(0.0, 420.0)
	sparks.initial_velocity_min = 155.0 if is_critical else 115.0
	sparks.initial_velocity_max = 330.0 if is_critical else 235.0
	sparks.damping_min = 120.0
	sparks.damping_max = 260.0
	sparks.scale_amount_min = 0.65 if is_critical else 0.50
	sparks.scale_amount_max = 1.15 if is_critical else 0.90
	sparks.particle_flag_align_y = true

	var spark_grad: Gradient = Gradient.new()
	if is_critical:
		spark_grad.offsets = PackedFloat32Array([0.0, 0.25, 0.68, 1.0])
		spark_grad.colors = PackedColorArray([
			Color(1.0, 1.0, 0.92, 1.0),
			Color(1.0, 0.87, 0.42, 0.98),
			Color(1.0, 0.52, 0.14, 0.70),
			Color(0.85, 0.22, 0.05, 0.0)
		])
	else:
		spark_grad.offsets = PackedFloat32Array([0.0, 0.30, 0.72, 1.0])
		spark_grad.colors = PackedColorArray([
			Color(1.0, 0.97, 0.86, 1.0),
			Color(1.0, 0.76, 0.38, 0.92),
			Color(0.92, 0.42, 0.14, 0.58),
			Color(0.65, 0.18, 0.04, 0.0)
		])
	sparks.color_ramp = spark_grad
	root.add_child(sparks)
	sparks.emitting = true

	# 2. Крихітний теплий спалах у точці контакту (не фарбує ворога, лише підсвічує вихід іскор)
	var core: Sprite2D = Sprite2D.new()
	core.material = mat_add
	core.texture = _get_soft_glow_texture()
	core.modulate = Color(1.0, 0.90, 0.55, 0.72 if is_critical else 0.52)
	var start_scale: float = 0.55 if is_critical else 0.38
	var end_scale: float = 1.05 if is_critical else 0.72
	core.scale = Vector2(start_scale, start_scale)
	root.add_child(core)

	var tw: Tween = root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(core, "scale", Vector2(end_scale, end_scale), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(core, "modulate:a", 0.0, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	var tree: SceneTree = root.get_tree()
	if tree != null:
		tree.create_timer(0.55).timeout.connect(func() -> void:
			if is_instance_valid(root):
				root.queue_free()
		)

## Спавнить м'яку хмарку пилу з-під ніг на лінії землі Y = 0 під час бігу
static func spawn_footstep_dust(parent: Node, world_pos: Vector2, move_dir_x: float) -> void:
	if parent == null or not is_instance_valid(parent):
		return

	var dust: CPUParticles2D = CPUParticles2D.new()
	var back_x: float = -signf(move_dir_x) if not is_zero_approx(move_dir_x) else -1.0
	dust.global_position = Vector2(world_pos.x + back_x * 6.0, world_pos.y - 3.0)
	dust.z_index = 4
	dust.texture = _get_dust_puff_texture()
	dust.one_shot = true
	dust.explosiveness = 0.85
	dust.amount = 4
	dust.lifetime = 0.44
	dust.lifetime_randomness = 0.25
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(8.0, 2.0)
	dust.direction = Vector2(back_x * 0.85, -0.45).normalized()
	dust.spread = 38.0
	dust.gravity = Vector2(0.0, -18.0)
	dust.initial_velocity_min = 18.0
	dust.initial_velocity_max = 46.0
	dust.damping_min = 45.0
	dust.damping_max = 85.0
	dust.angle_min = -180.0
	dust.angle_max = 180.0
	dust.scale_amount_min = 0.36
	dust.scale_amount_max = 0.62

	var scale_curve: Curve = Curve.new()
	scale_curve.add_point(Vector2(0.0, 0.55))
	scale_curve.add_point(Vector2(0.45, 1.0))
	scale_curve.add_point(Vector2(1.0, 1.35))
	dust.scale_amount_curve = scale_curve

	var dust_grad: Gradient = Gradient.new()
	dust_grad.offsets = PackedFloat32Array([0.0, 0.22, 0.72, 1.0])
	dust_grad.colors = PackedColorArray([
		Color(0.84, 0.76, 0.63, 0.0),
		Color(0.84, 0.76, 0.63, 0.42),
		Color(0.70, 0.63, 0.52, 0.20),
		Color(0.62, 0.56, 0.46, 0.0)
	])
	dust.color_ramp = dust_grad

	parent.add_child(dust)
	dust.emitting = true

	var tree: SceneTree = dust.get_tree()
	if tree != null:
		tree.create_timer(0.65).timeout.connect(func() -> void:
			if is_instance_valid(dust):
				dust.queue_free()
		)

## Ефект бойового скілу клинка (потужний розсікаючий удар або круговий вихор на 360°)
static func spawn_skill_slash(parent: Node, world_pos: Vector2, dir_x: float, is_whirlwind: bool = false) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var root: Node2D = Node2D.new()
	root.global_position = world_pos + Vector2(0.0, -90.0)
	root.z_index = 13
	parent.add_child(root)

	var mat_add: CanvasItemMaterial = _get_mat_add_unshaded()
	var particles: CPUParticles2D = CPUParticles2D.new()
	particles.material = mat_add
	particles.texture = _get_spark_streak_texture()
	particles.one_shot = true
	particles.explosiveness = 0.94
	particles.amount = 34 if is_whirlwind else 24
	particles.lifetime = 0.36 if is_whirlwind else 0.30
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RING if is_whirlwind else CPUParticles2D.EMISSION_SHAPE_SPHERE
	if is_whirlwind:
		particles.emission_ring_radius = 65.0
		particles.emission_ring_inner_radius = 35.0
		particles.spread = 180.0
		particles.direction = Vector2(1.0, 0.0)
	else:
		particles.emission_sphere_radius = 18.0
		particles.direction = Vector2(signf(dir_x) if not is_zero_approx(dir_x) else 1.0, -0.22).normalized()
		particles.spread = 46.0
	particles.gravity = Vector2(0.0, 120.0)
	particles.initial_velocity_min = 240.0
	particles.initial_velocity_max = 460.0
	particles.damping_min = 380.0
	particles.damping_max = 560.0
	particles.scale_amount_min = 0.85
	particles.scale_amount_max = 1.45
	particles.particle_flag_align_y = true

	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.30, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.98, 0.86, 1.0),
		Color(1.0, 0.82, 0.32, 0.96),
		Color(0.96, 0.48, 0.14, 0.65),
		Color(0.85, 0.22, 0.06, 0.0)
	])
	particles.color_ramp = grad
	root.add_child(particles)
	particles.emitting = true

	# Спалах-кільце/дуга розсічення
	var glow: Sprite2D = Sprite2D.new()
	glow.material = mat_add
	glow.texture = _get_soft_glow_texture()
	glow.modulate = Color(1.0, 0.88, 0.42, 0.75)
	glow.position = Vector2(0.0, 0.0) if is_whirlwind else Vector2((signf(dir_x) if not is_zero_approx(dir_x) else 1.0) * 65.0, 0.0)
	glow.scale = Vector2(1.8, 0.65) if is_whirlwind else Vector2(1.5, 0.85)
	root.add_child(glow)

	var tw: Tween = root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(glow, "scale", Vector2(5.2, 1.4) if is_whirlwind else Vector2(3.6, 1.4), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(glow, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	var tree: SceneTree = root.get_tree()
	if tree != null:
		tree.create_timer(0.55).timeout.connect(func() -> void:
			if is_instance_valid(root):
				root.queue_free()
		)

## Ефект золотого бойового кличу (висхідна аура + хвиля сили навколо героя)
static func spawn_skill_warcry(parent: Node, world_pos: Vector2) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var root: Node2D = Node2D.new()
	root.global_position = world_pos + Vector2(0.0, -75.0)
	root.z_index = 13
	parent.add_child(root)

	var mat_add: CanvasItemMaterial = _get_mat_add_unshaded()
	var aura: CPUParticles2D = CPUParticles2D.new()
	aura.material = mat_add
	aura.texture = _get_spark_streak_texture()
	aura.one_shot = true
	aura.explosiveness = 0.82
	aura.amount = 28
	aura.lifetime = 0.65
	aura.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	aura.emission_rect_extents = Vector2(46.0, 14.0)
	aura.direction = Vector2(0.0, -1.0)
	aura.spread = 24.0
	aura.gravity = Vector2(0.0, -90.0)
	aura.initial_velocity_min = 90.0
	aura.initial_velocity_max = 220.0
	aura.scale_amount_min = 0.70
	aura.scale_amount_max = 1.30
	aura.particle_flag_align_y = true

	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.30, 0.75, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.96, 0.74, 0.95),
		Color(1.0, 0.80, 0.28, 0.85),
		Color(0.95, 0.56, 0.14, 0.45),
		Color(0.85, 0.35, 0.06, 0.0)
	])
	aura.color_ramp = grad
	root.add_child(aura)
	aura.emitting = true

	var pulse: Sprite2D = Sprite2D.new()
	pulse.material = mat_add
	pulse.texture = _get_soft_glow_texture()
	pulse.modulate = Color(1.0, 0.86, 0.38, 0.78)
	pulse.scale = Vector2(1.2, 1.2)
	root.add_child(pulse)

	var tw: Tween = root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(pulse, "scale", Vector2(4.6, 4.6), 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(pulse, "modulate:a", 0.0, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	var tree: SceneTree = root.get_tree()
	if tree != null:
		tree.create_timer(0.80).timeout.connect(func() -> void:
			if is_instance_valid(root):
				root.queue_free()
		)

## Ефект золотого шлейфу ривка між стартовою і кінцевою точками по лінії Y = 0
static func spawn_skill_dash_trail(parent: Node, from_pos: Vector2, to_pos: Vector2) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var mid_pos: Vector2 = (from_pos + to_pos) * 0.5 + Vector2(0.0, -85.0)
	var dist_x: float = maxf(40.0, absf(to_pos.x - from_pos.x))
	var root: Node2D = Node2D.new()
	root.global_position = mid_pos
	root.z_index = 13
	parent.add_child(root)

	var mat_add: CanvasItemMaterial = _get_mat_add_unshaded()
	var streak: Sprite2D = Sprite2D.new()
	streak.material = mat_add
	streak.texture = _get_soft_glow_texture()
	streak.modulate = Color(1.0, 0.90, 0.52, 0.78)
	streak.scale = Vector2(dist_x / 36.0, 0.72)
	root.add_child(streak)

	var tw: Tween = root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(streak, "scale:y", 0.12, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(streak, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	var tree: SceneTree = root.get_tree()
	if tree != null:
		tree.create_timer(0.40).timeout.connect(func() -> void:
			if is_instance_valid(root):
				root.queue_free()
		)

static func _get_mat_add_unshaded() -> CanvasItemMaterial:
	if _mat_add_unshaded == null:
		_mat_add_unshaded = CanvasItemMaterial.new()
		_mat_add_unshaded.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_mat_add_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _mat_add_unshaded

static func _get_spark_streak_texture() -> GradientTexture2D:
	if _tex_spark_streak == null:
		var g: Gradient = Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([
			Color(1.0, 1.0, 1.0, 1.0),
			Color(1.0, 0.95, 0.80, 0.82),
			Color(1.0, 0.80, 0.50, 0.0)
		])
		_tex_spark_streak = GradientTexture2D.new()
		_tex_spark_streak.gradient = g
		_tex_spark_streak.fill = GradientTexture2D.FILL_RADIAL
		_tex_spark_streak.fill_from = Vector2(0.5, 0.5)
		_tex_spark_streak.fill_to = Vector2(0.5, 0.0)
		_tex_spark_streak.width = 6
		_tex_spark_streak.height = 18
	return _tex_spark_streak

static func _get_soft_glow_texture() -> GradientTexture2D:
	if _tex_soft_glow == null:
		var g: Gradient = Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.30, 0.70, 1.0])
		g.colors = PackedColorArray([
			Color(1.0, 1.0, 1.0, 1.0),
			Color(1.0, 0.94, 0.78, 0.60),
			Color(1.0, 0.80, 0.45, 0.14),
			Color(1.0, 0.75, 0.35, 0.0)
		])
		_tex_soft_glow = GradientTexture2D.new()
		_tex_soft_glow.gradient = g
		_tex_soft_glow.fill = GradientTexture2D.FILL_RADIAL
		_tex_soft_glow.fill_from = Vector2(0.5, 0.5)
		_tex_soft_glow.fill_to = Vector2(0.5, 0.0)
		_tex_soft_glow.width = 48
		_tex_soft_glow.height = 48
	return _tex_soft_glow

static func _get_dust_puff_texture() -> GradientTexture2D:
	if _tex_dust_puff == null:
		var g: Gradient = Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 0.82, 1.0])
		g.colors = PackedColorArray([
			Color(1.0, 1.0, 1.0, 0.90),
			Color(1.0, 1.0, 1.0, 0.55),
			Color(1.0, 1.0, 1.0, 0.16),
			Color(1.0, 1.0, 1.0, 0.0)
		])
		_tex_dust_puff = GradientTexture2D.new()
		_tex_dust_puff.gradient = g
		_tex_dust_puff.fill = GradientTexture2D.FILL_RADIAL
		_tex_dust_puff.fill_from = Vector2(0.5, 0.5)
		_tex_dust_puff.fill_to = Vector2(0.5, 0.0)
		_tex_dust_puff.width = 24
		_tex_dust_puff.height = 24
	return _tex_dust_puff
