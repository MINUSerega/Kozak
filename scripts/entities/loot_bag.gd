extends Area2D
class_name LootBag

## Єдиний час життя предмета на землі (20 хвилин = 1200 сек)
@export var lifetime_seconds: float = 1200.0
## Радіус авто-злипання однакових стакабельних ресурсів на землі
const STACK_MERGE_RADIUS: float = 95.0
## Базовий візуальний розмір іконки предмета на землі (пікселі світу)
const WORLD_ICON_SIZE: float = 34.0
## Тривалість попереджувального блимання перед зникненням
const BLINK_WARNING_SECONDS: float = 10.0
const FALLBACK_SCENE_PATH: String = "res://scenes/entities/loot_bag.tscn"
const TEX_BEAM_OUTER_PATH: String = "res://assets/lighting/loot_beam_outer.png"
const TEX_BEAM_CORE_PATH: String = "res://assets/lighting/loot_beam_core.png"

# Статичний кеш текстур і матеріалів (нуль зайвих алокацій на кожному дропі)
static var _cached_shadow_tex: GradientTexture2D = null
static var _cached_glow_tex: GradientTexture2D = null
static var _cached_spark_tex: GradientTexture2D = null
static var _cached_beam_outer_tex: Texture2D = null
static var _cached_beam_core_tex: Texture2D = null
static var _mat_unshaded_mix: CanvasItemMaterial = null
static var _mat_unshaded_add: CanvasItemMaterial = null

## Предмет, який представляє цей фізичний дроп на землі
var item_data: ItemData = null
## Поле сумісності зі старим кодом (якщо хтось передав масив — беремо перший предмет)
var items_inside: Array[ItemData] = []

var _life_remaining: float = 1200.0
var _is_hovered: bool = false
var _is_collected: bool = false
var _is_in_flight: bool = false
var _has_beam: bool = false
var _base_icon_scale: Vector2 = Vector2.ONE
var _beam_outer_base_scale: Vector2 = Vector2.ONE
var _beam_core_base_scale: Vector2 = Vector2.ONE
var _beam_outer_base_alpha: float = 0.0
var _beam_core_base_alpha: float = 0.0
var _ground_glow_base_alpha: float = 0.0
var _pulse_phase: float = 0.0

@onready var shadow_sprite: Sprite2D = get_node_or_null("ShadowSprite") as Sprite2D
@onready var ground_glow: Sprite2D = get_node_or_null("GroundGlow") as Sprite2D
@onready var beam_outer: Sprite2D = get_node_or_null("BeamOuter") as Sprite2D
@onready var beam_core: Sprite2D = get_node_or_null("BeamCore") as Sprite2D
@onready var spark_particles: CPUParticles2D = get_node_or_null("SparkParticles") as CPUParticles2D
@onready var icon_sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var land_flash: Sprite2D = get_node_or_null("LandFlash") as Sprite2D
@onready var name_label: Label = get_node_or_null("Label") as Label

## Статичний спавнер фізичного луту з авто-злипанням ресурсів (Stack Merging) і розльотом по дузі
static func spawn_drops(
	parent: Node,
	origin: Vector2,
	drops: Array[ItemData],
	loot_scene: PackedScene = null,
	fan_spread_x: float = 52.0
) -> void:
	if parent == null or drops.is_empty():
		return

	var packed: PackedScene = loot_scene
	if packed == null and ResourceLoader.exists(FALLBACK_SCENE_PATH):
		packed = load(FALLBACK_SCENE_PATH) as PackedScene
	if packed == null:
		return

	var tree: SceneTree = parent.get_tree()
	var items_to_spawn: Array[ItemData] = []

	for raw_item: ItemData in drops:
		if raw_item == null or raw_item.quantity <= 0:
			continue

		var remaining_qty: int = raw_item.quantity
		# 1. Авто-злипання стакабельних ресурсів із сусідніми стопками у радіусі ~95 px
		if raw_item.is_stackable and tree != null:
			var best_merge: LootBag = _find_merge_candidate(tree, origin.x, raw_item.id)
			if best_merge != null:
				remaining_qty = best_merge.merge_quantity(remaining_qty)

		if remaining_qty <= 0:
			continue

		var spawn_copy: ItemData = raw_item.duplicate() as ItemData
		spawn_copy.quantity = remaining_qty
		items_to_spawn.append(spawn_copy)

	var total_count: int = items_to_spawn.size()
	if total_count == 0:
		return

	# 2. Спавнимо кожен окремий предмет і запускаємо легкою фізичною дугою з рівномірним розльотом
	for idx: int in range(total_count):
		var drop_item: ItemData = items_to_spawn[idx]
		var inst: Node = packed.instantiate()
		if not (inst is LootBag):
			inst.queue_free()
			continue

		var loot_node: LootBag = inst as LootBag
		loot_node.item_data = drop_item
		loot_node.global_position = Vector2(origin.x, 0.0)
		parent.add_child(loot_node)

		var target_offset: float = 0.0
		if total_count == 1:
			target_offset = randf_range(-fan_spread_x * 0.45, fan_spread_x * 0.45)
		else:
			var t: float = float(idx) / float(total_count - 1)
			target_offset = lerpf(-fan_spread_x, fan_spread_x, t) + randf_range(-10.0, 10.0)

		loot_node.launch_arc(target_offset)

## Пошук існуючого стаку того ж ресурсу поблизу для автоматичного об'єднання
static func _find_merge_candidate(tree: SceneTree, origin_x: float, item_id: String) -> LootBag:
	var best: LootBag = null
	var best_dist: float = STACK_MERGE_RADIUS
	for node: Node in tree.get_nodes_in_group("Loot"):
		if not (node is LootBag):
			continue
		var bag: LootBag = node as LootBag
		if not is_instance_valid(bag) or bag._is_collected or bag.item_data == null:
			continue
		if not bag.item_data.is_stackable or bag.item_data.id != item_id:
			continue
		var max_stack: int = maxi(1, bag.item_data.max_stack_size)
		if bag.item_data.quantity >= max_stack:
			continue
		var dist_x: float = absf(bag.global_position.x - origin_x)
		if dist_x <= best_dist:
			best_dist = dist_x
			best = bag
	return best

func _ready() -> void:
	add_to_group("Loot")
	input_pickable = true
	_life_remaining = maxf(1.0, lifetime_seconds)
	_pulse_phase = randf() * TAU

	if item_data == null and not items_inside.is_empty():
		item_data = items_inside[0]

	if item_data == null:
		queue_free()
		return

	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)

	_setup_visuals()
	_refresh_hover_label()
	if name_label != null:
		name_label.hide()

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _process(delta: float) -> void:
	if _is_collected:
		return

	_life_remaining -= delta
	if _life_remaining <= 0.0:
		queue_free()
		return

	# Останні 10 секунд — м'яке попереджувальне блимання перед зникненням
	if _life_remaining <= BLINK_WARNING_SECONDS:
		var blink: float = 0.35 + 0.65 * absf(sin(_life_remaining * 7.0))
		modulate.a = blink
	elif modulate.a < 0.99:
		modulate.a = 1.0

	# Надійне визначення наведення курсора в світових координатах (без залежності від collision_layer)
	var vp: Viewport = get_viewport()
	var mouse_over_ui: bool = vp != null and vp.gui_get_hovered_control() != null
	var hovered_now: bool = (not mouse_over_ui) and (not _is_in_flight) and contains_world_point(get_global_mouse_position())
	if hovered_now != _is_hovered:
		_set_hovered(hovered_now)

	# Живе AAA-мерехтіння об'ємного променя, гарячого ядра та світлової плями на землі
	if _has_beam and not _is_in_flight:
		_pulse_phase += delta * 2.6
		var wave_slow: float = 0.5 + 0.5 * sin(_pulse_phase)
		var wave_shimmer: float = 0.5 + 0.5 * sin(_pulse_phase * 2.3 + 1.1)
		var breath: float = wave_slow * 0.7 + wave_shimmer * 0.3

		if beam_outer != null and beam_outer.visible:
			beam_outer.modulate.a = _beam_outer_base_alpha * lerpf(0.84, 1.06, breath)
			beam_outer.scale.x = _beam_outer_base_scale.x * lerpf(0.95, 1.07, wave_slow)
		if beam_core != null and beam_core.visible:
			beam_core.modulate.a = _beam_core_base_alpha * lerpf(0.82, 1.12, wave_shimmer)
			beam_core.scale.x = _beam_core_base_scale.x * lerpf(0.90, 1.12, wave_shimmer)
		if ground_glow != null and ground_glow.visible:
			ground_glow.modulate.a = _ground_glow_base_alpha * lerpf(0.78, 1.08, wave_slow)

## Додає кількість до існуючого стаку на землі, підстрибує й скидає 20-хвилинний таймер
func merge_quantity(add_qty: int) -> int:
	if _is_collected or item_data == null or not item_data.is_stackable or add_qty <= 0:
		return add_qty

	var max_stack: int = maxi(1, item_data.max_stack_size)
	var space_left: int = maxi(0, max_stack - item_data.quantity)
	if space_left <= 0:
		return add_qty

	var added: int = mini(space_left, add_qty)
	item_data.quantity += added
	_life_remaining = maxf(1.0, lifetime_seconds)
	modulate.a = 1.0
	_refresh_hover_label()

	if icon_sprite != null and not _is_in_flight:
		var hop: Tween = create_tween()
		hop.tween_property(icon_sprite, "position:y", -32.0, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		hop.tween_property(icon_sprite, "position:y", -18.0, 0.12).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if _has_beam and not _is_in_flight:
		_play_land_flash()

	return add_qty - added

## Плавна фізична дуга вильоту предмета з ворога на землю Y = 0 + спалах променя при приземленні
func launch_arc(target_offset_x: float) -> void:
	_is_in_flight = true
	var start_x: float = global_position.x
	var end_x: float = maxf(60.0, start_x + target_offset_x)
	var peak_h: float = randf_range(52.0, 78.0)
	var duration: float = randf_range(0.32, 0.44)

	# Ховаємо промінь на час польоту, щоб він ефектно спалахнув у момент удару об землю!
	_set_beam_visible(false)

	if icon_sprite != null:
		icon_sprite.position.y = -54.0
	if shadow_sprite != null:
		shadow_sprite.scale = Vector2(0.45, 0.45)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "global_position:x", end_x, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(_update_arc_height.bind(peak_h), 0.0, 1.0, duration)
	tween.chain().tween_callback(func() -> void:
		_is_in_flight = false
		if is_instance_valid(icon_sprite):
			icon_sprite.position.y = -18.0
		if is_instance_valid(shadow_sprite):
			shadow_sprite.scale = Vector2.ONE
		if _has_beam and not _is_collected:
			_play_beam_ignite()
	)

func _update_arc_height(t: float, peak_h: float) -> void:
	var arc_y: float
	if t < 0.78:
		var u: float = t / 0.78
		var parabola: float = 4.0 * u * (1.0 - u)
		arc_y = lerpf(-54.0, -18.0, u) - parabola * peak_h
	else:
		var b: float = (t - 0.78) / 0.22
		var bounce: float = 4.0 * b * (1.0 - b)
		arc_y = -18.0 - bounce * 10.0

	if icon_sprite != null:
		icon_sprite.position.y = arc_y
	if shadow_sprite != null:
		var height_ratio: float = clampf((-arc_y - 18.0) / 110.0, 0.0, 1.0)
		var sh_scale: float = lerpf(1.0, 0.45, height_ratio)
		shadow_sprite.scale = Vector2(sh_scale, sh_scale)

## AAA-спалах променя в небо в момент приземлення цінного предмета (Diablo / PoE стиль)
func _play_beam_ignite() -> void:
	_set_beam_visible(true)
	if beam_outer != null:
		beam_outer.scale = Vector2(_beam_outer_base_scale.x * 1.45, _beam_outer_base_scale.y * 0.12)
		var tw_o: Tween = create_tween()
		tw_o.tween_property(beam_outer, "scale", Vector2(_beam_outer_base_scale.x * 1.08, _beam_outer_base_scale.y * 1.12), 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw_o.tween_property(beam_outer, "scale", _beam_outer_base_scale, 0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if beam_core != null:
		beam_core.scale = Vector2(_beam_core_base_scale.x * 1.6, _beam_core_base_scale.y * 0.10)
		var tw_c: Tween = create_tween()
		tw_c.tween_property(beam_core, "scale", Vector2(_beam_core_base_scale.x * 1.12, _beam_core_base_scale.y * 1.16), 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw_c.tween_property(beam_core, "scale", _beam_core_base_scale, 0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_play_land_flash()

func _play_land_flash() -> void:
	if land_flash == null or item_data == null:
		return
	var rarity_col: Color = ItemData.get_rarity_border_color(item_data.rarity)
	var bright_col: Color = rarity_col.lerp(Color.WHITE, 0.62)
	land_flash.modulate = Color(bright_col.r, bright_col.g, bright_col.b, 0.92)
	land_flash.scale = Vector2(0.35, 0.16)
	land_flash.show()
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(land_flash, "scale", Vector2(1.45, 0.42), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(land_flash, "modulate:a", 0.0, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(land_flash.hide)

func _set_beam_visible(state: bool) -> void:
	var show_now: bool = state and _has_beam
	if beam_outer != null:
		beam_outer.visible = show_now
	if beam_core != null:
		beam_core.visible = show_now
	if ground_glow != null:
		ground_glow.visible = show_now
	if spark_particles != null:
		spark_particles.emitting = show_now

## Перевірка, чи предмет доступний для підбору гравцем або петом
func can_be_collected() -> bool:
	return not _is_collected and visible and item_data != null

## Перевірка, чи потрапив світовий клік ЛКМ у зону цього предмета на землі
func contains_world_point(world_pos: Vector2) -> bool:
	if not can_be_collected():
		return false
	var center: Vector2 = global_position + Vector2(0.0, -18.0)
	return world_pos.distance_squared_to(center) <= 32.0 * 32.0

## Універсальний метод підбору предмета гравцем або майбутнім Петом-лутером
func collect_by(collector_player: Player) -> bool:
	if _is_collected or item_data == null:
		return false
	if collector_player == null or not is_instance_valid(collector_player) or collector_player.is_dead:
		return false

	_is_collected = true
	input_pickable = false
	if name_label != null:
		name_label.hide()
	_set_beam_visible(false)
	if land_flash != null:
		land_flash.hide()

	var picked_qty: int = maxi(1, item_data.quantity)
	var item_copy: ItemData = item_data.duplicate() as ItemData
	item_copy.quantity = picked_qty
	collector_player.add_item(item_copy)

	# Спливаюче повідомлення на HUD (без рамки, іконка + назва + кількість, 3 сек)
	var ui_node: Node = get_tree().get_first_node_in_group("GameUI")
	if ui_node != null and ui_node.has_method("show_loot_pickup_toast"):
		ui_node.call("show_loot_pickup_toast", item_copy, picked_qty)

	var target_pos: Vector2 = collector_player.global_position + Vector2(0.0, -70.0)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "global_position", target_pos, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.0, 0.14)
	tw.tween_property(self, "scale", Vector2(0.55, 0.55), 0.14)
	tw.chain().tween_callback(queue_free)
	return true

func _setup_visuals() -> void:
	# 1. М'яка тінь на траві Y = 0
	if shadow_sprite != null:
		shadow_sprite.texture = _get_shadow_texture()
		shadow_sprite.position = Vector2(0.0, -2.0)
		shadow_sprite.modulate = Color(0.0, 0.0, 0.0, 0.54)

	# 2. Реальна іконка предмета, вирівняна до акуратних ~34x34 px у світі
	if icon_sprite != null:
		var tex: Texture2D = item_data.get_icon()
		if tex != null:
			icon_sprite.texture = tex
		var tex_size: Vector2 = icon_sprite.texture.get_size() if icon_sprite.texture != null else Vector2(32.0, 32.0)
		var max_dim: float = maxf(1.0, maxf(tex_size.x, tex_size.y))
		var norm_scale: float = WORLD_ICON_SIZE / max_dim
		_base_icon_scale = Vector2(norm_scale, norm_scale)
		icon_sprite.scale = _base_icon_scale
		icon_sprite.position = Vector2(0.0, -18.0)

	# 3. Багатошаровий об'ємний AAA-промінь світла для всіх тирів від Незвичайного до Унікального
	var rarity: ItemData.Rarity = item_data.rarity
	_has_beam = int(rarity) >= int(ItemData.Rarity.UNCOMMON)

	if land_flash != null:
		land_flash.texture = _get_glow_texture()
		land_flash.material = _get_mat_add()
		land_flash.visible = false

	if not _has_beam:
		_set_beam_visible(false)
		return

	var rarity_col: Color = ItemData.get_rarity_border_color(rarity)
	var core_col: Color = rarity_col.lerp(Color.WHITE, 0.72)

	var beam_h: float = 110.0
	var beam_w: float = 64.0
	var spark_count: int = 5
	match rarity:
		ItemData.Rarity.UNCOMMON:
			beam_h = 112.0
			beam_w = 64.0
			_beam_outer_base_alpha = 0.68
			_beam_core_base_alpha = 0.72
			_ground_glow_base_alpha = 0.55
			spark_count = 5
		ItemData.Rarity.RARE:
			beam_h = 162.0
			beam_w = 80.0
			_beam_outer_base_alpha = 0.80
			_beam_core_base_alpha = 0.86
			_ground_glow_base_alpha = 0.72
			spark_count = 8
		ItemData.Rarity.EPIC:
			beam_h = 205.0
			beam_w = 92.0
			_beam_outer_base_alpha = 0.88
			_beam_core_base_alpha = 0.94
			_ground_glow_base_alpha = 0.82
			spark_count = 11
		ItemData.Rarity.LEGENDARY:
			beam_h = 250.0
			beam_w = 108.0
			_beam_outer_base_alpha = 0.95
			_beam_core_base_alpha = 1.00
			_ground_glow_base_alpha = 0.92
			spark_count = 15
		ItemData.Rarity.UNIQUE:
			beam_h = 285.0
			beam_w = 120.0
			_beam_outer_base_alpha = 1.00
			_beam_core_base_alpha = 1.00
			_ground_glow_base_alpha = 1.00
			spark_count = 18

	# Шар А: М'яка еліптична світлова пляма на землі Y = 0
	if ground_glow != null:
		ground_glow.texture = _get_glow_texture()
		ground_glow.material = _get_mat_add()
		ground_glow.position = Vector2(0.0, -3.0)
		ground_glow.scale = Vector2(beam_w / 88.0, beam_w / 290.0)
		ground_glow.modulate = Color(rarity_col.r, rarity_col.g, rarity_col.b, _ground_glow_base_alpha)

	# Шар Б: Широкий об'ємний кольоровий стовп (UNSHADED MIX — соковито видно навіть на яскравому денному небі!)
	if beam_outer != null:
		var outer_tex: Texture2D = _get_beam_outer_texture()
		beam_outer.texture = outer_tex
		beam_outer.material = _get_mat_mix()
		beam_outer.centered = false
		if outer_tex != null:
			var o_sz: Vector2 = outer_tex.get_size()
			beam_outer.offset = Vector2(-o_sz.x * 0.5, -o_sz.y)
			_beam_outer_base_scale = Vector2(beam_w / maxf(1.0, o_sz.x), beam_h / maxf(1.0, o_sz.y))
		else:
			_beam_outer_base_scale = Vector2.ONE
		beam_outer.scale = _beam_outer_base_scale
		beam_outer.position = Vector2(0.0, 2.0)
		beam_outer.modulate = Color(rarity_col.r, rarity_col.g, rarity_col.b, _beam_outer_base_alpha)

	# Шар В: Гаряче світле гостре ядро променя (UNSHADED ADD — справжнє оптичне світіння!)
	if beam_core != null:
		var core_tex: Texture2D = _get_beam_core_texture()
		beam_core.texture = core_tex
		beam_core.material = _get_mat_add()
		beam_core.centered = false
		if core_tex != null:
			var c_sz: Vector2 = core_tex.get_size()
			beam_core.offset = Vector2(-c_sz.x * 0.5, -c_sz.y)
			_beam_core_base_scale = Vector2((beam_w * 0.66) / maxf(1.0, c_sz.x), (beam_h * 0.94) / maxf(1.0, c_sz.y))
		else:
			_beam_core_base_scale = Vector2.ONE
		beam_core.scale = _beam_core_base_scale
		beam_core.position = Vector2(0.0, 2.0)
		beam_core.modulate = Color(core_col.r, core_col.g, core_col.b, _beam_core_base_alpha)

	# Шар Г: Легкі світні іскри, що плавно підіймаються вздовж променя (працює на ПК/Android/iOS)
	if spark_particles != null:
		spark_particles.material = _get_mat_add()
		spark_particles.texture = _get_spark_texture()
		spark_particles.amount = spark_count
		spark_particles.lifetime = clampf(beam_h / 72.0, 1.3, 3.2)
		spark_particles.preprocess = 0.6
		spark_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		spark_particles.emission_rect_extents = Vector2(beam_w * 0.16, 8.0)
		spark_particles.direction = Vector2(0.0, -1.0)
		spark_particles.spread = 9.0
		spark_particles.gravity = Vector2(0.0, -12.0)
		spark_particles.initial_velocity_min = 24.0
		spark_particles.initial_velocity_max = 52.0
		spark_particles.scale_amount_min = 0.16
		spark_particles.scale_amount_max = 0.34

		var spark_ramp: Gradient = Gradient.new()
		spark_ramp.set_color(0, Color(core_col.r, core_col.g, core_col.b, 0.0))
		spark_ramp.add_point(0.18, Color(core_col.r, core_col.g, core_col.b, 0.95))
		spark_ramp.add_point(0.68, Color(rarity_col.r, rarity_col.g, rarity_col.b, 0.70))
		spark_ramp.set_color(3, Color(rarity_col.r, rarity_col.g, rarity_col.b, 0.0))
		spark_particles.color_ramp = spark_ramp
		spark_particles.emitting = true

	_set_beam_visible(true)

func _refresh_hover_label() -> void:
	if name_label == null or item_data == null:
		return
	var title: String = (item_data as EquipmentData).get_display_name() if item_data is EquipmentData else item_data.get_localized_name()
	if item_data.quantity > 1:
		title += " ×%d" % item_data.quantity
	name_label.text = title
	UIPalette.style_world_label(name_label, ItemData.get_rarity_text_color(item_data.rarity), Vector2.ONE, 14)
	name_label.offset_left = -140.0
	name_label.offset_right = 140.0
	name_label.offset_top = -68.0
	name_label.offset_bottom = -42.0

func _set_hovered(hovered: bool) -> void:
	_is_hovered = hovered
	if _is_hovered and not _is_collected:
		if name_label != null:
			var settings: GameSettings = GameSettings.get_instance()
			if settings == null or not settings.hud_hidden:
				name_label.show()
		if icon_sprite != null:
			icon_sprite.scale = _base_icon_scale * 1.16
			icon_sprite.modulate = Color(1.18, 1.15, 1.08, 1.0)
	else:
		if name_label != null:
			name_label.hide()
		if icon_sprite != null:
			icon_sprite.scale = _base_icon_scale
			icon_sprite.modulate = Color.WHITE

func _on_language_changed(_locale: String) -> void:
	_refresh_hover_label()

static func _get_mat_mix() -> CanvasItemMaterial:
	if _mat_unshaded_mix == null:
		_mat_unshaded_mix = CanvasItemMaterial.new()
		_mat_unshaded_mix.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_mat_unshaded_mix.blend_mode = CanvasItemMaterial.BLEND_MODE_MIX
	return _mat_unshaded_mix

static func _get_mat_add() -> CanvasItemMaterial:
	if _mat_unshaded_add == null:
		_mat_unshaded_add = CanvasItemMaterial.new()
		_mat_unshaded_add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_mat_unshaded_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _mat_unshaded_add

static func _get_beam_outer_texture() -> Texture2D:
	if _cached_beam_outer_tex == null and ResourceLoader.exists(TEX_BEAM_OUTER_PATH):
		_cached_beam_outer_tex = load(TEX_BEAM_OUTER_PATH) as Texture2D
	return _cached_beam_outer_tex

static func _get_beam_core_texture() -> Texture2D:
	if _cached_beam_core_tex == null and ResourceLoader.exists(TEX_BEAM_CORE_PATH):
		_cached_beam_core_tex = load(TEX_BEAM_CORE_PATH) as Texture2D
	return _cached_beam_core_tex

static func _get_shadow_texture() -> GradientTexture2D:
	if _cached_shadow_tex != null:
		return _cached_shadow_tex
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(0.0, 0.0, 0.0, 0.85))
	grad.add_point(0.55, Color(0.0, 0.0, 0.0, 0.38))
	grad.set_color(2, Color(0.0, 0.0, 0.0, 0.0))
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 40
	tex.height = 14
	_cached_shadow_tex = tex
	return _cached_shadow_tex

static func _get_glow_texture() -> GradientTexture2D:
	if _cached_glow_tex != null:
		return _cached_glow_tex
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.92))
	grad.add_point(0.42, Color(1.0, 1.0, 1.0, 0.36))
	grad.set_color(2, Color(1.0, 1.0, 1.0, 0.0))
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 96
	tex.height = 96
	_cached_glow_tex = tex
	return _cached_glow_tex

static func _get_spark_texture() -> GradientTexture2D:
	if _cached_spark_tex != null:
		return _cached_spark_tex
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	grad.add_point(0.35, Color(1.0, 1.0, 1.0, 0.72))
	grad.set_color(2, Color(1.0, 1.0, 1.0, 0.0))
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 16
	tex.height = 16
	_cached_spark_tex = tex
	return _cached_spark_tex
