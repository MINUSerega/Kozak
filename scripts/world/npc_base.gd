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
	RETURNING_TO_POST
}

@export_category("Ідентифікація NPC")
## Унікальний строковий ID із res://data/source/npcs.csv (напр. npc_0001)
@export var npc_id: String = "npc_0001"

@export_category("Розклад та взаємодія")
## Зміщення дверей будинку по осі X відносно точки посту (куди NPC іде спати вночі)
@export var home_offset_x: float = -160.0
## Радіус зони взаємодії з гравцем
@export var interaction_radius: float = 140.0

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
var _name_label: Label = null
var _prompt_label: Label = null
var _interaction_area: Area2D = null
var _night_torch_light: PointLight2D = null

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
	_bind_managers()
	_apply_schedule_for_current_time(true)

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

func _load_from_db() -> void:
	var db: NpcDB = NpcDB.get_instance()
	if db == null or not db.has_npc(npc_id):
		push_warning("NpcBase: Дані для NPC не знайдено у NpcDB -> " + npc_id)
		return

	var info: Dictionary = db.get_npc_info(npc_id)
	display_name = str(info.get("name", "Мешканець"))
	role_title = str(info.get("role", ""))
	greeting_day = str(info.get("greeting_day", "Здоров був!"))
	greeting_night = str(info.get("greeting_night", "Доброї ночі!"))
	buy_multiplier = float(info.get("buy_multiplier", 1.0))
	sell_multiplier = float(info.get("sell_multiplier", 0.5))
	move_speed = float(info.get("move_speed", 85.0))
	patrol_radius = float(info.get("patrol_radius", 70.0))

	var raw_lines: Variant = info.get("talk_lines", [])
	if raw_lines is Array:
		talk_lines.clear()
		for entry: Variant in raw_lines as Array:
			talk_lines.append(str(entry))

	var raw_shop: Variant = info.get("shop_items", [])
	if raw_shop is Array:
		shop_item_ids.clear()
		for item_id_var: Variant in raw_shop as Array:
			shop_item_ids.append(str(item_id_var))

	var mode_str: String = str(info.get("schedule_mode", "SLEEP_AT_NIGHT")).to_upper()
	match mode_str:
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

	# Ім'я та роль над головою NPC
	_name_label = get_node_or_null("NameLabel") as Label
	if _name_label == null:
		_name_label = Label.new()
		_name_label.name = "NameLabel"
		_name_label.position = Vector2(-110.0, -212.0)
		_name_label.custom_minimum_size = Vector2(220.0, 44.0)
		_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name_label.add_theme_font_size_override("font_size", 15)
		_name_label.add_theme_color_override("font_color", Color(0.95, 0.90, 0.62))
		_name_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.05))
		_name_label.add_theme_constant_override("outline_size", 3)
		add_child(_name_label)
	_name_label.text = display_name if role_title.is_empty() else ("%s\n[%s]" % [display_name, role_title])

	# Підказка взаємодії [E]
	_prompt_label = get_node_or_null("PromptLabel") as Label
	if _prompt_label == null:
		_prompt_label = Label.new()
		_prompt_label.name = "PromptLabel"
		_prompt_label.position = Vector2(-110.0, -242.0)
		_prompt_label.custom_minimum_size = Vector2(220.0, 28.0)
		_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_prompt_label.add_theme_font_size_override("font_size", 16)
		_prompt_label.add_theme_color_override("font_color", Color(0.50, 1.0, 0.60))
		_prompt_label.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.04))
		_prompt_label.add_theme_constant_override("outline_size", 4)
		add_child(_prompt_label)
	_prompt_label.text = "[E] Поговорити"
	_prompt_label.hide()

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

	# Смолоскип / ліхтар для нічного патрульного NPC
	if schedule_mode == ScheduleMode.PATROL_AT_NIGHT:
		_night_torch_light = get_node_or_null("NightTorchLight") as PointLight2D
		if _night_torch_light == null:
			_night_torch_light = PointLight2D.new()
			_night_torch_light.name = "NightTorchLight"
			_night_torch_light.position = Vector2(0.0, -110.0)
			_night_torch_light.color = Color(1.0, 0.78, 0.42)
			_night_torch_light.energy = 1.1
			_night_torch_light.texture_scale = 2.6
			var grad: Gradient = Gradient.new()
			grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
			grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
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
	_apply_ui_visibility()

func _physics_process(delta: float) -> void:
	if current_state == NpcState.SLEEPING:
		velocity = Vector2.ZERO
		return

	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0.0

	if is_in_dialogue:
		velocity.x = 0.0
		if _player_in_range != null and is_instance_valid(_player_in_range):
			_face_toward(_player_in_range.global_position.x)
		move_and_slide()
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
			if absf(dist_post) <= 12.0:
				velocity.x = 0.0
				current_state = NpcState.IDLE
				_state_timer = randf_range(1.5, 3.5)
			else:
				velocity.x = signf(dist_post) * move_speed
				_face_toward(post_position_x)

	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	if current_state == NpcState.SLEEPING or is_in_dialogue:
		return
	if _player_in_range == null or not is_instance_valid(_player_in_range) or _player_in_range.is_dead:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return

	if event.is_action_pressed("interact"):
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

## Повертає привітання залежно від поточного часу доби
func get_current_greeting() -> String:
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null and tm.is_night():
		return greeting_night
	return greeting_day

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
	elif schedule_mode == ScheduleMode.PATROL_AT_NIGHT and _night_torch_light != null:
		_night_torch_light.enabled = is_night_now

func _apply_schedule_for_current_time(instant: bool) -> void:
	var tm: TimeManager = TimeManager.get_instance()
	var night_now: bool = tm != null and tm.is_night()

	if _night_torch_light != null:
		_night_torch_light.enabled = (schedule_mode == ScheduleMode.PATROL_AT_NIGHT and night_now)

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
