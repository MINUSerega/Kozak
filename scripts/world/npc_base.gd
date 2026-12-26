extends CharacterBody2D
class_name NpcBase

## Сигнал початку взаємодії гравця з NPC (клавіша E / кнопка ДІЯ / геймпад A)
signal npc_interacted(npc: NpcBase)

enum ScheduleMode {
	SLEEP_AT_NIGHT,
	PATROL_AT_NIGHT,
	ALWAYS_ACTIVE
}

enum NpcState {
	IDLE,
	STROLL,
	GOING_HOME,
	SLEEPING,
	RETURNING_TO_POST,
	PURSUING_ENEMY
}

enum QuestMarkerState {
	NONE,
	AVAILABLE,        # Золотий ! — новий квест (плавно гойдається)
	IN_PROGRESS,      # Срібний ? — квест у процесі (нерухомий)
	READY_TO_TURN_IN  # Золотий ? + м'яке золоте сяйво (плавно гойдається)
}

## Тестовий пресет вимкнено — маркери ! та ? тепер керуються живою системою квестів (QuestComponent)
const ENABLE_QUEST_MARKER_TEST_PREVIEW: bool = false
const TEX_QUEST_AVAILABLE_PATH: String = "res://ui/sprites/icons/icon_quest_available.png"
const TEX_QUEST_PROGRESS_PATH: String = "res://ui/sprites/icons/icon_quest_progress.png"
const TEX_QUEST_TURNIN_PATH: String = "res://ui/sprites/icons/icon_quest_turnin.png"

static var _cached_quest_tex: Dictionary = {}
static var _cached_quest_glow_tex: GradientTexture2D = null

@export_category("Ідентифікація NPC")
## Унікальний строковий ID із res://data/source/npcs.csv (напр. npc_0001)
@export var npc_id: String = "npc_0001"
## Поточний стан квестового маркера над головою NPC (у майбутньому керується QuestManager)
@export var quest_marker_state: QuestMarkerState = QuestMarkerState.NONE:
	set(value):
		quest_marker_state = value
		_refresh_quest_marker_visual()
## Базова висота квест-маркера над точкою ніг NPC (Y = 0)
@export var quest_marker_y_offset: float = -238.0

@export_category("Розклад та взаємодія")
## Зміщення дверей будинку по осі X відносно точки посту (куди NPC іде спати вночі)
@export var home_offset_x: float = -160.0
## Радіус зони взаємодії з гравцем
@export var interaction_radius: float = 140.0

@export_category("Охорона периметра (для Вартових)")
## Периметр навколо поста, у межах якого вартовий виходить назустріч ворогу
@export var guard_detect_radius: float = 340.0
## Максимальна відстань від поста, далі якої вартовий негайно припиняє переслідування й повертається
@export var guard_leash_distance: float = 420.0
## Дистанція миттєвого смертельного удару вартового по мобу
@export var guard_attack_range: float = 86.0
## Множник швидкості бігу вартового під час перехоплення ворога
@export var guard_chase_speed_mult: float = 1.9

# Дані, завантажені з NpcDB
var display_name: String = "Селянин"
var role_title: String = "Мешканець"
var schedule_mode: ScheduleMode = ScheduleMode.SLEEP_AT_NIGHT
var greeting_day: String = "Здоров був, козаче!"
var greeting_night: String = "Доброї ночі!"
var talk_lines: Array[String] = []
var shop_item_ids: Array[String] = []
var buy_multiplier: float = 1.0
var sell_multiplier: float = 0.5
var move_speed: float = 85.0
var patrol_radius: float = 70.0

# Стан поведінки
var current_state: NpcState = NpcState.IDLE
var post_position_x: float = 0.0
var home_position_x: float = 0.0
var gravity: float = 980.0
var is_in_dialogue: bool = false

var _player_in_range: Player = null
var _state_timer: float = 2.0
var _target_x: float = 0.0

var _visual_root: Node2D = null
var _anim_player: AnimationPlayer = null
var _staff_light: PointLight2D = null
var _name_label: Label = null
var _prompt_label: Label = null
var _quest_marker_root: Node2D = null
var _quest_marker_glow: Sprite2D = null
var _quest_marker_sprite: Sprite2D = null
var _quest_bob_phase: float = 0.0
var _quest_current_base_y: float = -238.0
var _interaction_area: Area2D = null
var _night_torch_light: PointLight2D = null
var _guard_lantern_flame: Polygon2D = null
var _guard_target: Enemy = null
var _guard_scan_timer: float = 0.0
var _guard_attack_cooldown: float = 0.0
var _torch_flicker_seed: float = 0.0

func _ready() -> void:
	add_to_group("NPC")
	# NPC стоять на землі (Layer 1), але не блокують фізично гравця при проходженні повз
	collision_layer = 0
	collision_mask = 1

	gravity = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))
	post_position_x = global_position.x
	home_position_x = post_position_x + home_offset_x

	_load_from_db()
	_ensure_structure()
	_apply_test_quest_marker_preview()
	_bind_managers()
	_apply_schedule_for_current_time(true)
	call_deferred("_sync_quest_marker_with_player")

func _exit_tree() -> void:
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		if tm.day_started.is_connected(_on_day_started):
			tm.day_started.disconnect(_on_day_started)
		if tm.night_started.is_connected(_on_night_started):
			tm.night_started.disconnect(_on_night_started)
		if tm.time_updated.is_connected(_on_time_updated):
			tm.time_updated.disconnect(_on_time_updated)

	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		if settings.settings_changed.is_connected(_apply_ui_visibility):
			settings.settings_changed.disconnect(_apply_ui_visibility)
		if settings.hud_hidden_changed.is_connected(_on_hud_hidden_changed):
			settings.hud_hidden_changed.disconnect(_on_hud_hidden_changed)

	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _load_from_db() -> void:
	var db: NpcDB = GameDB.npcs
	if db == null or not db.has_npc(npc_id):
		push_warning("NpcBase: Дані для NPC не знайдено у NpcDB -> " + npc_id)
		return

	var info: NpcData = db.get_npc(npc_id)
	if info == null:
		return

	display_name = info.npc_name if not info.npc_name.is_empty() else "Мешканець"
	role_title = info.role
	greeting_day = info.greeting_day if not info.greeting_day.is_empty() else "Здоров був!"
	greeting_night = info.greeting_night if not info.greeting_night.is_empty() else "Доброї ночі!"
	buy_multiplier = info.buy_multiplier
	sell_multiplier = info.sell_multiplier
	move_speed = info.move_speed
	patrol_radius = info.patrol_radius
	talk_lines = info.talk_lines.duplicate()
	shop_item_ids = info.shop_items.duplicate()

	match info.schedule_mode:
		"PATROL_AT_NIGHT":
			schedule_mode = ScheduleMode.PATROL_AT_NIGHT
		"ALWAYS_ACTIVE":
			schedule_mode = ScheduleMode.ALWAYS_ACTIVE
		_:
			schedule_mode = ScheduleMode.SLEEP_AT_NIGHT

## Створює базові вузли колізії, зони взаємодії та прототипний візуал, якщо сцена ще не зібрана в редакторі
func _ensure_structure() -> void:
	if get_node_or_null("CollisionShape2D") == null:
		var col: CollisionShape2D = CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(44.0, 140.0)
		col.shape = rect
		col.position = Vector2(0.0, -70.0)
		add_child(col)

	_visual_root = get_node_or_null("Visuals") as Node2D
	if _visual_root == null:
		_visual_root = get_node_or_null("Sprite2D") as Node2D
	if _visual_root == null:
		_visual_root = _build_placeholder_visual()
		add_child(_visual_root)
	else:
		# Якщо в шаблоні .tscn лишився лише редакторний маркер без фінального арту — підставляємо силует за роллю NPC
		var editor_marker: Node = _visual_root.get_node_or_null("EditorPlaceholder")
		if _visual_root.get_child_count() == 0 or (_visual_root.get_child_count() == 1 and editor_marker != null):
			if editor_marker != null:
				editor_marker.queue_free()
			_populate_placeholder_visual(_visual_root)

	_anim_player = get_node_or_null("AnimationPlayer") as AnimationPlayer
	_staff_light = find_child("StaffGlowLight", true, false) as PointLight2D
	if _anim_player != null and _anim_player.has_animation("idle"):
		_anim_player.play("idle")

	# Ім'я та роль над головою NPC (єдиний зафіксований стиль із UIPalette)
	_name_label = get_node_or_null("NameLabel") as Label
	if _name_label == null:
		_name_label = Label.new()
		_name_label.name = "NameLabel"
		_name_label.position = Vector2(-110.0, -212.0)
		_name_label.custom_minimum_size = Vector2(220.0, 44.0)
		add_child(_name_label)
	UIPalette.style_world_label(_name_label, UIPalette.WORLD_NPC_NAME, scale)
	_name_label.text = _format_overhead_name()

	# Підказка взаємодії [E]
	_prompt_label = get_node_or_null("PromptLabel") as Label
	if _prompt_label == null:
		_prompt_label = Label.new()
		_prompt_label.name = "PromptLabel"
		_prompt_label.position = Vector2(-110.0, -242.0)
		_prompt_label.custom_minimum_size = Vector2(220.0, 28.0)
		add_child(_prompt_label)
	UIPalette.style_world_label(_prompt_label, Color(0.55, 0.96, 0.62), scale, 15)
	_prompt_label.text = LocalizationManager.t("NPC_PROMPT_TALK")
	_prompt_label.hide()

	# Квестовий маркер над головою (! / ?) із м'яким золотим сяйвом позаду
	_ensure_quest_marker_nodes()

	# Зона виявлення гравця для взаємодії
	_interaction_area = get_node_or_null("InteractionArea") as Area2D
	if _interaction_area == null:
		_interaction_area = Area2D.new()
		_interaction_area.name = "InteractionArea"
		_interaction_area.collision_layer = 0
		_interaction_area.collision_mask = 2 # Layer 2 = Player
		var area_col: CollisionShape2D = CollisionShape2D.new()
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = interaction_radius
		area_col.shape = circle
		area_col.position = Vector2(0.0, -70.0)
		_interaction_area.add_child(area_col)
		add_child(_interaction_area)

	if not _interaction_area.body_entered.is_connected(_on_body_entered):
		_interaction_area.body_entered.connect(_on_body_entered)
	if not _interaction_area.body_exited.is_connected(_on_body_exited):
		_interaction_area.body_exited.connect(_on_body_exited)

	# Смолоскип / ліхтар для нічного патрульного NPC (режим MIX — ніколи не пересвічує при зближенні з іншими ліхтарями)
	if schedule_mode == ScheduleMode.PATROL_AT_NIGHT:
		_torch_flicker_seed = randf() * 100.0
		_night_torch_light = get_node_or_null("NightTorchLight") as PointLight2D
		if _night_torch_light == null:
			_night_torch_light = PointLight2D.new()
			_night_torch_light.name = "NightTorchLight"
			_night_torch_light.position = Vector2(28.0, -96.0)
			_night_torch_light.color = Color(1.0, 0.80, 0.48, 0.84)
			_night_torch_light.energy = 1.0
			_night_torch_light.blend_mode = Light2D.BLEND_MODE_MIX
			_night_torch_light.range_layer_min = 0
			_night_torch_light.range_layer_max = 0
			_night_torch_light.range_z_min = -35
			_night_torch_light.range_z_max = 15
			_night_torch_light.texture_scale = 2.25
			const SOFT_TORCH_PATH: String = "res://assets/lighting/light_torch_soft.svg"
			if ResourceLoader.exists(SOFT_TORCH_PATH):
				_night_torch_light.texture = load(SOFT_TORCH_PATH) as Texture2D
			else:
				var grad: Gradient = Gradient.new()
				grad.set_color(0, Color(1.0, 1.0, 1.0, 0.95))
				grad.add_point(0.35, Color(1.0, 1.0, 1.0, 0.35))
				grad.set_color(2, Color(1.0, 1.0, 1.0, 0.0))
				var grad_tex: GradientTexture2D = GradientTexture2D.new()
				grad_tex.gradient = grad
				grad_tex.fill = GradientTexture2D.FILL_RADIAL
				grad_tex.fill_from = Vector2(0.5, 0.5)
				grad_tex.fill_to = Vector2(0.5, 0.0)
				grad_tex.width = 256
				grad_tex.height = 256
				_night_torch_light.texture = grad_tex
			_night_torch_light.enabled = false
			add_child(_night_torch_light)

## Стилізований силует-прототип NPC (використовується, поки в редакторі не призначено власний Skeleton2D/Sprite2D)
func _build_placeholder_visual() -> Node2D:
	var root: Node2D = Node2D.new()
	root.name = "Visuals"
	_populate_placeholder_visual(root)
	return root

func _populate_placeholder_visual(root: Node2D) -> void:
	var cloak_color: Color = Color(0.22, 0.45, 0.68)
	if role_title == "Вартовий":
		cloak_color = Color(0.62, 0.18, 0.18)
	elif role_title == "Коваль":
		cloak_color = Color(0.42, 0.30, 0.22)

	# Чоботи / ноги (контакт із землею на Y = 0)
	var legs: Polygon2D = Polygon2D.new()
	legs.polygon = PackedVector2Array([
		Vector2(-16, -45), Vector2(16, -45), Vector2(18, 0), Vector2(-18, 0)
	])
	legs.color = Color(0.18, 0.14, 0.12)
	root.add_child(legs)

	# Жупан / тулуб
	var torso: Polygon2D = Polygon2D.new()
	torso.polygon = PackedVector2Array([
		Vector2(-24, -122), Vector2(24, -122), Vector2(28, -42), Vector2(-28, -42)
	])
	torso.color = cloak_color
	root.add_child(torso)

	# Пояс
	var belt: Polygon2D = Polygon2D.new()
	belt.polygon = PackedVector2Array([
		Vector2(-26, -78), Vector2(26, -78), Vector2(27, -66), Vector2(-27, -66)
	])
	belt.color = Color(0.86, 0.68, 0.24)
	root.add_child(belt)

	# Голова
	var head: Polygon2D = Polygon2D.new()
	head.polygon = PackedVector2Array([
		Vector2(-16, -156), Vector2(16, -156), Vector2(16, -122), Vector2(-16, -122)
	])
	head.color = Color(0.92, 0.77, 0.63)
	root.add_child(head)

	# Козацька шапка
	var hat: Polygon2D = Polygon2D.new()
	hat.polygon = PackedVector2Array([
		Vector2(-20, -152), Vector2(20, -152), Vector2(14, -172), Vector2(-18, -168)
	])
	hat.color = Color(0.16, 0.15, 0.17)
	root.add_child(hat)

	# Ручний ліхтар вартового (візуальний корпус + тепле полум'я вночі)
	if is_guard():
		var lantern_pole: Polygon2D = Polygon2D.new()
		lantern_pole.polygon = PackedVector2Array([
			Vector2(20, -112), Vector2(24, -112), Vector2(24, -76), Vector2(20, -76)
		])
		lantern_pole.color = Color(0.28, 0.20, 0.13)
		root.add_child(lantern_pole)

		var lantern_frame: Polygon2D = Polygon2D.new()
		lantern_frame.polygon = PackedVector2Array([
			Vector2(18, -108), Vector2(36, -108), Vector2(34, -88), Vector2(20, -88)
		])
		lantern_frame.color = Color(0.12, 0.11, 0.13)
		root.add_child(lantern_frame)

		_guard_lantern_flame = Polygon2D.new()
		_guard_lantern_flame.polygon = PackedVector2Array([
			Vector2(21, -105), Vector2(33, -105), Vector2(31, -91), Vector2(23, -91)
		])
		_guard_lantern_flame.color = Color(1.0, 0.86, 0.44)
		var unshaded_mat: CanvasItemMaterial = CanvasItemMaterial.new()
		unshaded_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_guard_lantern_flame.material = unshaded_mat
		_guard_lantern_flame.visible = false
		root.add_child(_guard_lantern_flame)

func _bind_managers() -> void:
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		tm.day_started.connect(_on_day_started)
		tm.night_started.connect(_on_night_started)
		tm.time_updated.connect(_on_time_updated)

	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		settings.settings_changed.connect(_apply_ui_visibility)
		settings.hud_hidden_changed.connect(_on_hud_hidden_changed)
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)
	_apply_ui_visibility()

func _on_language_changed(_locale: String) -> void:
	if _name_label != null:
		_name_label.text = _format_overhead_name()
	if _prompt_label != null:
		_prompt_label.text = LocalizationManager.t("NPC_PROMPT_TALK")

func _format_overhead_name() -> String:
	var loc_name: String = get_localized_name()
	var loc_role: String = get_localized_role()
	return loc_name if loc_role.is_empty() else ("%s\n[%s]" % [loc_name, loc_role])

## Локалізоване ім'я NPC
func get_localized_name() -> String:
	return LocalizationManager.npc_name(npc_id, display_name)

## Локалізована роль NPC (логіка is_guard / is_blacksmith працює по id та базовій ролі, не по перекладу)
func get_localized_role() -> String:
	return LocalizationManager.npc_role(npc_id, role_title)

## Локалізована репліка діалогу за індексом
func get_localized_talk_line(index: int) -> String:
	var fallback: String = talk_lines[index] if index >= 0 and index < talk_lines.size() else ""
	return LocalizationManager.npc_talk_line(npc_id, index, fallback)

func _physics_process(delta: float) -> void:
	if current_state == NpcState.SLEEPING:
		velocity = Vector2.ZERO
		return

	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0.0

	if _guard_attack_cooldown > 0.0:
		_guard_attack_cooldown -= delta

	# Живе мерехтіння ручного ліхтаря вартового вночі
	if _night_torch_light != null and _night_torch_light.enabled:
		_torch_flicker_seed += delta * 6.0
		var wave: float = sin(_torch_flicker_seed) * 0.6 + sin(_torch_flicker_seed * 2.2) * 0.4
		_night_torch_light.color.a = clampf(0.84 + wave * 0.04, 0.72, 0.92)
		_night_torch_light.texture_scale = 2.25 * (1.0 + wave * 0.025)
		if _visual_root != null:
			_night_torch_light.position.x = 28.0 if _visual_root.scale.x >= 0.0 else -28.0

	# М'яке смарагдове мерехтіння кристала на посоху мольфара (активне вночі, без пересвіту)
	if _staff_light != null and _staff_light.enabled:
		_torch_flicker_seed += delta * 2.4
		var pulse: float = sin(_torch_flicker_seed) * 0.5 + 0.5
		_staff_light.color.a = lerpf(0.62, 0.82, pulse)
		_staff_light.texture_scale = lerpf(2.35, 2.75, pulse)

	# Пріоритетна бойова логіка вартового хутора: миттєвий захист від мобів у периметрі + жорстке повернення на пост
	if is_guard():
		_update_guard_defense(delta)

	if is_in_dialogue and current_state != NpcState.PURSUING_ENEMY:
		velocity.x = 0.0
		if _player_in_range != null and is_instance_valid(_player_in_range):
			_face_toward(_player_in_range.global_position.x)
		move_and_slide()
		_update_skeleton_animation()
		_update_quest_marker_animation(delta)
		return

	match current_state:
		NpcState.IDLE:
			velocity.x = 0.0
			_state_timer -= delta
			if _state_timer <= 0.0:
				_pick_stroll_target()
				current_state = NpcState.STROLL

		NpcState.STROLL:
			var dist_to_target: float = _target_x - global_position.x
			if absf(dist_to_target) <= 8.0:
				velocity.x = 0.0
				current_state = NpcState.IDLE
				_state_timer = randf_range(2.5, 5.5)
			else:
				velocity.x = signf(dist_to_target) * (move_speed * 0.65)
				_face_toward(_target_x)

		NpcState.GOING_HOME:
			var dist_home: float = home_position_x - global_position.x
			if absf(dist_home) <= 12.0:
				velocity.x = 0.0
				_enter_sleep_state()
			else:
				velocity.x = signf(dist_home) * move_speed
				_face_toward(home_position_x)

		NpcState.RETURNING_TO_POST:
			var dist_post: float = post_position_x - global_position.x
			if absf(dist_post) <= 14.0:
				velocity.x = 0.0
				current_state = NpcState.IDLE
				_state_timer = randf_range(1.2, 2.8)
			else:
				var return_speed: float = move_speed * (1.45 if is_guard() else 1.0)
				velocity.x = signf(dist_post) * return_speed
				_face_toward(post_position_x)

		NpcState.PURSUING_ENEMY:
			if not _is_valid_guard_target(_guard_target):
				_guard_target = null
				current_state = NpcState.RETURNING_TO_POST
			else:
				var dist_from_post: float = absf(global_position.x - post_position_x)
				var enemy_from_post: float = absf(_guard_target.global_position.x - post_position_x)
				# Якщо ворог намагається відвести вартового за межі дозволеної дистанції — негайне повернення
				if dist_from_post > guard_leash_distance or enemy_from_post > guard_leash_distance:
					_guard_target = null
					current_state = NpcState.RETURNING_TO_POST
				else:
					var dx: float = _guard_target.global_position.x - global_position.x
					_face_toward(_guard_target.global_position.x)
					if absf(dx) <= guard_attack_range:
						velocity.x = 0.0
						if _guard_attack_cooldown <= 0.0:
							_perform_guard_oneshot(_guard_target)
					else:
						velocity.x = signf(dx) * (move_speed * guard_chase_speed_mult)

	move_and_slide()
	_update_skeleton_animation()
	_update_quest_marker_animation(delta)

## Керування скелетною анімацією (idle / walk), якщо в сцені NPC налаштований AnimationPlayer + Skeleton2D
func _update_skeleton_animation() -> void:
	if _anim_player == null:
		return
	if absf(velocity.x) > 4.0:
		if _anim_player.has_animation("walk"):
			if _anim_player.current_animation != "walk":
				_anim_player.play("walk")
			_anim_player.speed_scale = clampf(absf(velocity.x) / 72.0, 0.55, 1.8)
	else:
		if _anim_player.has_animation("idle"):
			if _anim_player.current_animation != "idle":
				_anim_player.play("idle")
			_anim_player.speed_scale = 1.0

## Чи є цей NPC вартовим, який охороняє хутір від ворогів
func is_guard() -> bool:
	return role_title == "Вартовий" or schedule_mode == ScheduleMode.PATROL_AT_NIGHT

func _is_valid_guard_target(enemy: Enemy) -> bool:
	return enemy != null and is_instance_valid(enemy) and not enemy.is_dead

## Періодичний пошук мобів у периметрі поста (кожні 0.15с, без навантаження щокадру)
func _update_guard_defense(delta: float) -> void:
	# Якщо вартовий вже за межами повідця — повертається на пост і не агриться далеко від хутора
	if absf(global_position.x - post_position_x) > guard_leash_distance:
		_guard_target = null
		if current_state != NpcState.RETURNING_TO_POST:
			current_state = NpcState.RETURNING_TO_POST
		return

	_guard_scan_timer -= delta
	if _guard_scan_timer > 0.0:
		return
	_guard_scan_timer = 0.15

	var best_enemy: Enemy = null
	var best_dist: float = INF
	var enemies: Array[Node] = get_tree().get_nodes_in_group("Enemy")
	for node: Node in enemies:
		if not (node is Enemy):
			continue
		var enm: Enemy = node as Enemy
		if not _is_valid_guard_target(enm):
			continue
		var dist_to_guard: float = absf(enm.global_position.x - global_position.x)
		var dist_to_post: float = absf(enm.global_position.x - post_position_x)
		# Ворог поруч із вартовим або зайшов у периметр поста (але в межах повідця)
		var inside_perimeter: bool = (dist_to_post <= guard_detect_radius) or (dist_to_guard <= guard_attack_range * 1.5 and dist_to_post <= guard_leash_distance)
		if inside_perimeter and dist_to_guard < best_dist:
			best_dist = dist_to_guard
			best_enemy = enm

	if best_enemy != null:
		_guard_target = best_enemy
		if best_dist <= guard_attack_range and _guard_attack_cooldown <= 0.0:
			_face_toward(best_enemy.global_position.x)
			_perform_guard_oneshot(best_enemy)
		elif current_state != NpcState.PURSUING_ENEMY:
			if is_in_dialogue:
				var ui_node: Node = get_tree().get_first_node_in_group("GameUI")
				if ui_node != null and ui_node.has_method("close_npc_windows"):
					ui_node.call("close_npc_windows")
				is_in_dialogue = false
			current_state = NpcState.PURSUING_ENEMY
	elif current_state == NpcState.PURSUING_ENEMY:
		_guard_target = null
		current_state = NpcState.RETURNING_TO_POST

## Миттєвий смертельний удар вартового по ворогу, що зайшов у безпечну зону
func _perform_guard_oneshot(enemy: Enemy) -> void:
	if not _is_valid_guard_target(enemy):
		return
	_guard_attack_cooldown = 0.45
	var lethal_dmg: DamageData = DamageData.new(999999.0, self, GameEnums.DamageType.PHYSICAL)
	lethal_dmg.is_critical = true
	enemy.take_damage(lethal_dmg)
	_guard_target = null
	current_state = NpcState.RETURNING_TO_POST

	# Короткий візуальний ривок удару на корпусі вартового
	if _visual_root != null and is_instance_valid(_visual_root):
		var lunge_dir: float = 1.0 if _visual_root.scale.x >= 0.0 else -1.0
		var tween: Tween = create_tween()
		tween.tween_property(_visual_root, "position:x", lunge_dir * 16.0, 0.08)
		tween.tween_property(_visual_root, "position:x", 0.0, 0.14)

func _unhandled_input(event: InputEvent) -> void:
	if current_state == NpcState.SLEEPING or is_in_dialogue:
		return
	if _player_in_range == null or not is_instance_valid(_player_in_range) or _player_in_range.is_dead:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return

	if event.is_action_pressed("interact"):
		if _player_in_range.is_busy_with_action():
			return
		_start_interaction()
		get_viewport().set_input_as_handled()

func _start_interaction() -> void:
	is_in_dialogue = true
	if _prompt_label != null:
		_prompt_label.hide()
	npc_interacted.emit(self)

	var ui_node: Node = get_tree().get_first_node_in_group("GameUI")
	if ui_node != null and ui_node.has_method("open_npc_dialogue"):
		ui_node.call("open_npc_dialogue", self)

## Завершення діалогу / торгівлі з цим NPC
func end_interaction() -> void:
	is_in_dialogue = false
	_refresh_prompt_visibility()

## Чи має цей NPC товари для торгівлі
func is_merchant() -> bool:
	return not shop_item_ids.is_empty()

## Чи відкриває цей NPC кузню (Крафт / Утилізація / Заточка)
func is_blacksmith() -> bool:
	return role_title == "Коваль" or npc_id == "npc_0003"

## Чи відкриває цей NPC алхімічний стіл (Зілля та Еліксири)
func is_alchemist() -> bool:
	return role_title == "Мольфар" or npc_id == "npc_0004"

## Чи відкриває цей NPC кулінарне вогнище (Їжа та напої з бафами)
func is_cook() -> bool:
	return role_title == "Шинкарка" or npc_id == "npc_0005"

## Чи має цей NPC будь-яку ремісничу майстерню (Кузня / Алхімія / Кулінарія)
func has_workshop() -> bool:
	return is_blacksmith() or is_alchemist() or is_cook()

## Повертає локалізоване привітання залежно від поточного часу доби
func get_current_greeting() -> String:
	var tm: TimeManager = TimeManager.get_instance()
	var night_now: bool = tm != null and tm.is_night()
	return LocalizationManager.npc_greeting(npc_id, night_now, greeting_night if night_now else greeting_day)

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_player_in_range = body as Player
		_refresh_prompt_visibility()

func _on_body_exited(body: Node2D) -> void:
	if body == _player_in_range:
		_player_in_range = null
		if _prompt_label != null:
			_prompt_label.hide()
		if is_in_dialogue:
			var ui_node: Node = get_tree().get_first_node_in_group("GameUI")
			if ui_node != null and ui_node.has_method("close_npc_windows"):
				ui_node.call("close_npc_windows")
			is_in_dialogue = false

func _on_day_started(_day: int) -> void:
	_apply_schedule_for_current_time(false)

func _on_night_started(_day: int) -> void:
	_apply_schedule_for_current_time(false)

func _on_time_updated(_hour: float, _day: int) -> void:
	# Підтримуємо миттєві стрибки часу з Адмін-панелі F1 (time 12 / time 22)
	var tm: TimeManager = TimeManager.get_instance()
	if tm == null:
		return
	var is_night_now: bool = tm.is_night()
	if schedule_mode == ScheduleMode.SLEEP_AT_NIGHT:
		if is_night_now and current_state != NpcState.SLEEPING and current_state != NpcState.GOING_HOME:
			_apply_schedule_for_current_time(false)
		elif not is_night_now and (current_state == NpcState.SLEEPING or current_state == NpcState.GOING_HOME):
			_apply_schedule_for_current_time(false)
	elif schedule_mode == ScheduleMode.PATROL_AT_NIGHT:
		if _night_torch_light != null:
			_night_torch_light.enabled = is_night_now
		if _guard_lantern_flame != null:
			_guard_lantern_flame.visible = is_night_now
	if _staff_light != null:
		_staff_light.enabled = is_night_now

func _apply_schedule_for_current_time(instant: bool) -> void:
	var tm: TimeManager = TimeManager.get_instance()
	var night_now: bool = tm != null and tm.is_night()

	if _night_torch_light != null:
		_night_torch_light.enabled = (schedule_mode == ScheduleMode.PATROL_AT_NIGHT and night_now)
	if _guard_lantern_flame != null:
		_guard_lantern_flame.visible = (schedule_mode == ScheduleMode.PATROL_AT_NIGHT and night_now)
	if _staff_light != null:
		_staff_light.enabled = night_now

	if schedule_mode != ScheduleMode.SLEEP_AT_NIGHT:
		visible = true
		if current_state == NpcState.SLEEPING:
			current_state = NpcState.IDLE
		return

	if night_now:
		if instant:
			global_position.x = home_position_x
			_enter_sleep_state()
		elif current_state != NpcState.SLEEPING:
			current_state = NpcState.GOING_HOME
	else:
		if current_state == NpcState.SLEEPING or current_state == NpcState.GOING_HOME:
			visible = true
			if instant:
				global_position.x = post_position_x
				current_state = NpcState.IDLE
			else:
				current_state = NpcState.RETURNING_TO_POST
			_refresh_prompt_visibility()
			_refresh_quest_marker_visual()

func _enter_sleep_state() -> void:
	current_state = NpcState.SLEEPING
	visible = false
	if is_in_dialogue:
		var ui_node: Node = get_tree().get_first_node_in_group("GameUI")
		if ui_node != null and ui_node.has_method("close_npc_windows"):
			ui_node.call("close_npc_windows")
		is_in_dialogue = false
	if _prompt_label != null:
		_prompt_label.hide()
	if _quest_marker_root != null:
		_quest_marker_root.hide()

func _pick_stroll_target() -> void:
	var tm: TimeManager = TimeManager.get_instance()
	var active_radius: float = patrol_radius
	if schedule_mode == ScheduleMode.PATROL_AT_NIGHT and (tm == null or not tm.is_night()):
		active_radius = patrol_radius * 0.35
	_target_x = post_position_x + randf_range(-active_radius, active_radius)

func _face_toward(target_x: float) -> void:
	if _visual_root == null:
		return
	var diff: float = target_x - global_position.x
	if absf(diff) > 2.0:
		var abs_sx: float = absf(_visual_root.scale.x)
		_visual_root.scale.x = abs_sx if diff >= 0.0 else -abs_sx

func _on_hud_hidden_changed(_hidden: bool) -> void:
	_apply_ui_visibility()

func _apply_ui_visibility() -> void:
	var settings: GameSettings = GameSettings.get_instance()
	var hide_all: bool = settings != null and settings.hud_hidden
	if _name_label != null:
		_name_label.visible = not hide_all
	_refresh_prompt_visibility()
	_refresh_quest_marker_visual()

func _refresh_prompt_visibility() -> void:
	if _prompt_label == null:
		return
	var settings: GameSettings = GameSettings.get_instance()
	var hide_all: bool = settings != null and settings.hud_hidden
	var can_show: bool = (
		not hide_all
		and current_state != NpcState.SLEEPING
		and not is_in_dialogue
		and _player_in_range != null
		and is_instance_valid(_player_in_range)
		and not _player_in_range.is_dead
	)
	_prompt_label.visible = can_show

# --- КВЕСТОВИЙ МАРКЕР НАД ГОЛОВОЮ (! / ?) ---
func set_quest_marker_state(new_state: QuestMarkerState) -> void:
	quest_marker_state = new_state
	_refresh_quest_marker_visual()

func _apply_test_quest_marker_preview() -> void:
	if not ENABLE_QUEST_MARKER_TEST_PREVIEW or quest_marker_state != QuestMarkerState.NONE:
		return
	match npc_id:
		"npc_0001":
			quest_marker_state = QuestMarkerState.AVAILABLE
		"npc_0004":
			quest_marker_state = QuestMarkerState.READY_TO_TURN_IN
		"npc_0005":
			quest_marker_state = QuestMarkerState.IN_PROGRESS
		_:
			pass

## Оновлює іконку ! / ? над головою цього NPC за реальним станом квестів гравця
func refresh_quest_marker_from_player(target_player: Player) -> void:
	if ENABLE_QUEST_MARKER_TEST_PREVIEW:
		return
	if target_player == null or not is_instance_valid(target_player) or target_player.quests == null:
		quest_marker_state = QuestMarkerState.NONE
		return
	quest_marker_state = target_player.quests.get_npc_marker_state(npc_id, target_player)

func _sync_quest_marker_with_player() -> void:
	if get_tree() == null:
		return
	var found: Node = get_tree().get_first_node_in_group("Player")
	if found is Player:
		refresh_quest_marker_from_player(found as Player)

func _ensure_quest_marker_nodes() -> void:
	_quest_bob_phase = randf() * TAU
	_quest_current_base_y = quest_marker_y_offset

	var sx: float = maxf(0.05, absf(scale.x))
	var sy: float = maxf(0.05, absf(scale.y))

	_quest_marker_root = get_node_or_null("QuestMarkerRoot") as Node2D
	if _quest_marker_root == null:
		_quest_marker_root = Node2D.new()
		_quest_marker_root.name = "QuestMarkerRoot"
		_quest_marker_root.z_index = 4
		_quest_marker_root.position = Vector2(0.0, quest_marker_y_offset / sy)
		add_child(_quest_marker_root)

	_quest_marker_glow = _quest_marker_root.get_node_or_null("QuestGlow") as Sprite2D
	if _quest_marker_glow == null:
		_quest_marker_glow = Sprite2D.new()
		_quest_marker_glow.name = "QuestGlow"
		_quest_marker_glow.texture = _get_quest_glow_texture()
		_quest_marker_glow.scale = Vector2(0.56 / sx, 0.56 / sy)
		var glow_mat: CanvasItemMaterial = CanvasItemMaterial.new()
		glow_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_quest_marker_glow.material = glow_mat
		_quest_marker_glow.visible = false
		_quest_marker_root.add_child(_quest_marker_glow)

	_quest_marker_sprite = _quest_marker_root.get_node_or_null("QuestIcon") as Sprite2D
	if _quest_marker_sprite == null:
		_quest_marker_sprite = Sprite2D.new()
		_quest_marker_sprite.name = "QuestIcon"
		_quest_marker_sprite.scale = Vector2(0.32 / sx, 0.32 / sy)
		var icon_mat: CanvasItemMaterial = CanvasItemMaterial.new()
		icon_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_quest_marker_sprite.material = icon_mat
		_quest_marker_root.add_child(_quest_marker_sprite)

	_refresh_quest_marker_visual()

func _refresh_quest_marker_visual() -> void:
	if _quest_marker_root == null or _quest_marker_sprite == null:
		return

	var settings: GameSettings = GameSettings.get_instance()
	var hide_all: bool = settings != null and settings.hud_hidden
	var should_show: bool = (
		not hide_all
		and current_state != NpcState.SLEEPING
		and quest_marker_state != QuestMarkerState.NONE
	)
	_quest_marker_root.visible = should_show
	if not should_show:
		return

	match quest_marker_state:
		QuestMarkerState.AVAILABLE:
			_quest_marker_sprite.texture = _get_quest_icon_texture(TEX_QUEST_AVAILABLE_PATH)
			_quest_marker_sprite.modulate = Color(1.08, 1.04, 0.94, 1.0)
			if _quest_marker_glow != null:
				_quest_marker_glow.visible = false
		QuestMarkerState.IN_PROGRESS:
			_quest_marker_sprite.texture = _get_quest_icon_texture(TEX_QUEST_PROGRESS_PATH)
			_quest_marker_sprite.modulate = Color(0.86, 0.88, 0.92, 0.84)
			if _quest_marker_glow != null:
				_quest_marker_glow.visible = false
		QuestMarkerState.READY_TO_TURN_IN:
			_quest_marker_sprite.texture = _get_quest_icon_texture(TEX_QUEST_TURNIN_PATH)
			_quest_marker_sprite.modulate = Color(1.14, 1.06, 0.90, 1.0)
			if _quest_marker_glow != null:
				_quest_marker_glow.visible = true

	var sy: float = maxf(0.05, absf(scale.y))
	_quest_marker_root.position.y = _quest_current_base_y / sy

func _update_quest_marker_animation(delta: float) -> void:
	if _quest_marker_root == null or not _quest_marker_root.visible:
		return

	var sy: float = maxf(0.05, absf(scale.y))
	var sx: float = maxf(0.05, absf(scale.x))
	# Якщо поруч гравець і показується підказка «[E] Поговорити», м'яко підіймаємо маркер вище, щоб не перекривались
	var prompt_shown: bool = _prompt_label != null and _prompt_label.visible
	var target_base_y: float = (quest_marker_y_offset - 26.0) if prompt_shown else quest_marker_y_offset
	_quest_current_base_y = lerpf(_quest_current_base_y, target_base_y, clampf(delta * 10.0, 0.0, 1.0))

	if quest_marker_state == QuestMarkerState.AVAILABLE or quest_marker_state == QuestMarkerState.READY_TO_TURN_IN:
		_quest_bob_phase += delta * 3.2
		var bob_px: float = sin(_quest_bob_phase) * 3.2
		_quest_marker_root.position.y = (_quest_current_base_y + bob_px) / sy

		if quest_marker_state == QuestMarkerState.READY_TO_TURN_IN and _quest_marker_glow != null and _quest_marker_glow.visible:
			var pulse: float = 0.5 + 0.5 * sin(_quest_bob_phase * 0.9)
			var glow_scale: float = lerpf(0.50, 0.62, pulse)
			_quest_marker_glow.scale = Vector2(glow_scale / sx, glow_scale / sy)
			_quest_marker_glow.modulate = Color(1.0, 0.88, 0.48, lerpf(0.55, 0.88, pulse))
	else:
		# Стан IN_PROGRESS — спокійний, нерухомий маркер
		_quest_marker_root.position.y = _quest_current_base_y / sy

static func _get_quest_icon_texture(path: String) -> Texture2D:
	if _cached_quest_tex.has(path):
		return _cached_quest_tex[path] as Texture2D
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path) as Texture2D
		_cached_quest_tex[path] = tex
		return tex
	return null

static func _get_quest_glow_texture() -> GradientTexture2D:
	if _cached_quest_glow_tex != null:
		return _cached_quest_glow_tex
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1.0, 0.90, 0.52, 0.72))
	grad.add_point(0.40, Color(0.95, 0.76, 0.34, 0.28))
	grad.set_color(2, Color(0.90, 0.68, 0.25, 0.0))
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 128
	tex.height = 128
	_cached_quest_glow_tex = tex
	return _cached_quest_glow_tex
