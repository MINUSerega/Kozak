extends CharacterBody2D
class_name Enemy

@export var monster_id: String = "enm_0001" 
@export var loot_bag_scene: PackedScene

@export_category("Позабойова регенерація (MMORPG)")
## Затримка (у секундах) після останнього удару перед початком відновлення ХП
@export var out_of_combat_regen_delay: float = 5.0
## Інтервал між тіками відновлення ХП (у секундах)
@export var regen_tick_interval: float = 2.0
## Частка від максимального ХП, що відновлюється за кожен тік (0.08 = 8% раз на 2 сек)
@export_range(0.01, 0.50, 0.01) var regen_percent_per_tick: float = 0.08

enum State { IDLE, WANDER, CHASE, ATTACK, RETURN }
var current_state: State = State.IDLE

@onready var stats: StatsComponent = $StatsComponent as StatsComponent
@onready var health: HealthComponent = $HealthComponent as HealthComponent
@onready var name_label: Label = $NameLabel as Label
@onready var hp_bar: Range = $HealthBar as Range 
@onready var sprite: Sprite2D = $Sprite2D as Sprite2D
@onready var collision: CollisionShape2D = $CollisionShape2D as CollisionShape2D 

# --- ЗМІННІ ПОВЕДІНКИ (Завантажуються з MonsterDB) ---
var detection_radius: float = 0.0
var chase_limit: float = 0.0
var wander_radius: float = 100.0
var respawn_time: float = 5.0 
var move_speed: float = 0.0
var attack_range: float = 0.0
var attack_speed: float = 1.0

var spawn_position: Vector2 = Vector2.ZERO
var player: CharacterBody2D = null
var gravity: float = 980.0

var mob_level: int = 1
var mob_raw_name: String = "Monster"
var is_aggressive: bool = false
var xp_reward: int = 0

var wander_timer: float = 0.0
var current_attack_cooldown: float = 0.0
var wander_target_x: float = 0.0
var is_dead: bool = false
var _killed_by_npc: bool = false
var _time_since_last_combat: float = 0.0
var _regen_tick_timer: float = 0.0

const DEFAULT_ENEMY_SCALE: Vector2 = Vector2(4.5, 4.5)

func _ready() -> void:
	add_to_group("Enemy")
	# Якщо моба заспавнили програмно зі стандартним масштабом 1x — підганяємо під зріст гравця
	if is_equal_approx(scale.x, 1.0) and is_equal_approx(scale.y, 1.0):
		scale = DEFAULT_ENEMY_SCALE

	spawn_position = global_position
	gravity = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))
	
	var player_node: Node = get_tree().get_first_node_in_group("Player")
	if player_node is CharacterBody2D:
		player = player_node as CharacterBody2D
	
	if health != null:
		health.health_changed.connect(_on_health_updated)
		health.damage_taken.connect(_on_damage_taken)
		health.evaded.connect(_on_evaded)
		health.died.connect(_on_death)
		
	_setup_overhead_ui_style()
	if hp_bar != null:
		hp_bar.hide()
	
	_setup_monster_from_db()
	_pick_new_wander_target()
	_bind_ui_settings()

func _physics_process(delta: float) -> void:
	if is_dead: 
		return

	if not is_on_floor():
		velocity.y += gravity * delta

	if current_attack_cooldown > 0.0:
		current_attack_cooldown -= delta

	# Якщо гравця не знайдено на старті — шукаємо його один раз, доки не з'явиться
	if player == null or not is_instance_valid(player):
		var p_node: Node = get_tree().get_first_node_in_group("Player")
		if p_node is CharacterBody2D:
			player = p_node as CharacterBody2D

	# Якщо гравець мертвий або в режимі Невидимості (Invis) — ворог втрачає ціль і повертається
	if _is_player_untargetable():
		if current_state == State.CHASE or current_state == State.ATTACK:
			current_state = State.RETURN

	match current_state:
		State.IDLE:
			velocity.x = 0.0
			_check_aggro_logic()
			wander_timer -= delta
			if wander_timer <= 0.0:
				current_state = State.WANDER
		
		State.WANDER:
			_check_aggro_logic()
			_move_to_x(wander_target_x)
			if absf(global_position.x - wander_target_x) < 10.0:
				current_state = State.IDLE
				wander_timer = randf_range(2.0, 5.0)
				_pick_new_wander_target()
		
		State.CHASE:
			if not _is_player_untargetable():
				_move_to_x(player.global_position.x)
				var dist: float = global_position.distance_to(player.global_position)
				# Якщо гравець втік за межі ліміту переслідування
				if dist > chase_limit:
					current_state = State.RETURN
				# Якщо гравець підійшов на радіус удару
				elif dist <= attack_range:
					current_state = State.ATTACK
			else:
				current_state = State.RETURN
		
		State.ATTACK:
			velocity.x = 0.0
			if not _is_player_untargetable():
				if current_attack_cooldown <= 0.0:
					_perform_attack()
				# Якщо гравець відійшов, знову переслідуємо
				if global_position.distance_to(player.global_position) > attack_range:
					current_state = State.CHASE
			else:
				current_state = State.RETURN
		
		State.RETURN:
			_move_to_x(spawn_position.x)
			# Повернення на місце спавну без миттєвого відхілу — ХП відновлюється поступово поза боєм
			if absf(global_position.x - spawn_position.x) < 10.0:
				current_state = State.IDLE
	
	_process_out_of_combat_regen(delta)
	move_and_slide()
	_flip_sprite()

## Поступова MMORPG-регенерація ХП у відсотках поза боєм (після затримки без ударів)
func _process_out_of_combat_regen(delta: float) -> void:
	if current_state == State.CHASE or current_state == State.ATTACK:
		_time_since_last_combat = 0.0
		_regen_tick_timer = 0.0
		return

	if health == null or stats == null:
		return

	var max_hp: float = maxf(1.0, stats.get_stat("max_health"))
	if health.current_health >= max_hp:
		_time_since_last_combat = 0.0
		_regen_tick_timer = 0.0
		return

	_time_since_last_combat += delta
	if _time_since_last_combat < out_of_combat_regen_delay:
		return

	_regen_tick_timer += delta
	var safe_interval: float = maxf(0.25, regen_tick_interval)
	if _regen_tick_timer >= safe_interval:
		_regen_tick_timer -= safe_interval
		var heal_amount: float = maxf(1.0, max_hp * clampf(regen_percent_per_tick, 0.01, 0.50))
		health.heal(heal_amount)

# --- БОЙОВА ЛОГІКА ТА АГРО ---
func _is_player_dead() -> bool:
	if player == null or not is_instance_valid(player):
		return true
	var dead_flag: Variant = player.get("is_dead")
	if dead_flag is bool:
		return dead_flag as bool
	return false

func _is_player_untargetable() -> bool:
	if _is_player_dead():
		return true
	var invis_flag: Variant = player.get("is_invisible")
	if invis_flag is bool and (invis_flag as bool):
		return true
	return false

func take_damage(data: DamageData) -> void:
	if is_dead: 
		return
	
	_time_since_last_combat = 0.0
	_regen_tick_timer = 0.0
	_killed_by_npc = (data != null and data.source is NpcBase)
	# Якщо вдарив гравець — показуємо цього ворога в HUD таргет-барі й переслідуємо (якщо не Невидимість)
	if data != null and data.source is Player:
		var ui_node: Node = get_tree().get_first_node_in_group("GameUI")
		if ui_node != null and ui_node.has_method("set_target_enemy"):
			ui_node.call("set_target_enemy", self)
	if not _killed_by_npc and not _is_player_untargetable():
		current_state = State.CHASE
		
	if health != null:
		health.take_damage(data)
		
	if sprite != null and is_instance_valid(sprite):
		sprite.modulate = Color.RED
		await get_tree().create_timer(0.1).timeout
		if is_instance_valid(self) and is_instance_valid(sprite): 
			sprite.modulate = Color.WHITE

func _perform_attack() -> void:
	_time_since_last_combat = 0.0
	_regen_tick_timer = 0.0
	current_attack_cooldown = 1.0 / maxf(0.1, attack_speed) 
	if not _is_player_untargetable() and player.has_method("take_damage"):
		var dmg_amount: float = stats.get_stat("physical_damage") if stats != null else 5.0
		var dmg_data: DamageData = DamageData.new(dmg_amount, self, GameEnums.DamageType.PHYSICAL)
		player.call("take_damage", dmg_data)

## Перевірка відстані до гравця для агресивних мобів
func _check_aggro_logic() -> void:
	if _is_player_untargetable(): 
		return
	
	if is_aggressive:
		var dist: float = global_position.distance_to(player.global_position)
		if dist <= detection_radius:
			current_state = State.CHASE

# --- ІНІЦІАЛІЗАЦІЯ З БАЗИ ДАНИХ ---
func _setup_monster_from_db() -> void:
	if GameDB.monsters == null:
		return
	var mob_data: MonsterData = GameDB.monsters.get_monster(monster_id)
	if mob_data == null:
		return
		
	mob_level = mob_data.level
	mob_raw_name = mob_data.monster_name
	is_aggressive = mob_data.is_aggressive
	xp_reward = mob_data.xp_reward
	
	if stats != null:
		stats.base_attributes = mob_data.create_attributes()
		stats._recalculate_stats()
		
		var attrs: AttributeData = stats.base_attributes
		if attrs != null:
			detection_radius = attrs.detection_radius
			chase_limit = attrs.chase_limit
			wander_radius = 100.0 # Фіксований радіус блукання
			respawn_time = attrs.respawn_time
			move_speed = attrs.movement_speed
			attack_range = attrs.attack_range
			attack_speed = attrs.attack_speed
			
	if health != null:
		health.initialize_health()
		
	_refresh_localized_name()

func _setup_overhead_ui_style() -> void:
	var sx: float = maxf(0.05, absf(scale.x))
	var sy: float = maxf(0.05, absf(scale.y))
	var bar_top_local: float = -48.0

	if hp_bar != null:
		UIPalette.style_overhead_hp_bar(hp_bar, scale, bar_top_local)

	if name_label != null:
		UIPalette.style_world_label(name_label, UIPalette.WORLD_ENEMY_NAME, scale)
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		var lbl_w: float = 220.0
		var lbl_h: float = 22.0
		name_label.offset_left = -(lbl_w * 0.5) / sx
		name_label.offset_right = name_label.offset_left + lbl_w
		name_label.offset_top = bar_top_local - (lbl_h + 2.0) / sy
		name_label.offset_bottom = name_label.offset_top + lbl_h

func _refresh_localized_name() -> void:
	if name_label == null:
		return
	var loc_name: String = LocalizationManager.mob_name(monster_id, mob_raw_name)
	var lv_prefix: String = LocalizationManager.tf("HUD_LV_SHORT", [mob_level], "Lv.%d")
	name_label.modulate = Color.WHITE
	name_label.add_theme_color_override("font_color", UIPalette.WORLD_ENEMY_NAME)
	name_label.text = "%s %s" % [lv_prefix, loc_name]

func _on_language_changed(_locale: String) -> void:
	_refresh_localized_name()

func _bind_ui_settings() -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		settings.settings_changed.connect(_apply_enemy_ui_settings)
		settings.hud_hidden_changed.connect(_on_hud_hidden_changed)
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)
	_apply_enemy_ui_settings()

func _exit_tree() -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		if settings.settings_changed.is_connected(_apply_enemy_ui_settings):
			settings.settings_changed.disconnect(_apply_enemy_ui_settings)
		if settings.hud_hidden_changed.is_connected(_on_hud_hidden_changed):
			settings.hud_hidden_changed.disconnect(_on_hud_hidden_changed)
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _on_hud_hidden_changed(_hidden: bool) -> void:
	_apply_enemy_ui_settings()

func _apply_enemy_ui_settings() -> void:
	if is_dead:
		return
	var settings: GameSettings = GameSettings.get_instance()
	var can_show_bars: bool = settings == null or (not settings.hud_hidden and settings.show_enemy_bars)
	if name_label != null:
		name_label.visible = can_show_bars
	if hp_bar != null and not can_show_bars:
		hp_bar.hide()

func _on_health_updated(current_hp: float, max_hp: float) -> void:
	if hp_bar != null:
		hp_bar.max_value = max_hp
		hp_bar.value = current_hp
		var settings: GameSettings = GameSettings.get_instance()
		var can_show_bars: bool = settings == null or (not settings.hud_hidden and settings.show_enemy_bars)
		if can_show_bars and current_hp < max_hp and not is_dead:
			hp_bar.show()
		else:
			hp_bar.hide()

func _on_damage_taken(final_amount: int, is_critical: bool) -> void:
	var settings: GameSettings = GameSettings.get_instance()
	var can_show: bool = settings == null or (not settings.hud_hidden and settings.show_damage_dealt)
	if can_show and get_tree().current_scene != null:
		DamageNumber.spawn_damage(get_tree().current_scene, global_position + Vector2(0.0, -160.0), final_amount, is_critical, false)
	if get_tree() != null and get_tree().current_scene != null:
		var hit_dir: float = 0.0
		if player != null and is_instance_valid(player):
			hit_dir = signf(global_position.x - player.global_position.x)
		CombatVFX.spawn_hit_sparks(get_tree().current_scene, global_position + Vector2(0.0, -85.0), is_critical, hit_dir)

func _on_evaded() -> void:
	var settings: GameSettings = GameSettings.get_instance()
	var can_show: bool = settings == null or (not settings.hud_hidden and settings.show_evade_text)
	if can_show and get_tree().current_scene != null:
		DamageNumber.spawn_evade(get_tree().current_scene, global_position + Vector2(0.0, -160.0))

func _on_death() -> void:
	is_dead = true
	
	# Якщо моба вбив вартовий хутора — гравець не отримує безкоштовний досвід і лут (захист від абузу)
	if not _killed_by_npc:
		if player != null and is_instance_valid(player):
			if player.has_method("add_experience"):
				player.call("add_experience", xp_reward)
			elif player.has_node("ExperienceComponent"):
				player.get_node("ExperienceComponent").call("add_experience", xp_reward)
			
		var drops: Array[ItemData] = GameDB.monsters.calculate_loot(monster_id) if GameDB.monsters != null else []
		if drops.size() > 0 and get_tree().current_scene != null:
			LootBag.spawn_drops(get_tree().current_scene, global_position, drops, loot_bag_scene)
		
	hide()
	if collision != null:
		collision.set_deferred("disabled", true)
	if name_label != null:
		name_label.hide()
	if hp_bar != null:
		hp_bar.hide()
		
	await get_tree().create_timer(respawn_time).timeout
	if is_instance_valid(self):
		_respawn()

func _respawn() -> void:
	global_position = spawn_position
	is_dead = false
	_killed_by_npc = false
	_time_since_last_combat = 0.0
	_regen_tick_timer = 0.0
	if health != null:
		health.heal(99999.0) 
	current_state = State.IDLE
	show()
	_apply_enemy_ui_settings()
	if collision != null:
		collision.set_deferred("disabled", false)

func _move_to_x(target_x: float) -> void:
	var direction: float = signf(target_x - global_position.x)
	velocity.x = direction * move_speed

func _pick_new_wander_target() -> void:
	wander_target_x = spawn_position.x + randf_range(-wander_radius, wander_radius)

## Перевіряє, чи потрапив світовий клік миші (зокрема здалеку) у зону вибору цього ворога
func contains_world_point(world_pos: Vector2) -> bool:
	if is_dead or not visible:
		return false
	if collision != null and collision.shape != null:
		var shape_rect: Rect2 = collision.shape.get_rect()
		var center_world: Vector2 = collision.to_global(shape_rect.position + shape_rect.size * 0.5)
		var g_scale: Vector2 = collision.global_scale.abs()
		var world_size: Vector2 = Vector2(shape_rect.size.x * g_scale.x, shape_rect.size.y * g_scale.y)
		var click_size: Vector2 = Vector2(maxf(world_size.x, 70.0) + 36.0, maxf(world_size.y, 110.0) + 32.0)
		return Rect2(center_world - click_size * 0.5, click_size).has_point(world_pos)
	return Rect2(global_position + Vector2(-58.0, -195.0), Vector2(116.0, 205.0)).has_point(world_pos)

func _flip_sprite() -> void:
	if sprite != null and velocity.x != 0.0:
		sprite.flip_h = velocity.x < 0.0
