extends CharacterBody2D
class_name PetCompanion

## Супутник-лутер (кіт / пес): бігає за героєм по лінії землі Y = 0, сам підбігає до дропу поруч
## і збирає його в сумку через LootBag.collect_by(). Акуратно зупиняється, якщо 32 слоти заповнені.

enum State { IDLE, FOLLOW, FETCH_LOOT }

@export_category("Ідентифікація та Баланс Пета")
@export var pet_id: String = "pet_0001"
@export var follow_offset_x: float = 84.0
@export var follow_speed: float = 250.0
@export var sprint_speed: float = 410.0
@export var teleport_distance: float = 880.0
@export var loot_scan_radius: float = 380.0
@export var pickup_reach: float = 36.0
@export var pickup_cooldown: float = 0.22
## Опціональна власна текстура пета (коли намалюєш фінальний арт — просто перетягни сюди в Інспекторі)
@export var custom_sprite_texture: Texture2D = null

var owner_player: Player = null
var current_state: State = State.IDLE

var _target_loot: LootBag = null
var _scan_timer: float = 0.0
var _pickup_cd_timer: float = 0.0
var _anim_phase: float = 0.0
var _dust_timer: float = 0.0
var _facing_dir: float = 1.0
var _gravity: float = 980.0

var _visuals: Node2D = null
var _body_root: Node2D = null
var _tail_node: Node2D = null
var _name_label: Label = null

func _ready() -> void:
	add_to_group("Pet")
	collision_layer = 0
	collision_mask = 1
	z_index = 4
	_gravity = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))

	_ensure_structure()
	_bind_ui_settings()

func _exit_tree() -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		if settings.settings_changed.is_connected(_apply_ui_visibility):
			settings.settings_changed.disconnect(_apply_ui_visibility)
		if settings.hud_hidden_changed.is_connected(_on_hud_hidden_changed):
			settings.hud_hidden_changed.disconnect(_on_hud_hidden_changed)
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

## Прив'язує пета до власника й миттєво ставить поруч на Y = 0
func bind_owner(player: Player) -> void:
	owner_player = player
	if owner_player != null and is_instance_valid(owner_player):
		snap_to_owner()

## Миттєво переносить супутника поруч із героєм (старт, телепорт, воскресіння)
func snap_to_owner() -> void:
	if owner_player == null or not is_instance_valid(owner_player):
		return
	var behind_dir: float = -1.0
	if owner_player.visuals != null and owner_player.visuals.scale.x < 0.0:
		behind_dir = 1.0
	global_position = Vector2(maxf(48.0, owner_player.global_position.x + behind_dir * follow_offset_x), 0.0)
	velocity = Vector2.ZERO
	_target_loot = null
	current_state = State.IDLE

func _physics_process(delta: float) -> void:
	if owner_player == null or not is_instance_valid(owner_player):
		return

	if not is_on_floor():
		velocity.y += _gravity * delta
	else:
		velocity.y = 0.0

	if owner_player.is_dead:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		_target_loot = null
		current_state = State.IDLE
		move_and_slide()
		_update_visual_animation(delta)
		return

	var dist_to_owner: float = absf(owner_player.global_position.x - global_position.x)
	if dist_to_owner > teleport_distance:
		snap_to_owner()
		return

	if _pickup_cd_timer > 0.0:
		_pickup_cd_timer -= delta

	# Періодичний легкий пошук підходящого луту (тільки якщо предмет реально влазить у 32-слотову сумку!)
	_scan_timer -= delta
	if _scan_timer <= 0.0:
		_scan_timer = 0.18
		if not _is_loot_still_valid(_target_loot):
			_target_loot = _find_nearest_collectable_loot()

	# Якщо герой відбіг надто далеко — кидаємо лут і наздоганяємо господаря
	if dist_to_owner > loot_scan_radius * 1.35:
		_target_loot = null

	if _target_loot != null and _is_loot_still_valid(_target_loot):
		current_state = State.FETCH_LOOT
	else:
		_target_loot = null
		var desired_x: float = _get_follow_anchor_x()
		var dist_to_anchor: float = absf(desired_x - global_position.x)
		if current_state == State.FOLLOW:
			if dist_to_anchor <= 14.0:
				current_state = State.IDLE
		elif dist_to_anchor > 36.0:
			current_state = State.FOLLOW
		else:
			current_state = State.IDLE

	match current_state:
		State.IDLE:
			velocity.x = move_toward(velocity.x, 0.0, 1100.0 * delta)
		State.FOLLOW:
			var target_x: float = _get_follow_anchor_x()
			var diff_x: float = target_x - global_position.x
			var owner_mounted: bool = owner_player.is_mounted()
			var base_follow: float = follow_speed * (1.65 if owner_mounted else 1.0)
			var base_sprint: float = sprint_speed * (1.45 if owner_mounted else 1.0)
			var move_spd: float = base_sprint if absf(diff_x) > 200.0 else base_follow
			velocity.x = move_toward(velocity.x, signf(diff_x) * move_spd, 1800.0 * delta)
		State.FETCH_LOOT:
			var loot_x: float = _target_loot.global_position.x
			var diff_x: float = loot_x - global_position.x
			if absf(diff_x) <= pickup_reach:
				velocity.x = 0.0
				if _pickup_cd_timer <= 0.0:
					var picked: bool = _target_loot.collect_by(owner_player)
					_pickup_cd_timer = pickup_cooldown
					if picked:
						_play_pickup_hop()
					_target_loot = null
					_scan_timer = 0.06
			else:
				velocity.x = move_toward(velocity.x, signf(diff_x) * sprint_speed, 1600.0 * delta)

	move_and_slide()
	_update_visual_animation(delta)

	# Легкий пил з-під лап під час бігу по Y = 0
	if is_on_floor() and absf(velocity.x) > 120.0:
		_dust_timer -= delta
		if _dust_timer <= 0.0:
			_dust_timer = 0.28
			if get_tree() != null and get_tree().current_scene != null:
				CombatVFX.spawn_footstep_dust(get_tree().current_scene, global_position, signf(velocity.x))
	else:
		_dust_timer = 0.08

func _get_follow_anchor_x() -> float:
	if owner_player == null or not is_instance_valid(owner_player):
		return global_position.x
	var behind_dir: float = -1.0
	if owner_player.visuals != null and owner_player.visuals.scale.x < 0.0:
		behind_dir = 1.0
	return maxf(48.0, owner_player.global_position.x + behind_dir * follow_offset_x)

func _is_loot_still_valid(loot: LootBag) -> bool:
	if loot == null or not is_instance_valid(loot) or not loot.can_be_collected():
		return false
	if owner_player == null or not is_instance_valid(owner_player):
		return false
	# Ключова перевірка ліміту сумки: якщо предмет не влазить у 32 слоти — пет його НЕ чіпає і не спамить
	if loot.item_data == null or owner_player.get_addable_quantity(loot.item_data) <= 0:
		return false
	if absf(loot.global_position.x - owner_player.global_position.x) > loot_scan_radius * 1.25:
		return false
	return true

func _find_nearest_collectable_loot() -> LootBag:
	if owner_player == null or not is_instance_valid(owner_player) or get_tree() == null:
		return null
	var best_loot: LootBag = null
	var best_dist: float = loot_scan_radius
	for node: Node in get_tree().get_nodes_in_group("Loot"):
		if not (node is LootBag):
			continue
		var loot: LootBag = node as LootBag
		if not is_instance_valid(loot) or not loot.can_be_collected():
			continue
		if loot.item_data == null or owner_player.get_addable_quantity(loot.item_data) <= 0:
			continue
		var dist_from_owner: float = absf(loot.global_position.x - owner_player.global_position.x)
		if dist_from_owner > loot_scan_radius:
			continue
		var dist_from_pet: float = absf(loot.global_position.x - global_position.x)
		if dist_from_pet < best_dist:
			best_dist = dist_from_pet
			best_loot = loot
	return best_loot

func _update_visual_animation(delta: float) -> void:
	if _visuals == null or _body_root == null:
		return
	var speed_x: float = absf(velocity.x)
	if speed_x > 12.0:
		_facing_dir = signf(velocity.x)
	elif owner_player != null and is_instance_valid(owner_player):
		var dx: float = owner_player.global_position.x - global_position.x
		if absf(dx) > 26.0:
			_facing_dir = signf(dx)
	_visuals.scale.x = absf(_visuals.scale.x) * _facing_dir

	if speed_x > 20.0:
		_anim_phase += delta * clampf(speed_x / 22.0, 8.0, 18.0)
		var hop: float = absf(sin(_anim_phase)) * 6.5
		_body_root.position.y = -hop
		_body_root.rotation = sin(_anim_phase) * 0.08
		_body_root.scale = Vector2(1.0 + sin(_anim_phase * 2.0) * 0.05, 1.0 - sin(_anim_phase * 2.0) * 0.05)
	else:
		_anim_phase += delta * 3.4
		_body_root.position.y = lerpf(_body_root.position.y, 0.0, clampf(delta * 12.0, 0.0, 1.0))
		_body_root.rotation = lerpf(_body_root.rotation, 0.0, clampf(delta * 12.0, 0.0, 1.0))
		var breathe: float = sin(_anim_phase) * 0.03
		_body_root.scale = Vector2(1.0 - breathe, 1.0 + breathe)

	if _tail_node != null:
		var wag_speed: float = 12.0 if speed_x > 20.0 or current_state == State.FETCH_LOOT else 5.0
		_tail_node.rotation = sin(_anim_phase * (wag_speed / 4.0)) * 0.35

func _play_pickup_hop() -> void:
	if _body_root == null:
		return
	var tw: Tween = create_tween()
	tw.tween_property(_body_root, "position:y", -14.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_body_root, "position:y", 0.0, 0.11).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

## Збірка тимчасового охайного візуалу супутника (легко замінити через custom_sprite_texture або в pet_companion.tscn)
func _ensure_structure() -> void:
	if get_node_or_null("CollisionShape2D") == null:
		var col: CollisionShape2D = CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(36.0, 34.0)
		col.shape = rect
		col.position = Vector2(0.0, -17.0)
		add_child(col)

	_visuals = get_node_or_null("Visuals") as Node2D
	if _visuals == null:
		_visuals = Node2D.new()
		_visuals.name = "Visuals"
		add_child(_visuals)

	# М'яка тінь на землі Y = 0
	if _visuals.get_node_or_null("Shadow") == null:
		var sh: Polygon2D = Polygon2D.new()
		sh.name = "Shadow"
		sh.color = Color(0.0, 0.0, 0.0, 0.34)
		sh.polygon = PackedVector2Array([
			Vector2(-20, -2), Vector2(-12, -5), Vector2(12, -5), Vector2(20, -2),
			Vector2(14, 2), Vector2(-14, 2)
		])
		_visuals.add_child(sh)

	_body_root = _visuals.get_node_or_null("BodyRoot") as Node2D
	if _body_root == null:
		_body_root = Node2D.new()
		_body_root.name = "BodyRoot"
		_visuals.add_child(_body_root)

	if custom_sprite_texture != null:
		var sp: Sprite2D = Sprite2D.new()
		sp.name = "CustomSprite"
		sp.texture = custom_sprite_texture
		sp.position = Vector2(0.0, -24.0)
		_body_root.add_child(sp)
	elif _body_root.get_child_count() == 0:
		_build_placeholder_hound(_body_root)

	_name_label = get_node_or_null("NameLabel") as Label
	if _name_label == null:
		_name_label = Label.new()
		_name_label.name = "NameLabel"
		add_child(_name_label)
	UIPalette.style_world_label(_name_label, UIPalette.GOLD_BRIGHT, scale)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.offset_left = -70.0
	_name_label.offset_right = 70.0
	_name_label.offset_top = -74.0
	_name_label.offset_bottom = -52.0
	_name_label.text = LocalizationManager.t("PET_DEFAULT_NAME")

func _build_placeholder_hound(parent: Node2D) -> void:
	var ink_col: Color = Color("#1E1510")
	var fur_main: Color = Color("#C9945A")
	var fur_light: Color = Color("#E8C89B")
	var fur_dark: Color = Color("#8C5D34")
	var scarf_col: Color = Color("#A83228")

	# Хвостик (рухомий!)
	_tail_node = Node2D.new()
	_tail_node.name = "Tail"
	_tail_node.position = Vector2(-18.0, -24.0)
	parent.add_child(_tail_node)
	_add_outlined_poly(_tail_node, PackedVector2Array([
		Vector2(0, 2), Vector2(-12, -10), Vector2(-9, -15), Vector2(3, -3)
	]), fur_dark, ink_col, 2.2)

	# Дальні лапи
	_add_outlined_poly(parent, PackedVector2Array([
		Vector2(-12, -14), Vector2(-6, -14), Vector2(-6, 0), Vector2(-12, 0)
	]), fur_dark, ink_col, 2.0)
	_add_outlined_poly(parent, PackedVector2Array([
		Vector2(7, -14), Vector2(13, -14), Vector2(13, 0), Vector2(7, 0)
	]), fur_dark, ink_col, 2.0)

	# Тулуб
	_add_outlined_poly(parent, PackedVector2Array([
		Vector2(-19, -24), Vector2(-12, -31), Vector2(12, -31), Vector2(18, -23),
		Vector2(16, -12), Vector2(-16, -12)
	]), fur_main, ink_col, 2.6)

	# Світле черевце / груди
	var chest: Polygon2D = Polygon2D.new()
	chest.color = fur_light
	chest.polygon = PackedVector2Array([
		Vector2(6, -25), Vector2(16, -24), Vector2(15, -14), Vector2(5, -14)
	])
	parent.add_child(chest)

	# Червона хустинка-оберіг на шиї
	_add_outlined_poly(parent, PackedVector2Array([
		Vector2(8, -32), Vector2(18, -30), Vector2(16, -23), Vector2(9, -25)
	]), scarf_col, ink_col, 2.0)

	# Ближні лапи
	_add_outlined_poly(parent, PackedVector2Array([
		Vector2(-15, -14), Vector2(-9, -14), Vector2(-9, 0), Vector2(-15, 0)
	]), fur_main, ink_col, 2.2)
	_add_outlined_poly(parent, PackedVector2Array([
		Vector2(10, -14), Vector2(16, -14), Vector2(16, 0), Vector2(10, 0)
	]), fur_main, ink_col, 2.2)

	# Голова (профіль праворуч)
	_add_outlined_poly(parent, PackedVector2Array([
		Vector2(9, -44), Vector2(21, -44), Vector2(28, -38), Vector2(30, -32),
		Vector2(22, -28), Vector2(9, -29), Vector2(7, -37)
	]), fur_main, ink_col, 2.6)

	# Вушко
	_add_outlined_poly(parent, PackedVector2Array([
		Vector2(10, -44), Vector2(15, -53), Vector2(19, -43)
	]), fur_dark, ink_col, 2.2)

	# Око та носик
	var eye: Polygon2D = Polygon2D.new()
	eye.color = ink_col
	eye.polygon = PackedVector2Array([Vector2(19, -39), Vector2(22, -39), Vector2(22, -36), Vector2(19, -36)])
	parent.add_child(eye)
	var nose: Polygon2D = Polygon2D.new()
	nose.color = ink_col
	nose.polygon = PackedVector2Array([Vector2(27, -36), Vector2(31, -36), Vector2(30, -32), Vector2(27, -33)])
	parent.add_child(nose)

func _add_outlined_poly(parent: Node2D, pts: PackedVector2Array, fill_col: Color, outline_col: Color, width: float) -> void:
	var poly: Polygon2D = Polygon2D.new()
	poly.polygon = pts
	poly.color = fill_col
	parent.add_child(poly)

	var line: Line2D = Line2D.new()
	var closed: PackedVector2Array = pts.duplicate()
	closed.append(pts[0])
	line.points = closed
	line.default_color = outline_col
	line.width = width
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	parent.add_child(line)

func _bind_ui_settings() -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		settings.settings_changed.connect(_apply_ui_visibility)
		settings.hud_hidden_changed.connect(_on_hud_hidden_changed)
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)
	_apply_ui_visibility()

func _on_hud_hidden_changed(_hidden: bool) -> void:
	_apply_ui_visibility()

func _apply_ui_visibility() -> void:
	if _name_label == null:
		return
	var settings: GameSettings = GameSettings.get_instance()
	_name_label.visible = settings == null or not settings.hud_hidden

func _on_language_changed(_locale: String) -> void:
	if _name_label != null:
		_name_label.text = LocalizationManager.t("PET_DEFAULT_NAME")
