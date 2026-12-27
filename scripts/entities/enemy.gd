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

@export_category("Соціальність та Пачка (Lineage 2 — опціональне перевизначення)")
## Якщо >= 0 — перевизначає social_radius із monsters.csv для цього конкретного ворога
@export var social_radius_override: float = -1.0
## Якщо не порожнє — перевизначає ID охоронців (Minions) для пачки «Лідер + Охорона»
@export var pack_minion_id_override: String = ""
## Якщо >= 0 — перевизначає кількість охоронців у пачці (0 = без охорони)
@export var pack_minion_count_override: int = -1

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
var is_boss: bool = false
var xp_reward: int = 0
var _visual_height_world: float = 180.0
var _has_custom_sprite: bool = false
var _sprite_base_scale: Vector2 = Vector2.ONE
var _base_move_speed: float = 100.0
var _base_attack_speed: float = 1.0

# --- ФАЗОВА ЛОГІКА РЕЙД-БОСА (РБ: 3 ФАЗИ + ТЕЛЕГРАФОВАНИЙ ВИПАД + ПРИКЛИК ОХОРОНИ) ---
var _boss_phase: int = 1
var _boss_special_cooldown: float = 5.5
var _boss_windup_active: bool = false
var _boss_windup_timer: float = 0.0
var _boss_breath_time: float = 0.0
var _boss_base_tint: Color = Color.WHITE
var _boss_music_active: bool = false

# --- СОЦІАЛЬНІСТЬ, ПАЧКА (ЛІДЕР + ОХОРОНА) ТА ЖИВА ПАМ'ЯТЬ ЧАНКІВ ---
var social_radius: float = 0.0
var social_group: String = ""
var minion_id: String = ""
var minion_count: int = 0
var is_pack_minion: bool = false
var pack_leader: Enemy = null
var pack_formation_offset_x: float = 0.0
var _pack_minions: Array[Enemy] = []
var _minions_spawned: bool = false
var _social_alert_cooldown: float = 0.0

var _respawn_remaining: float = 0.0
var _is_chunk_hibernated: bool = false
var _hibernated_at_sec: float = 0.0

var wander_timer: float = 0.0
var current_attack_cooldown: float = 0.0
var wander_target_x: float = 0.0
var is_dead: bool = false
var _killed_by_npc: bool = false
var _time_since_last_combat: float = 0.0
var _regen_tick_timer: float = 0.0
var _hp_trail: TrailingBarOverlay = null

const DEFAULT_ENEMY_SCALE: Vector2 = Vector2(4.5, 4.5)
const ENEMY_SCENE_PATH: String = "res://scenes/entities/enemy.tscn"
const MINION_FORMATION_OFFSETS: Array[float] = [-86.0, 86.0, -152.0, 152.0, -210.0, 210.0]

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
		
	_setup_monster_from_db()
	_setup_overhead_ui_style()
	if hp_bar != null:
		_hp_trail = TrailingBarOverlay.attach(hp_bar, Vector4(1.0, 1.0, 1.0, 1.0), Color(0.98, 0.84, 0.48, 0.94))
		hp_bar.hide()
	_pick_new_wander_target()
	_bind_ui_settings()
	if not is_pack_minion and minion_count > 0 and not minion_id.is_empty():
		call_deferred("_spawn_pack_minions")

func _physics_process(delta: float) -> void:
	if _is_chunk_hibernated:
		return

	if is_dead:
		_respawn_remaining -= delta
		if _respawn_remaining <= 0.0:
			_respawn()
		return

	if not is_on_floor():
		velocity.y += gravity * delta

	if current_attack_cooldown > 0.0:
		current_attack_cooldown -= delta
	if _social_alert_cooldown > 0.0:
		_social_alert_cooldown -= delta

	# Фазова бойова механіка Рейд-Боса (телеграфований випад + дихання спрайту)
	if is_boss:
		_update_boss_visual_breath(delta)
		if _boss_special_cooldown > 0.0 and (current_state == State.CHASE or current_state == State.ATTACK):
			_boss_special_cooldown -= delta
		if _boss_windup_active:
			velocity.x = 0.0
			_boss_windup_timer -= delta
			if _boss_windup_timer <= 0.0:
				_execute_boss_heavy_strike()
			move_and_slide()
			return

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
			# Охоронець пачки тримається поруч із Лідером, коли той рухається
			if is_pack_minion and pack_leader != null and is_instance_valid(pack_leader) and not pack_leader.is_dead:
				var desired_x: float = pack_leader.global_position.x + pack_formation_offset_x
				if absf(global_position.x - desired_x) > 34.0:
					wander_target_x = desired_x
					current_state = State.WANDER
			else:
				wander_timer -= delta
				if wander_timer <= 0.0:
					current_state = State.WANDER
		
		State.WANDER:
			_check_aggro_logic()
			if is_pack_minion and pack_leader != null and is_instance_valid(pack_leader) and not pack_leader.is_dead:
				wander_target_x = pack_leader.global_position.x + pack_formation_offset_x
			_move_to_x(wander_target_x)
			if absf(global_position.x - wander_target_x) < 12.0:
				current_state = State.IDLE
				wander_timer = randf_range(2.0, 5.0)
				_pick_new_wander_target()
		
		State.CHASE:
			if not _is_player_untargetable():
				_move_to_x(player.global_position.x)
				var dist_to_player: float = global_position.distance_to(player.global_position)
				# Усі вороги (і звичайні, і РБ) переслідують ціль без повернення на спавн, доки гравець живий і видимий
				if dist_to_player <= attack_range:
					current_state = State.ATTACK
			else:
				current_state = State.RETURN
		
		State.ATTACK:
			velocity.x = 0.0
			if not _is_player_untargetable():
				if is_boss and _boss_special_cooldown <= 0.0 and not _boss_windup_active:
					_start_boss_heavy_windup()
				elif current_attack_cooldown <= 0.0:
					_perform_attack()
				# Якщо гравець відійшов, знову переслідуємо
				if global_position.distance_to(player.global_position) > attack_range:
					current_state = State.CHASE
			else:
				current_state = State.RETURN
		
		State.RETURN:
			var home_x: float = _get_home_anchor_x()
			_move_to_x(home_x)
			# Повернення на місце спавну без миттєвого відхілу — ХП відновлюється поступово поза боєм
			if absf(global_position.x - home_x) < 14.0:
				current_state = State.IDLE
				if is_boss:
					_reset_boss_combat_state()
	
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
	# Якщо вдарив гравець — показуємо цього ворога в HUD таргет-барі, переслідуємо та кличемо пачку/союзників
	var hit_by_player: bool = (data != null and data.source is Player)
	if hit_by_player:
		var ui_node: Node = get_tree().get_first_node_in_group("GameUI")
		if ui_node != null and ui_node.has_method("set_target_enemy"):
			ui_node.call("set_target_enemy", self)
	if hit_by_player and not _is_player_untargetable():
		current_state = State.CHASE
		if is_boss:
			_enter_boss_combat_music()
		_alert_pack_members()
		_alert_social_allies()
		
	if health != null:
		health.take_damage(data)
		if is_boss and not is_dead:
			_check_boss_phase_transitions()
		
	if sprite != null and is_instance_valid(sprite):
		sprite.modulate = Color(1.35, 0.35, 0.35, 1.0)
		await get_tree().create_timer(0.1).timeout
		if is_instance_valid(self) and is_instance_valid(sprite) and not _boss_windup_active:
			sprite.modulate = _boss_base_tint

func _perform_attack() -> void:
	_time_since_last_combat = 0.0
	_regen_tick_timer = 0.0
	current_attack_cooldown = 1.0 / maxf(0.1, attack_speed)
	if is_boss:
		_play_boss_lunge_tween()
	if not _is_player_untargetable() and player.has_method("take_damage"):
		var dmg_amount: float = stats.get_stat("physical_damage") if stats != null else 5.0
		var dmg_data: DamageData = DamageData.new(dmg_amount, self, GameEnums.DamageType.PHYSICAL)
		player.call("take_damage", dmg_data)

## Перевірка відстані до гравця для агресивних мобів.
## ВАЖЛИВО: при простому виявленні агриться ЛИШЕ сам агресивний моб — нейтральна охорона й сусіди
## підключаються лише після того, як гравець нанесе шкоду лідеру або комусь із пачки.
func _check_aggro_logic() -> void:
	if _is_player_untargetable(): 
		return
	
	if is_aggressive:
		var dist: float = global_position.distance_to(player.global_position)
		if dist <= detection_radius:
			current_state = State.CHASE
			if is_boss:
				_enter_boss_combat_music()
				var ui_node: Node = get_tree().get_first_node_in_group("GameUI")
				if ui_node != null and ui_node.has_method("set_target_enemy"):
					ui_node.call("set_target_enemy", self)

## Виклик сусідніх соціальних мобів тієї ж групи на допомогу (Lineage 2 Social Aggro)
func _alert_social_allies() -> void:
	if social_radius <= 0.0 or _social_alert_cooldown > 0.0 or _is_player_untargetable():
		return
	if get_tree() == null:
		return
	_social_alert_cooldown = 1.5
	var my_group: String = social_group if not social_group.is_empty() else monster_id
	for node: Node in get_tree().get_nodes_in_group("Enemy"):
		if node == self or not (node is Enemy):
			continue
		var ally: Enemy = node as Enemy
		if not is_instance_valid(ally) or ally.is_dead or ally._is_chunk_hibernated:
			continue
		if ally.current_state == State.CHASE or ally.current_state == State.ATTACK:
			continue
		var ally_group: String = ally.social_group if not ally.social_group.is_empty() else ally.monster_id
		if ally_group != my_group:
			continue
		if absf(ally.global_position.x - global_position.x) <= social_radius:
			ally.receive_assist_call()

## Миттєвий спільний агр усієї пачки «Лідер + Охорона (Minions)»
func _alert_pack_members() -> void:
	if _is_player_untargetable():
		return
	var leader: Enemy = pack_leader if (is_pack_minion and pack_leader != null and is_instance_valid(pack_leader)) else self
	if leader != self and not leader.is_dead and not leader._is_chunk_hibernated:
		leader.receive_assist_call()
	for m: Enemy in leader._pack_minions:
		if is_instance_valid(m) and m != self and not m.is_dead and not m._is_chunk_hibernated:
			m.receive_assist_call()

## Відгук на заклик союзника або лідера пачки
func receive_assist_call() -> void:
	if is_dead or _is_chunk_hibernated or _is_player_untargetable():
		return
	if current_state != State.CHASE and current_state != State.ATTACK:
		current_state = State.CHASE

## Спавн охоронців пачки «Лідер + Охорона» навколо лідера
func _spawn_pack_minions() -> void:
	if _minions_spawned or is_pack_minion or minion_count <= 0 or minion_id.is_empty():
		return
	if get_parent() == null or not ResourceLoader.exists(ENEMY_SCENE_PATH):
		return
	var packed: PackedScene = load(ENEMY_SCENE_PATH) as PackedScene
	if packed == null:
		return
	_minions_spawned = true
	for i: int in range(minion_count):
		var offset_x: float = MINION_FORMATION_OFFSETS[i % MINION_FORMATION_OFFSETS.size()]
		var minion: Enemy = packed.instantiate() as Enemy
		if minion == null:
			continue
		minion.name = "%s_Minion_%d" % [name, i + 1]
		minion.monster_id = minion_id
		minion.is_pack_minion = true
		minion.pack_leader = self
		minion.pack_formation_offset_x = offset_x
		minion.pack_minion_count_override = 0
		minion.global_position = Vector2(maxf(80.0, spawn_position.x + offset_x), spawn_position.y)
		minion.scale = scale * 0.86
		get_parent().add_child(minion)
		_pack_minions.append(minion)

func _get_home_anchor_x() -> float:
	if is_pack_minion and pack_leader != null and is_instance_valid(pack_leader) and not pack_leader.is_dead:
		return pack_leader.global_position.x + pack_formation_offset_x
	return spawn_position.x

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
	is_boss = mob_data.is_boss or monster_id.begins_with("boss_")
	xp_reward = mob_data.xp_reward
	social_radius = social_radius_override if social_radius_override >= 0.0 else mob_data.social_radius
	social_group = mob_data.social_group
	minion_id = pack_minion_id_override if not pack_minion_id_override.is_empty() else mob_data.minion_id
	minion_count = pack_minion_count_override if pack_minion_count_override >= 0 else mob_data.minion_count
	if is_pack_minion:
		minion_count = 0

	_apply_custom_sprite_and_hitbox(mob_data)
	
	if stats != null:
		stats.base_attributes = mob_data.create_attributes()
		stats._recalculate_stats()
		
		var attrs: AttributeData = stats.base_attributes
		if attrs != null:
			detection_radius = attrs.detection_radius
			chase_limit = attrs.chase_limit
			wander_radius = 160.0 if is_boss else 100.0
			respawn_time = attrs.respawn_time
			move_speed = attrs.movement_speed
			_base_move_speed = move_speed
			attack_range = attrs.attack_range
			attack_speed = attrs.attack_speed
			_base_attack_speed = attack_speed
			
	if health != null:
		health.initialize_health()
		
	_refresh_localized_name()

## Застосовує окремий високоякісний спрайт і точний хітбокс (для Рейд-Босів та унікальних ворогів)
func _apply_custom_sprite_and_hitbox(mob_data: MonsterData) -> void:
	if mob_data == null or mob_data.sprite_path.is_empty() or not ResourceLoader.exists(mob_data.sprite_path):
		_has_custom_sprite = false
		_visual_height_world = 42.0 * maxf(1.0, absf(scale.y))
		return

	var tex: Texture2D = load(mob_data.sprite_path) as Texture2D
	if tex == null or sprite == null:
		return

	_has_custom_sprite = true
	scale = Vector2.ONE

	var tex_w: float = maxf(1.0, float(tex.get_width()))
	var tex_h: float = maxf(1.0, float(tex.get_height()))
	var target_h: float = mob_data.sprite_target_height if mob_data.sprite_target_height > 0.0 else 280.0
	var s: float = target_h / tex_h
	var target_w: float = tex_w * s

	_visual_height_world = target_h
	_sprite_base_scale = Vector2(s, s)

	sprite.texture = tex
	sprite.hframes = 1
	sprite.vframes = 1
	sprite.frame = 0
	sprite.scale = _sprite_base_scale
	# Зміщення вгору так, щоб кінчики лап/стоп чітко торкалися лінії землі Y = 0
	sprite.offset = Vector2(0.0, -tex_h * 0.48)

	if collision != null:
		var rect_shape: RectangleShape2D = RectangleShape2D.new()
		rect_shape.size = Vector2(maxf(80.0, target_w * 0.62), maxf(100.0, target_h * 0.80))
		collision.shape = rect_shape
		collision.position = Vector2(0.0, -rect_shape.size.y * 0.5)

func _setup_overhead_ui_style() -> void:
	var sx: float = maxf(0.05, absf(scale.x))
	var sy: float = maxf(0.05, absf(scale.y))
	var bar_top_local: float = -(_visual_height_world + 26.0) if _has_custom_sprite else -48.0

	if hp_bar != null:
		UIPalette.style_overhead_hp_bar(hp_bar, scale, bar_top_local)

	if name_label != null:
		UIPalette.style_world_label(name_label, UIPalette.WORLD_ENEMY_NAME, scale)
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		var lbl_w: float = 340.0 if is_boss else 220.0
		var lbl_h: float = 24.0 if is_boss else 22.0
		name_label.offset_left = -(lbl_w * 0.5) / sx
		name_label.offset_right = name_label.offset_left + lbl_w
		name_label.offset_top = bar_top_local - (lbl_h + 2.0) / sy
		name_label.offset_bottom = name_label.offset_top + lbl_h

func _refresh_localized_name() -> void:
	if name_label == null:
		return
	var loc_name: String = LocalizationManager.mob_name(monster_id, mob_raw_name)
	var lv_prefix: String = LocalizationManager.tf("HUD_LV_SHORT", [mob_level], "Lv.%d")
	var leader_prefix: String = ""
	if is_boss:
		leader_prefix = "☠ %s " % LocalizationManager.t("BOSS_TAG")
	elif not is_pack_minion and minion_count > 0:
		leader_prefix = "♛ "
	name_label.modulate = Color.WHITE
	# Королівський золотисто-червоний колір для Рейд-Босів, теплий червоний для агресивних, білий для нейтральних
	var name_col: Color = Color(1.0, 0.84, 0.44, 1.0) if is_boss else (Color(1.0, 0.80, 0.74, 1.0) if is_aggressive else UIPalette.WORLD_ENEMY_NAME)
	name_label.add_theme_color_override("font_color", name_col)
	name_label.text = "%s%s %s" % [leader_prefix, lv_prefix, loc_name]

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
		if _hp_trail != null:
			_hp_trail.set_health_value(current_hp, max_hp)
		var settings: GameSettings = GameSettings.get_instance()
		var can_show_bars: bool = settings == null or (not settings.hud_hidden and settings.show_enemy_bars)
		if can_show_bars and current_hp < max_hp and not is_dead:
			hp_bar.show()
		else:
			hp_bar.hide()

func _on_damage_taken(final_amount: int, is_critical: bool) -> void:
	var dmg_y: float = -(_visual_height_world + 18.0) if _has_custom_sprite else -160.0
	var spark_y: float = -(_visual_height_world * 0.45) if _has_custom_sprite else -85.0
	var hit_dir: float = 0.0
	if player != null and is_instance_valid(player):
		hit_dir = signf(global_position.x - player.global_position.x)
	var settings: GameSettings = GameSettings.get_instance()
	var can_show: bool = settings == null or (not settings.hud_hidden and settings.show_damage_dealt)
	if can_show and get_tree().current_scene != null:
		DamageNumber.spawn_damage(get_tree().current_scene, global_position + Vector2(0.0, dmg_y), final_amount, is_critical, false, hit_dir)
	if get_tree() != null and get_tree().current_scene != null:
		CombatVFX.spawn_hit_sparks(get_tree().current_scene, global_position + Vector2(0.0, spark_y), is_critical, hit_dir)
	AudioManager.play_sfx("hit_crit" if is_critical else "hit_normal")

func _on_evaded() -> void:
	AudioManager.play_sfx("evade")
	var evade_y: float = -(_visual_height_world + 18.0) if _has_custom_sprite else -160.0
	var settings: GameSettings = GameSettings.get_instance()
	var can_show: bool = settings == null or (not settings.hud_hidden and settings.show_evade_text)
	if can_show and get_tree().current_scene != null:
		DamageNumber.spawn_evade(get_tree().current_scene, global_position + Vector2(0.0, evade_y))

func _on_death() -> void:
	is_dead = true
	if is_boss:
		_boss_windup_active = false
		_exit_boss_combat_music()
	
	# Якщо моба вбив вартовий хутора — гравець не отримує безкоштовний досвід і лут (захист від абузу)
	if not _killed_by_npc:
		if player != null and is_instance_valid(player):
			if player.has_method("add_experience"):
				player.call("add_experience", xp_reward)
			elif player.has_node("ExperienceComponent"):
				player.get_node("ExperienceComponent").call("add_experience", xp_reward)
			if player is Player:
				var p_ref: Player = player as Player
				if p_ref.quests != null:
					p_ref.quests.notify_enemy_killed(monster_id)
				if p_ref.achievements != null:
					p_ref.achievements.add_stat("enemies_killed", 1.0, p_ref)
				if p_ref.skills != null:
					p_ref.skills.add_mastery_xp(SkillComponent.DEFAULT_BRANCH, 40 if is_boss else 12)
			
		var drops: Array[ItemData] = GameDB.monsters.calculate_loot(monster_id) if GameDB.monsters != null else []
		if drops.size() > 0 and get_tree().current_scene != null:
			LootBag.spawn_drops(get_tree().current_scene, global_position, drops, loot_bag_scene, 56.0 if is_boss else 36.0)
		if is_boss:
			AudioManager.play_sfx("quest_complete")
			_spawn_boss_shout(LocalizationManager.t("BOSS_DEFEATED_MSG"), UIPalette.GOLD_BRIGHT)
		
	hide()
	if collision != null:
		collision.set_deferred("disabled", true)
	if name_label != null:
		name_label.hide()
	if hp_bar != null:
		hp_bar.hide()

	_respawn_remaining = maxf(1.0, respawn_time)

func _respawn() -> void:
	global_position = Vector2(_get_home_anchor_x(), spawn_position.y)
	is_dead = false
	_respawn_remaining = 0.0
	_killed_by_npc = false
	_time_since_last_combat = 0.0
	_regen_tick_timer = 0.0
	if health != null:
		health.heal(99999.0)
	if _hp_trail != null and stats != null:
		var max_hp_res: float = maxf(1.0, stats.get_stat("max_health"))
		_hp_trail.snap_to(max_hp_res, max_hp_res)
	current_state = State.IDLE
	if is_boss:
		_reset_boss_combat_state()
	if not _is_chunk_hibernated:
		show()
		_apply_enemy_ui_settings()
		if collision != null:
			collision.set_deferred("disabled", false)

	# Якщо відродився Лідер пачки — підтягуємо мертвих охоронців поруч із ним
	if not is_pack_minion and not _pack_minions.is_empty():
		for m: Enemy in _pack_minions:
			if is_instance_valid(m) and m.is_dead:
				m._respawn()

# ==============================================================================
# ЖИВА ПАМ'ЯТЬ ЧАНКІВ (Гібернація поза активними 3 чанками + реальний перерахунок HP/респавну)
# ==============================================================================
func get_home_world_x() -> float:
	if is_pack_minion and pack_leader != null and is_instance_valid(pack_leader):
		return pack_leader.spawn_position.x
	return spawn_position.x

func is_chunk_hibernated() -> bool:
	return _is_chunk_hibernated

## Присипляє ворога при виході гравця за межі 3 активних чанків (економія CPU/GPU зі збереженням стану)
func enter_chunk_hibernation(now_sec: float) -> void:
	if _is_chunk_hibernated:
		return
	_is_chunk_hibernated = true
	_hibernated_at_sec = now_sec
	velocity = Vector2.ZERO
	if not is_dead and (current_state == State.CHASE or current_state == State.ATTACK):
		current_state = State.IDLE
		global_position = Vector2(_get_home_anchor_x(), spawn_position.y)
	hide()
	if collision != null:
		collision.set_deferred("disabled", true)
	set_physics_process(false)

## Пробуджує ворога при поверненні гравця в чанк і чесно дораховує регенерацію HP або респавн за минулий час
func wake_from_chunk_hibernation(now_sec: float) -> void:
	if not _is_chunk_hibernated:
		return
	_is_chunk_hibernated = false
	var elapsed: float = maxf(0.0, now_sec - _hibernated_at_sec)
	set_physics_process(true)

	if is_dead:
		_respawn_remaining -= elapsed
		if _respawn_remaining <= 0.0:
			_respawn()
		else:
			hide()
			if collision != null:
				collision.set_deferred("disabled", true)
		return

	# Живий поранений моб відновлює рівно стільки ХП, скільки минуло тіків позабойової регенерації
	if health != null and stats != null and elapsed > 0.0:
		var max_hp: float = maxf(1.0, stats.get_stat("max_health"))
		if health.current_health < max_hp:
			var delay_left: float = maxf(0.0, out_of_combat_regen_delay - _time_since_last_combat)
			var regen_time: float = maxf(0.0, elapsed - delay_left)
			_time_since_last_combat += elapsed
			if regen_time > 0.0:
				var safe_interval: float = maxf(0.25, regen_tick_interval)
				var total_time: float = _regen_tick_timer + regen_time
				var ticks: int = int(floor(total_time / safe_interval))
				_regen_tick_timer = fmod(total_time, safe_interval)
				if ticks > 0:
					var per_tick: float = maxf(1.0, max_hp * clampf(regen_percent_per_tick, 0.01, 0.50))
					health.heal(per_tick * float(ticks))

	show()
	_apply_enemy_ui_settings()
	if health != null and stats != null:
		_on_health_updated(health.current_health, maxf(1.0, stats.get_stat("max_health")))
	if collision != null:
		collision.set_deferred("disabled", false)

func _move_to_x(target_x: float) -> void:
	var direction: float = signf(target_x - global_position.x)
	velocity.x = direction * move_speed

func _pick_new_wander_target() -> void:
	var anchor_x: float = _get_home_anchor_x()
	wander_target_x = anchor_x + randf_range(-wander_radius, wander_radius)

## Повертає півширину колізії ворога у світових пікселях (щоб ЛКМ-атака по великих РБ працювала біля краю тіла)
func get_body_half_width() -> float:
	if collision != null and collision.shape != null:
		var shape_rect: Rect2 = collision.shape.get_rect()
		var g_scale_x: float = absf(collision.global_scale.x)
		return (shape_rect.size.x * g_scale_x) * 0.5
	return 45.0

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
	if sprite == null:
		return
	if velocity.x != 0.0:
		sprite.flip_h = velocity.x < 0.0
	elif is_boss and (current_state == State.ATTACK or _boss_windup_active) and not _is_player_untargetable():
		sprite.flip_h = player.global_position.x < global_position.x

# ==============================================================================
# ФАЗОВА БОЙОВА ЛОГІКА РЕЙД-БОСА (3 ФАЗИ + ТЕЛЕГРАФОВАНИЙ ВИПАД + ОХОРОНА)
# ==============================================================================
func _update_boss_visual_breath(delta: float) -> void:
	if sprite == null or not _has_custom_sprite:
		return
	_boss_breath_time += delta * (4.4 if _boss_phase >= 3 else 2.6)
	if _boss_windup_active:
		# Напружене тремтіння перед телеграфованим випадом
		var shake_x: float = sin(_boss_breath_time * 16.0) * 0.025
		sprite.scale = Vector2(_sprite_base_scale.x * (0.94 + shake_x), _sprite_base_scale.y * 1.11)
		return
	var amp: float = 0.032 if absf(velocity.x) > 10.0 else 0.018
	var s_y: float = 1.0 + sin(_boss_breath_time) * amp
	var s_x: float = 1.0 - sin(_boss_breath_time) * (amp * 0.6)
	sprite.scale = Vector2(_sprite_base_scale.x * s_x, _sprite_base_scale.y * s_y)

func _play_boss_lunge_tween() -> void:
	if sprite == null or not _has_custom_sprite:
		return
	var dir_x: float = -1.0 if sprite.flip_h else 1.0
	var orig_x: float = sprite.position.x
	var tw: Tween = create_tween()
	tw.tween_property(sprite, "position:x", orig_x + dir_x * 26.0, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite, "position:x", orig_x, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _start_boss_heavy_windup() -> void:
	_boss_windup_active = true
	_boss_windup_timer = 0.72 if _boss_phase >= 3 else (0.82 if _boss_phase == 2 else 0.90)
	_boss_special_cooldown = 4.6 if _boss_phase >= 3 else (5.4 if _boss_phase == 2 else 6.5)
	if sprite != null:
		sprite.modulate = Color(1.45, 0.55, 0.35, 1.0)
	_spawn_boss_shout(LocalizationManager.t("BOSS_SHOUT_LEAP"), Color(1.0, 0.45, 0.28, 1.0))

func _execute_boss_heavy_strike() -> void:
	_boss_windup_active = false
	if sprite != null:
		sprite.modulate = _boss_base_tint
	_play_boss_lunge_tween()
	current_attack_cooldown = 1.0 / maxf(0.1, attack_speed)

	if _is_player_untargetable():
		return
	var dist_to_player: float = global_position.distance_to(player.global_position)
	# Якщо гравець поруч — відчуває легкий поштовх землі від важкого удару РБ
	if dist_to_player <= attack_range * 2.2 and player.has_method("add_camera_shake"):
		player.call("add_camera_shake", 8.0 if dist_to_player <= attack_range * 1.25 else 4.5, 0.24)
	# Якщо гравець встиг відбігти під час телеграфу — він чесно ухилився від важкого удару!
	if dist_to_player <= attack_range * 1.25:
		var base_dmg: float = stats.get_stat("physical_damage") if stats != null else 30.0
		var heavy_dmg: float = base_dmg * 1.65
		var dmg_data: DamageData = DamageData.new(heavy_dmg, self, GameEnums.DamageType.PHYSICAL)
		dmg_data.is_critical = true
		if player.has_method("take_damage"):
			player.call("take_damage", dmg_data)
		if get_tree() != null and get_tree().current_scene != null:
			CombatVFX.spawn_hit_sparks(get_tree().current_scene, player.global_position + Vector2(0.0, -90.0), true, signf(player.global_position.x - global_position.x))
	else:
		if get_tree() != null and get_tree().current_scene != null:
			DamageNumber.spawn_evade(get_tree().current_scene, player.global_position + Vector2(0.0, -210.0))

func _check_boss_phase_transitions() -> void:
	if health == null or stats == null:
		return
	var max_hp: float = maxf(1.0, stats.get_stat("max_health"))
	var hp_ratio: float = health.current_health / max_hp

	# Фаза 2 (≤ 70% HP): Посилення темпу атак і частіші випади (без спавну охорони для тестового РБ)
	if _boss_phase < 2 and hp_ratio <= 0.70:
		_boss_phase = 2
		attack_speed = _base_attack_speed * 1.12
		move_speed = _base_move_speed * 1.10
		_spawn_boss_shout(LocalizationManager.t("BOSS_PHASE_2_MSG"), Color(1.0, 0.72, 0.28, 1.0))
		if player != null and is_instance_valid(player) and player.has_method("add_camera_shake"):
			player.call("add_camera_shake", 6.5, 0.26)

	# Фаза 3 (≤ 35% HP): Шаленство (+30% швидкість атаки, +25% швидкість руху, багряна аура)
	if _boss_phase < 3 and hp_ratio <= 0.35:
		_boss_phase = 3
		attack_speed = _base_attack_speed * 1.30
		move_speed = _base_move_speed * 1.25
		_boss_base_tint = Color(1.22, 0.76, 0.76, 1.0)
		if sprite != null and not _boss_windup_active:
			sprite.modulate = _boss_base_tint
		_spawn_boss_shout(LocalizationManager.t("BOSS_PHASE_3_MSG"), Color(1.0, 0.32, 0.26, 1.0))
		if player != null and is_instance_valid(player) and player.has_method("add_camera_shake"):
			player.call("add_camera_shake", 8.0, 0.30)

func _reset_boss_combat_state() -> void:
	_boss_phase = 1
	_boss_windup_active = false
	_boss_special_cooldown = 5.5
	move_speed = _base_move_speed
	attack_speed = _base_attack_speed
	_boss_base_tint = Color.WHITE
	if sprite != null:
		sprite.modulate = Color.WHITE
	_exit_boss_combat_music()

func _enter_boss_combat_music() -> void:
	if _boss_music_active:
		return
	_boss_music_active = true
	AudioManager.play_music("combat_boss", 1.5)

func _exit_boss_combat_music() -> void:
	if not _boss_music_active:
		return
	_boss_music_active = false
	var am: AudioManager = AudioManager.get_instance()
	if am != null:
		am.enter_world_music()

func _spawn_boss_shout(msg: String, text_color: Color) -> void:
	if get_tree() == null or get_tree().current_scene == null:
		return
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.hud_hidden:
		return
	DamageNumber.spawn(
		get_tree().current_scene,
		global_position + Vector2(0.0, -(_visual_height_world + 55.0)),
		msg,
		text_color,
		true
	)
