extends CharacterBody2D
class_name Player

# --- СИГНАЛИ ---
signal health_changed(new_value: float)
signal mana_changed(current_mana: float, max_mana: float)
signal player_died
signal inventory_updated
## Гравець намагався підняти/отримати предмет, але вільних слотів немає (для HUD-повідомлення та майбутнього звуку)
signal inventory_full
## Оновилися прив'язки або кулдаун панелі швидкого доступу 1–6
signal hotbar_updated
## Спрацювало авто-зілля (Авто-ХП / Авто-МП) у слоті панелі швидкого доступу
signal hotbar_slot_auto_triggered(slot_idx: int)
## Виклик або відкликання супутника-лутера (пета)
signal pet_state_changed(is_summoned: bool, pet_id: String)
## Посадка верхи або спішування з маунта
signal mount_state_changed(is_mounted: bool, mount_id: String)
signal equipment_changed
signal gold_changed(new_gold: int)
signal premium_currency_changed(new_amount: int)
signal level_changed(new_level: int)
signal level_up_celebration(new_level: int, gains: Dictionary)
signal experience_changed(current_xp: int, xp_to_next: int)

# --- ДАНІ ---
@export var player_data: PlayerData
## Ім'я персонажа у верхньому лівому HUD
@export var hero_name: String = "Герой"
## Сцена мішечка луту при викиданні предмета з інвентарю (опціонально)
@export var loot_bag_scene: PackedScene
## Сцена супутника-лутера (пета)
@export var pet_scene: PackedScene
## Горизонтальне випередження камери у бік руху (0 = вимкнено; ААА look-ahead)
@export var camera_look_ahead_px: float = 115.0

const FALLBACK_LOOT_BAG_PATH: String = "res://scenes/entities/loot_bag.tscn"
const FALLBACK_PET_SCENE_PATH: String = "res://scenes/entities/pet_companion.tscn"
const BASE_INVENTORY_SLOTS: int = 32
const TOTAL_DISPLAY_SLOTS: int = 80
const INVENTORY_COLUMNS: int = 8
## Мінімальна пауза між повідомленнями «Сумка повна» (захист від спаму при утриманні E)
const INVENTORY_FULL_NOTICE_COOLDOWN_MSEC: int = 700
const HOTBAR_SLOT_COUNT: int = 10
const POTION_COOLDOWN_SECONDS: float = 3.0
const AUTO_HP_THRESHOLD: float = 0.80
const AUTO_MP_THRESHOLD: float = 0.70
const AUTO_POTION_CHECK_INTERVAL: float = 0.15

# --- ІНВЕНТАР, ВАЛЮТА ТА ЕКІПІРУВАННЯ ---
var inventory: Array[ItemData] = []
# Словник одягнених речей: { EquipmentData.EquipmentSlot: EquipmentData }
var equipped_items: Dictionary = {}
# Прив'язки панелі швидкого доступу 1–6: кожен елемент {} або {"kind": "item"|"skill", "id": String}
var hotbar_slots: Array[Dictionary] = []
# Супутник-лутер (Save-Ready)
var active_pet_id: String = "pet_0001"
var is_pet_summoned: bool = true
var _pet_node: PetCompanion = null
var gold: int = 0
## Тимчасова преміум-валюта (Save-Ready)
var premium_currency: int = 0
## Поточна мана персонажа (відновлюється пасивно за mana_regeneration)
var current_mana: float = 100.0

# --- КОМПОНЕНТИ ---
@onready var stats: StatsComponent = $StatsComponent as StatsComponent
@onready var health: HealthComponent = $HealthComponent as HealthComponent
var inventory_comp: InventoryComponent = null
var experience: ExperienceComponent = null
var equipment_visuals: EquipmentVisuals = null
var codex: CodexComponent = null
var quests: QuestComponent = null
var achievements: AchievementComponent = null
var daily_rewards: DailyRewardComponent = null
var skills: SkillComponent = null
var buffs: BuffComponent = null
var mount_comp: MountComponent = null

# --- ВУЗЛИ ГРАВЦЯ (Збережено структуру player.tscn) ---
@onready var visuals: Node2D = $Visuals as Node2D
@onready var skeleton: Skeleton2D = $Visuals/Skeleton2D as Skeleton2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer as AnimationPlayer

@onready var sword_area: Area2D = $SwordArea as Area2D
@onready var sword_collision: CollisionShape2D = $SwordArea/CollisionShape2D as CollisionShape2D
@onready var weapon_sprite: Sprite2D = $SwordArea/WeaponSprite as Sprite2D

@onready var overhead_health_bar: Range = $HealthBarPlayer as Range
@onready var camera: Camera2D = get_node_or_null("Camera2D") as Camera2D

# --- КОНСТАНТИ ФІЗИКИ ---
const PLAYER_LAYER: int = 2
const WORLD_LAYER: int = 1
const ENEMY_LAYER: int = 3
const ANIMATION_BASE_SPEED: float = 200.0
const LOOT_PICKUP_RANGE: float = 155.0
const LOOT_CLICK_PICKUP_RANGE: float = 230.0
const PIXELS_PER_METER: float = 64.0
const STAT_FLUSH_INTERVAL_SEC: float = 1.0
const INPUT_BUFFER_WINDOW_SEC: float = 0.16
const TURNAROUND_ACCEL_MULTIPLIER: float = 2.2
const CAMERA_TURN_DEADZONE_PX: float = 110.0
const CAMERA_LOOK_MAX_SPEED: float = 135.0

var is_attacking: bool = false
var is_gathering: bool = false
var is_dead: bool = false
var is_god_mode: bool = false
var is_invisible: bool = false
var spawn_point: Vector2 = Vector2.ZERO
var _default_weapon_texture: Texture2D = null
var _touch_move_axis: float = 0.0
var _loot_hold_timer: float = 0.0
var _pickup_action_lock_timer: float = 0.0
var _buffered_attack_timer: float = 0.0
var _buffered_attack_face_dir: float = 0.0
var _buffered_hotbar_slot: int = -1
var _buffered_hotbar_timer: float = 0.0
var _auto_potion_timer: float = 0.0
var _active_gather_node: Node = null
var _last_inventory_full_notice_msec: int = -100000
var _footstep_dust_timer: float = 0.06
var _last_tracked_pos_x: float = 0.0
var _pending_walk_px: float = 0.0
var _stat_flush_timer: float = 0.0
var _overhead_hp_trail: TrailingBarOverlay = null
var _camera_look_offset_x: float = 0.0
var _camera_look_vel: float = 0.0
var _camera_look_dir: float = 1.0
var _camera_turn_accum_px: float = 0.0
var _camera_shake_intensity: float = 0.0
var _camera_shake_timer: float = 0.0
var _camera_shake_duration: float = 0.0
var _camera_shake_phase: float = 0.0
var _respawn_invuln_timer: float = 0.0
var _hp_regen_emit_accum: float = 0.0
var _mp_regen_emit_accum: float = 0.0

func _ready() -> void:
	add_to_group("Player")
	_ensure_movement_inputs()
	
	if player_data != null:
		player_data.calculate_physics()
		if player_data.base_stats != null and stats != null:
			stats.base_attributes = player_data.base_stats
			stats._recalculate_stats()
	else:
		push_error("Player: Не призначено ресурс PlayerData!")

	if health != null:
		health.health_changed.connect(_on_health_updated)
		health.damage_taken.connect(_on_player_damage_taken)
		health.evaded.connect(_on_player_evaded)
		health.healed.connect(_on_player_healed)
		health.died.connect(_on_death)

	if stats != null:
		stats.stats_recalculated.connect(_on_stats_recalculated)

	_setup_inventory_component()
	_setup_experience_component()
	_setup_equipment_visuals()
	_setup_codex_component()
	_setup_quest_component()
	_setup_achievement_component()
	_setup_daily_reward_component()
	_setup_skill_component()
	_setup_buff_component()
	_bind_ui_settings()
	_ensure_hotbar_initialized()
	_bind_default_starter_skill_if_hotbar_empty()
	call_deferred("_sync_pet_companion")
	
	spawn_point = global_position
	_last_tracked_pos_x = global_position.x
	
	if weapon_sprite != null:
		_default_weapon_texture = weapon_sprite.texture
		weapon_sprite.hide()
	if sword_collision != null:
		sword_collision.disabled = true

	if overhead_health_bar != null and stats != null and health != null:
		UIPalette.style_overhead_hp_bar(overhead_health_bar, scale, -312.0)
		overhead_health_bar.max_value = stats.get_stat("max_health")
		overhead_health_bar.value = health.current_health
		_overhead_hp_trail = TrailingBarOverlay.attach(overhead_health_bar, Vector4(1.0, 1.0, 1.0, 1.0), Color(0.98, 0.84, 0.48, 0.92))

	_setup_mount_component()

	if stats != null:
		current_mana = maxf(1.0, stats.get_stat("max_mana"))
		mana_changed.emit(current_mana, current_mana)

	snap_camera_immediately()

## Миттєво вирівнює Camera2D на поточну позицію гравця (без стрибка/миготіння стартової локації)
func snap_camera_immediately() -> void:
	if camera == null or not is_instance_valid(camera):
		return
	_camera_look_offset_x = 0.0
	_camera_look_vel = 0.0
	_camera_turn_accum_px = 0.0
	_camera_shake_intensity = 0.0
	_camera_shake_timer = 0.0
	_camera_shake_duration = 0.0
	_camera_look_dir = _get_facing_dir()
	camera.offset = Vector2.ZERO
	camera.make_current()
	camera.align()
	camera.reset_smoothing()
	camera.force_update_scroll()

## Запускає делікатне ААА-тремтіння камери (працює лише коли увімкнено «Тряска камери» в Налаштуваннях)
func add_camera_shake(intensity_px: float, duration_sec: float = 0.16) -> void:
	if intensity_px <= 0.0 or duration_sec <= 0.0:
		return
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and not settings.screen_shake_enabled:
		return
	if _camera_shake_timer <= 0.0:
		_camera_shake_phase = randf() * TAU
	_camera_shake_intensity = maxf(_camera_shake_intensity, intensity_px)
	_camera_shake_duration = maxf(_camera_shake_timer, duration_sec)
	_camera_shake_timer = _camera_shake_duration

## Шовковий ААА look-ahead камери з мертвою зоною розвороту (110 px) + адитивне тремтіння камери
func _update_camera_look_ahead(delta: float) -> void:
	if camera == null or not is_instance_valid(camera):
		return

	if camera_look_ahead_px <= 0.5:
		_camera_look_offset_x = 0.0
		_camera_look_vel = 0.0
	else:
		# Перемикаємо напрямок камери лише після реального пробігу в новий бік (ігноруємо тупцювання A↔D на місці)
		if absf(velocity.x) > 35.0:
			var move_dir: float = signf(velocity.x)
			if move_dir == _camera_look_dir:
				_camera_turn_accum_px = 0.0
			else:
				_camera_turn_accum_px += absf(velocity.x) * delta
				if _camera_turn_accum_px >= CAMERA_TURN_DEADZONE_PX:
					_camera_look_dir = move_dir
					_camera_turn_accum_px = 0.0
		else:
			_camera_turn_accum_px = maxf(0.0, _camera_turn_accum_px - 220.0 * delta)

		var target_x: float = _camera_look_dir * camera_look_ahead_px
		var diff: float = target_x - _camera_look_offset_x
		if absf(diff) < 0.25 and absf(_camera_look_vel) < 1.0:
			_camera_look_offset_x = target_x
			_camera_look_vel = 0.0
		else:
			# Плавний S-curve розгін і гальмування з м'якою стелею швидкості (без різких ривків для очей)
			var desired_vel: float = clampf(diff * 2.0, -CAMERA_LOOK_MAX_SPEED, CAMERA_LOOK_MAX_SPEED)
			_camera_look_vel = lerpf(_camera_look_vel, desired_vel, 1.0 - exp(-4.8 * delta))
			_camera_look_offset_x += _camera_look_vel * delta

	var shake_offset: Vector2 = Vector2.ZERO
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and not settings.screen_shake_enabled:
		_camera_shake_timer = 0.0
		_camera_shake_intensity = 0.0
	elif _camera_shake_timer > 0.0:
		_camera_shake_timer = maxf(0.0, _camera_shake_timer - delta)
		var ratio: float = _camera_shake_timer / maxf(0.001, _camera_shake_duration)
		var amp: float = _camera_shake_intensity * ratio * ratio
		_camera_shake_phase += delta * 62.0
		shake_offset = Vector2(
			sin(_camera_shake_phase * 1.13) * amp,
			cos(_camera_shake_phase * 1.47) * amp * 0.72
		)
		if _camera_shake_timer <= 0.0:
			_camera_shake_intensity = 0.0

	camera.offset = Vector2(_camera_look_offset_x + shake_offset.x, shake_offset.y)

## Підключення або автоматичне створення компонента досвіду та рівнів
func _setup_experience_component() -> void:
	experience = get_node_or_null("ExperienceComponent") as ExperienceComponent
	if experience == null:
		experience = ExperienceComponent.new()
		experience.name = "ExperienceComponent"
		experience.stats_component = stats
		experience.health_component = health
		add_child(experience)
	else:
		if experience.stats_component == null:
			experience.stats_component = stats
		if experience.health_component == null:
			experience.health_component = health

	experience.experience_changed.connect(_on_experience_updated)
	experience.level_up.connect(_on_level_up)
	experience.level_up_details.connect(_on_level_up_details)

func _on_experience_updated(current_xp: int, xp_to_next: int) -> void:
	experience_changed.emit(current_xp, xp_to_next)

func _on_level_up(new_level: int, _unspent_points: int) -> void:
	if stats != null:
		var max_mp: float = maxf(1.0, stats.get_stat("max_mana"))
		current_mana = max_mp
		mana_changed.emit(current_mana, max_mp)
	level_changed.emit(new_level)
	AudioManager.play_sfx("level_up")

func _on_level_up_details(new_level: int, gains: Dictionary) -> void:
	level_up_celebration.emit(new_level, gains)

## Підключення або автоматичне створення компонента візуалізації екіпірування на Skeleton2D
func _setup_equipment_visuals() -> void:
	equipment_visuals = get_node_or_null("EquipmentVisuals") as EquipmentVisuals
	if equipment_visuals == null:
		equipment_visuals = EquipmentVisuals.new()
		equipment_visuals.name = "EquipmentVisuals"
		add_child(equipment_visuals)
	equipment_changed.connect(_on_equipment_visuals_sync)
	equipment_visuals.sync_equipment(equipped_items)

func _on_equipment_visuals_sync() -> void:
	if equipment_visuals != null and is_instance_valid(equipment_visuals):
		equipment_visuals.sync_equipment(equipped_items)

## Підключення або автоматичне створення компонента Кодексу / Колекції
func _setup_codex_component() -> void:
	codex = get_node_or_null("CodexComponent") as CodexComponent
	if codex == null:
		codex = CodexComponent.new()
		codex.name = "CodexComponent"
		codex.stats_component = stats
		add_child(codex)
	elif codex.stats_component == null:
		codex.stats_component = stats
	codex.collection_completed.connect(_on_codex_collection_completed)

func _setup_quest_component() -> void:
	quests = get_node_or_null("QuestComponent") as QuestComponent
	if quests == null:
		quests = QuestComponent.new()
		quests.name = "QuestComponent"
		add_child(quests)

func _setup_achievement_component() -> void:
	achievements = get_node_or_null("AchievementComponent") as AchievementComponent
	if achievements == null:
		achievements = AchievementComponent.new()
		achievements.name = "AchievementComponent"
		add_child(achievements)

func _setup_daily_reward_component() -> void:
	daily_rewards = get_node_or_null("DailyRewardComponent") as DailyRewardComponent
	if daily_rewards == null:
		daily_rewards = DailyRewardComponent.new()
		daily_rewards.name = "DailyRewardComponent"
		add_child(daily_rewards)

func _setup_skill_component() -> void:
	skills = get_node_or_null("SkillComponent") as SkillComponent
	if skills == null:
		skills = SkillComponent.new()
		skills.name = "SkillComponent"
		skills.stats_component = stats
		add_child(skills)
	elif skills.stats_component == null:
		skills.stats_component = stats
	skills.skills_updated.connect(_on_skills_updated)
	skills.mastery_leveled_up.connect(_on_weapon_mastery_leveled_up)
	skills.skill_unlocked.connect(_on_skill_unlocked)

func _setup_buff_component() -> void:
	buffs = get_node_or_null("BuffComponent") as BuffComponent
	if buffs == null:
		buffs = BuffComponent.new()
		buffs.name = "BuffComponent"
		buffs.stats_component = stats
		buffs.health_component = health
		add_child(buffs)
	else:
		if buffs.stats_component == null:
			buffs.stats_component = stats
		if buffs.health_component == null:
			buffs.health_component = health

func _setup_mount_component() -> void:
	mount_comp = get_node_or_null("MountComponent") as MountComponent
	if mount_comp == null:
		mount_comp = MountComponent.new()
		mount_comp.name = "MountComponent"
		add_child(mount_comp)
	mount_comp.bind_player(self)
	if not mount_comp.mount_state_changed.is_connected(_forward_mount_state_changed):
		mount_comp.mount_state_changed.connect(_forward_mount_state_changed)

func _forward_mount_state_changed(mounted: bool, m_id: String) -> void:
	mount_state_changed.emit(mounted, m_id)

func is_mounted() -> bool:
	return mount_comp != null and mount_comp.is_mounted

func toggle_mount() -> bool:
	return mount_comp.toggle_mount() if mount_comp != null else false

func mount_by_id(mount_id: String = "") -> bool:
	return mount_comp.mount(mount_id) if mount_comp != null else false

func dismount(silent: bool = false) -> void:
	if mount_comp != null:
		mount_comp.dismount(silent)

func _on_skills_updated() -> void:
	hotbar_updated.emit()

func _on_weapon_mastery_leveled_up(_branch_id: String, new_level: int) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var ui_node: Node = tree.get_first_node_in_group("GameUI")
	if ui_node != null and ui_node.has_method("show_feed_notice"):
		ui_node.call("show_feed_notice", LocalizationManager.tf("SKILL_MASTERY_UP_MSG", [new_level]), UIPalette.GOLD_BRIGHT)

func _on_skill_unlocked(skill: SkillData) -> void:
	if skill == null:
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var ui_node: Node = tree.get_first_node_in_group("GameUI")
	if ui_node != null and ui_node.has_method("show_feed_notice"):
		ui_node.call("show_feed_notice", LocalizationManager.tf("SKILL_UNLOCKED_MSG", [skill.get_localized_title()]), UIPalette.STAT_POSITIVE)

func _setup_inventory_component() -> void:
	inventory_comp = get_node_or_null("InventoryComponent") as InventoryComponent
	if inventory_comp == null:
		inventory_comp = InventoryComponent.new()
		inventory_comp.name = "InventoryComponent"
		add_child(inventory_comp)
	inventory_comp.set_bonus_slots_provider(get_bonus_inventory_slots)
	# Зберігаємо спільне посилання на масиви для 100% зворотної сумісності всіх UI-вікон
	inventory = inventory_comp.items
	hotbar_slots = inventory_comp.hotbar_slots
	if not inventory_comp.inventory_updated.is_connected(_forward_inventory_updated):
		inventory_comp.inventory_updated.connect(_forward_inventory_updated)
	if not inventory_comp.inventory_full.is_connected(notify_inventory_full):
		inventory_comp.inventory_full.connect(notify_inventory_full)
	if not inventory_comp.hotbar_updated.is_connected(_forward_hotbar_updated):
		inventory_comp.hotbar_updated.connect(_forward_hotbar_updated)

func _forward_inventory_updated() -> void:
	inventory_updated.emit()

func _forward_hotbar_updated() -> void:
	hotbar_updated.emit()

func _bind_default_starter_skill_if_hotbar_empty() -> void:
	if inventory_comp != null:
		inventory_comp.bind_default_starter_skill_if_empty(skills)

func _on_codex_collection_completed(_codex_id: String, _title: String, bonus_label: String) -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		settings.rumble_gamepad(0.40, 0.35, 0.18)
	if get_tree().current_scene != null and (settings == null or not settings.hud_hidden):
		DamageNumber.spawn(
			get_tree().current_scene,
			global_position + Vector2(0.0, -240.0),
			LocalizationManager.t("CODEX_PREFIX", "КОДЕКС") + ": " + bonus_label,
			Color(1.0, 0.86, 0.28),
			true
		)

func _bind_ui_settings() -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		settings.settings_changed.connect(_apply_player_ui_settings)
		settings.hud_hidden_changed.connect(_on_hud_hidden_changed)
	_apply_player_ui_settings()

func _exit_tree() -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		if settings.settings_changed.is_connected(_apply_player_ui_settings):
			settings.settings_changed.disconnect(_apply_player_ui_settings)
		if settings.hud_hidden_changed.is_connected(_on_hud_hidden_changed):
			settings.hud_hidden_changed.disconnect(_on_hud_hidden_changed)

func _on_hud_hidden_changed(_hidden: bool) -> void:
	_apply_player_ui_settings()

func _apply_player_ui_settings() -> void:
	if overhead_health_bar == null:
		return
	var settings: GameSettings = GameSettings.get_instance()
	if settings == null:
		overhead_health_bar.visible = true
		return
	overhead_health_bar.visible = (not settings.hud_hidden) and settings.show_overhead_health_bar

func _on_player_damage_taken(final_amount: int, is_critical: bool) -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		settings.rumble_gamepad(0.25, 0.45, 0.12)
	var can_show: bool = settings == null or (not settings.hud_hidden and settings.show_damage_taken)
	if can_show and get_tree().current_scene != null:
		DamageNumber.spawn_damage(get_tree().current_scene, global_position + Vector2(0.0, -210.0), final_amount, is_critical, true)
	if get_tree() != null and get_tree().current_scene != null:
		CombatVFX.spawn_hit_sparks(get_tree().current_scene, global_position + Vector2(0.0, -85.0), is_critical, 0.0)
	AudioManager.play_sfx("hit_crit" if is_critical else "hit_normal")

func _on_player_evaded() -> void:
	AudioManager.play_sfx("evade")
	var settings: GameSettings = GameSettings.get_instance()
	var can_show: bool = settings == null or (not settings.hud_hidden and settings.show_evade_text)
	if can_show and get_tree().current_scene != null:
		DamageNumber.spawn_evade(get_tree().current_scene, global_position + Vector2(0.0, -210.0))

func _on_player_healed(actual_amount: int) -> void:
	var settings: GameSettings = GameSettings.get_instance()
	var can_show: bool = settings == null or (not settings.hud_hidden and settings.show_heal_numbers)
	if can_show and not is_dead and get_tree().current_scene != null:
		DamageNumber.spawn_heal(get_tree().current_scene, global_position + Vector2(0.0, -225.0), actual_amount)

## Нарахування досвіду гравцю
func add_experience(amount: int) -> void:
	if experience != null:
		experience.add_experience(amount)

## Додавання золота гравцю
func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	gold_changed.emit(gold)
	if achievements != null:
		achievements.add_stat("gold_earned", float(amount), self)

## Списання золота гравця (повертає false, якщо коштів недостатньо)
func spend_gold(amount: int) -> bool:
	if amount <= 0 or gold < amount:
		return false
	gold -= amount
	gold_changed.emit(gold)
	return true

## Підрахунок загальної кількості предмета в інвентарі за його ID
func count_item_by_id(item_id: String) -> int:
	return inventory_comp.count_item_by_id(item_id) if inventory_comp != null else 0

## Видалення заданої кількості предмета з інвентарю за його ID
func remove_item_by_id(item_id: String, quantity: int = 1) -> bool:
	return inventory_comp.remove_item_by_id(item_id, quantity) if inventory_comp != null else false

## Серіалізація стану гравця для SaveManager та Steam Cloud
func to_dict() -> Dictionary:
	var inv_array: Array[Dictionary] = inventory_comp.serialize_items() if inventory_comp != null else []

	var equip_dict: Dictionary = {}
	for slot_key: Variant in equipped_items.keys():
		var eq: EquipmentData = equipped_items[slot_key] as EquipmentData
		if eq != null:
			equip_dict[str(slot_key)] = {
				"id": eq.id,
				"enchant_level": eq.enchant_level
			}

	return {
		"position_x": global_position.x,
		"position_y": global_position.y,
		"current_health": health.current_health if health != null else 100.0,
		"current_mana": current_mana,
		"gold": gold,
		"premium_currency": premium_currency,
		"experience": experience.to_dict() if experience != null else {},
		"codex": codex.to_dict() if codex != null else {},
		"quests": quests.to_dict() if quests != null else {},
		"achievements": achievements.to_dict() if achievements != null else {},
		"daily_rewards": daily_rewards.to_dict() if daily_rewards != null else {},
		"skills": skills.to_dict() if skills != null else {},
		"buffs": buffs.to_dict() if buffs != null else {},
		"inventory": inv_array,
		"equipped_items": equip_dict,
		"hotbar_slots": inventory_comp.serialize_hotbar() if inventory_comp != null else [],
		"pet_id": active_pet_id,
		"pet_summoned": is_pet_summoned,
		"mounts": mount_comp.to_dict() if mount_comp != null else {}
	}

## Відновлення стану гравця зі збереження
func from_dict(data: Dictionary) -> void:
	global_position = Vector2(
		float(data.get("position_x", spawn_point.x)),
		float(data.get("position_y", spawn_point.y))
	)
	_last_tracked_pos_x = global_position.x
	_pending_walk_px = 0.0
	snap_camera_immediately()
	gold = maxi(0, int(data.get("gold", 0)))
	gold_changed.emit(gold)
	premium_currency = maxi(0, int(data.get("premium_currency", 0)))
	premium_currency_changed.emit(premium_currency)

	var exp_data: Variant = data.get("experience", {})
	if experience != null and exp_data is Dictionary:
		experience.from_dict(exp_data as Dictionary)

	var codex_data: Variant = data.get("codex", {})
	if codex != null and codex_data is Dictionary:
		codex.from_dict(codex_data as Dictionary)

	var quests_data: Variant = data.get("quests", {})
	if quests != null and quests_data is Dictionary:
		quests.from_dict(quests_data as Dictionary)

	var ach_data: Variant = data.get("achievements", {})
	if achievements != null and ach_data is Dictionary:
		achievements.from_dict(ach_data as Dictionary)

	var daily_data: Variant = data.get("daily_rewards", {})
	if daily_rewards != null and daily_data is Dictionary:
		daily_rewards.from_dict(daily_data as Dictionary)

	var skills_data: Variant = data.get("skills", {})
	if skills != null and skills_data is Dictionary:
		skills.from_dict(skills_data as Dictionary)

	var buffs_data: Variant = data.get("buffs", {})
	if buffs != null and buffs_data is Dictionary:
		buffs.from_dict(buffs_data as Dictionary)

	var mounts_data: Variant = data.get("mounts", {})
	if mount_comp != null and mounts_data is Dictionary:
		mount_comp.from_dict(mounts_data as Dictionary)

	var item_db: ItemDB = GameDB.items
	if inventory_comp != null:
		inventory_comp.deserialize_items(data.get("inventory", []))

	for slot_key: Variant in equipped_items.keys().duplicate():
		unequip_slot(int(slot_key))

	var saved_eq: Variant = data.get("equipped_items", {})
	if saved_eq is Dictionary and item_db != null:
		var eq_dict: Dictionary = saved_eq as Dictionary
		for slot_key: Variant in eq_dict.keys():
			var raw_eq: Variant = eq_dict[slot_key]
			var item_id: String = ""
			var ench_lvl: int = 0
			if raw_eq is Dictionary:
				var raw_dict: Dictionary = raw_eq as Dictionary
				item_id = str(raw_dict.get("id", ""))
				ench_lvl = clampi(int(raw_dict.get("enchant_level", 0)), 0, EquipmentData.MAX_ENCHANT_LEVEL)
			else:
				item_id = str(raw_eq)
			var created_item: ItemData = item_db.create_item(item_id, 1)
			if created_item is EquipmentData:
				var eq_inst: EquipmentData = created_item as EquipmentData
				eq_inst.enchant_level = ench_lvl
				equip_item(eq_inst, int(slot_key))

	if inventory_comp != null:
		inventory_comp.deserialize_hotbar(data.get("hotbar_slots", []))

	active_pet_id = str(data.get("pet_id", "pet_0001"))
	if active_pet_id.is_empty():
		active_pet_id = "pet_0001"
	is_pet_summoned = bool(data.get("pet_summoned", true))
	call_deferred("_sync_pet_companion")

	# Відновлюємо точні ХП та МП ПІСЛЯ застосування рівня, Кодексу, бафів і спорядження,
	# щоб шкали не падали до стартових значень 1-го рівня (і не мигала регенерація при вході)
	if stats != null:
		var final_max_hp: float = maxf(1.0, stats.get_stat("max_health"))
		if health != null:
			var saved_hp: float = float(data.get("current_health", final_max_hp)) if data.has("current_health") else final_max_hp
			health.set_current_health(clampf(saved_hp, 1.0, final_max_hp))
			if _overhead_hp_trail != null:
				_overhead_hp_trail.snap_to(health.current_health, final_max_hp)
		var final_max_mp: float = maxf(1.0, stats.get_stat("max_mana"))
		var saved_mp: float = float(data.get("current_mana", final_max_mp)) if data.has("current_mana") else final_max_mp
		current_mana = clampf(saved_mp, 0.0, final_max_mp)
		mana_changed.emit(current_mana, final_max_mp)

## Програмна прив'язка клавіш A та D до стандартних дій руху вліво/вправо
func _ensure_movement_inputs() -> void:
	var key_a: InputEventKey = InputEventKey.new()
	key_a.physical_keycode = KEY_A
	if not InputMap.action_has_event("ui_left", key_a):
		InputMap.action_add_event("ui_left", key_a)
		
	var key_d: InputEventKey = InputEventKey.new()
	key_d.physical_keycode = KEY_D
	if not InputMap.action_has_event("ui_right", key_d):
		InputMap.action_add_event("ui_right", key_d)

	if not InputMap.has_action("pickup_loot"):
		InputMap.add_action("pickup_loot")
	if InputMap.action_get_events("pickup_loot").is_empty():
		var key_f: InputEventKey = InputEventKey.new()
		key_f.physical_keycode = KEY_F
		InputMap.action_add_event("pickup_loot", key_f)

## Повертає true, якщо герой зараз зайнятий іншою дією (атака, збір ресурсу або підбір)
func is_busy_with_action() -> bool:
	return is_dead or is_attacking or is_gathering or _pickup_action_lock_timer > 0.0

## Розпочинає дію збору ресурсу (блокує інші дії до завершення або переривання рухом)
func begin_gathering(resource_node: Node) -> bool:
	if resource_node == null or is_busy_with_action():
		return false
	if is_mounted():
		dismount(false)
	is_gathering = true
	_active_gather_node = resource_node
	velocity.x = 0.0
	if resource_node is Node2D and visuals != null:
		var dir_to_node: float = (resource_node as Node2D).global_position.x - global_position.x
		if absf(dir_to_node) > 4.0:
			var sy: float = absf(visuals.scale.y)
			visuals.scale.x = sy if dir_to_node > 0.0 else -sy
			if sword_area != null:
				sword_area.scale.x = 1.0 if dir_to_node > 0.0 else -1.0
	return true

## Коректно завершує дію збору ресурсу
func end_gathering(resource_node: Node = null) -> void:
	if resource_node == null or _active_gather_node == resource_node:
		is_gathering = false
		_active_gather_node = null

## Перериває поточний збір ресурсу (при русі A/D, отриманні удару або смерті)
func cancel_gathering() -> void:
	if not is_gathering:
		return
	var node_ref: Node = _active_gather_node
	is_gathering = false
	_active_gather_node = null
	if node_ref != null and is_instance_valid(node_ref) and node_ref.has_method("cancel_gathering"):
		node_ref.call("cancel_gathering")

## Перевіряє, чи лежить поруч лут, доступний для підбору (для контекстної кнопки на мобільних)
func has_nearby_loot() -> bool:
	if get_tree() == null:
		return false
	for node: Node in get_tree().get_nodes_in_group("Loot"):
		if not (node is LootBag):
			continue
		var loot: LootBag = node as LootBag
		if is_instance_valid(loot) and loot.can_be_collected() and absf(loot.global_position.x - global_position.x) <= LOOT_PICKUP_RANGE:
			return true
	return false

## Додавання предмета в інвентар (делегує в InventoryComponent)
func add_item(new_item: ItemData) -> int:
	return inventory_comp.add_item(new_item) if inventory_comp != null else 0

## Кількість вільних слотів сумки (база 32 + бонуси спорядження − зайняті)
func get_free_inventory_slots() -> int:
	return inventory_comp.get_free_slots() if inventory_comp != null else 0

## Скільки штук цього предмета можна додати зараз (з урахуванням неповних стаків і вільних слотів)
func get_addable_quantity(item: ItemData, extra_free_slots: int = 0) -> int:
	return inventory_comp.get_addable_quantity(item, extra_free_slots) if inventory_comp != null else 0

## Перевіряє, чи ПОВНІСТЮ помістяться всі вказані предмети разом (крафт, розбирання, нагороди, покупка)
func can_fit_items(items: Array[ItemData], extra_free_slots: int = 0) -> bool:
	return inventory_comp.can_fit_items(items, extra_free_slots) if inventory_comp != null else false

## Кількість окремих стаків (слотів) предмета з цим ID у сумці
func count_item_stacks_by_id(item_id: String) -> int:
	return inventory_comp.count_item_stacks_by_id(item_id) if inventory_comp != null else 0

## Показує на HUD повідомлення «Сумка повна» (з паузою між повторами) та сповіщає сигналом
func notify_inventory_full() -> void:
	var now_msec: int = Time.get_ticks_msec()
	if now_msec - _last_inventory_full_notice_msec < INVENTORY_FULL_NOTICE_COOLDOWN_MSEC:
		return
	_last_inventory_full_notice_msec = now_msec
	inventory_full.emit()
	AudioManager.play_sfx("bag_full")
	var tree: SceneTree = get_tree()
	if tree != null:
		var ui_node: Node = tree.get_first_node_in_group("GameUI")
		if ui_node != null and ui_node.has_method("show_inventory_full_notice"):
			ui_node.call("show_inventory_full_notice")

## Синхронізація максимального ХП та МП при зміні екіпірування або характеристик
func _on_stats_recalculated() -> void:
	if stats == null or health == null:
		return
	var max_hp: float = maxf(1.0, stats.get_stat("max_health"))
	if health.current_health > max_hp:
		health.current_health = max_hp
	if overhead_health_bar != null:
		overhead_health_bar.max_value = max_hp
		overhead_health_bar.value = health.current_health
	health_changed.emit(health.current_health)

	var max_mp: float = maxf(1.0, stats.get_stat("max_mana"))
	current_mana = clampf(current_mana, 0.0, max_mp)
	mana_changed.emit(current_mana, max_mp)

## Витрата мани (для майбутніх умінь та заклять)
func spend_mana(amount: float) -> bool:
	if amount <= 0.0 or current_mana < amount:
		return false
	current_mana -= amount
	var max_mp: float = maxf(1.0, stats.get_stat("max_mana")) if stats != null else 100.0
	mana_changed.emit(current_mana, max_mp)
	return true

## Відновлення мани (зіллям, відпочинком або в Адмін-панелі)
func restore_mana(amount: float) -> void:
	if amount <= 0.0 or stats == null:
		return
	var max_mp: float = maxf(1.0, stats.get_stat("max_mana"))
	current_mana = minf(max_mp, current_mana + amount)
	mana_changed.emit(current_mana, max_mp)

## Задає горизонтальний напрямок руху від сенсорного керування (Android / iOS)
func set_touch_move_axis(axis: float) -> void:
	_touch_move_axis = clampf(axis, -1.0, 1.0)

## Нарахування преміум-валюти (тимчасово)
func add_premium_currency(amount: int) -> void:
	if amount <= 0:
		return
	premium_currency += amount
	premium_currency_changed.emit(premium_currency)

## Списання преміум-валюти
func spend_premium_currency(amount: int) -> bool:
	if amount <= 0 or premium_currency < amount:
		return false
	premium_currency -= amount
	premium_currency_changed.emit(premium_currency)
	return true

## Назавжди видаляє обрані предмети з інвентарю (кошик) і повертає кількість видалених слотів
func delete_inventory_items(indices: Array[int]) -> int:
	return inventory_comp.delete_items(indices) if inventory_comp != null else 0

## Видаляє задану кількість штук із конкретного стаку інвентарю (або весь слот, якщо qty >= quantity)
func delete_inventory_item_quantity(inventory_index: int, qty_to_delete: int) -> int:
	return inventory_comp.delete_item_quantity(inventory_index, qty_to_delete) if inventory_comp != null else 0

## Повертає одягнений предмет у сумісному слоті для картки порівняння
func get_equipped_for_comparison(eq: EquipmentData) -> EquipmentData:
	if eq == null:
		return null
	if EquipmentData.is_ring_slot(eq.slot_type):
		if equipped_items.has(EquipmentData.EquipmentSlot.ACCESSORY):
			return equipped_items[EquipmentData.EquipmentSlot.ACCESSORY] as EquipmentData
		if equipped_items.has(EquipmentData.EquipmentSlot.RING_2):
			return equipped_items[EquipmentData.EquipmentSlot.RING_2] as EquipmentData
		return null
	if EquipmentData.is_earring_slot(eq.slot_type):
		if equipped_items.has(EquipmentData.EquipmentSlot.EARRING_1):
			return equipped_items[EquipmentData.EquipmentSlot.EARRING_1] as EquipmentData
		if equipped_items.has(EquipmentData.EquipmentSlot.EARRING_2):
			return equipped_items[EquipmentData.EquipmentSlot.EARRING_2] as EquipmentData
		return null
	if EquipmentData.is_rune_slot(eq.slot_type):
		var rune_slots: Array[int] = [
			EquipmentData.EquipmentSlot.RUNE_1,
			EquipmentData.EquipmentSlot.RUNE_2,
			EquipmentData.EquipmentSlot.RUNE_3,
			EquipmentData.EquipmentSlot.RUNE_4
		]
		for r_slot: int in rune_slots:
			if equipped_items.has(r_slot):
				return equipped_items[r_slot] as EquipmentData
		return null
	return equipped_items.get(eq.slot_type) as EquipmentData

## Повертає одягнену дворучну зброю (якщо вона займає обидві руки), інакше null
func get_two_handed_weapon() -> EquipmentData:
	if equipped_items.has(EquipmentData.EquipmentSlot.WEAPON):
		var wpn: EquipmentData = equipped_items[EquipmentData.EquipmentSlot.WEAPON] as EquipmentData
		if wpn != null and wpn.is_two_handed:
			return wpn
	return null

## Повертає кількість додаткових слотів інвентарю від поточного спорядження
func get_bonus_inventory_slots() -> int:
	var bonus: int = 0
	for slot_key: Variant in equipped_items.keys():
		var eq: EquipmentData = equipped_items[slot_key] as EquipmentData
		if eq != null and eq.bonus_inventory_slots > 0:
			bonus += eq.bonus_inventory_slots
	return bonus

## Повертає поточну кількість відкритих слотів інвентарю: база 32 + бонуси спорядження (сумка сама НЕ росте від предметів)
func get_max_inventory_slots() -> int:
	return mini(TOTAL_DISPLAY_SLOTS, BASE_INVENTORY_SLOTS + get_bonus_inventory_slots())

## Повертає загальну кількість відображуваних клітинок (відкриті + закриті із замочком для скролу)
func get_total_display_inventory_slots() -> int:
	return maxi(TOTAL_DISPLAY_SLOTS, get_max_inventory_slots())

## Переставляння або обмін двох предметів у сумці (Drag & Drop)
func swap_inventory_items(from_index: int, to_index: int) -> bool:
	return inventory_comp.swap_items(from_index, to_index) if inventory_comp != null else false

## Одягання предмета на конкретний слот екіпірування (або автоматично у вільний сумісний слот, якщо target_slot == -1)
func equip_from_inventory_to_slot(inventory_index: int, target_slot: int = -1) -> bool:
	if inventory_index < 0 or inventory_index >= inventory.size():
		return false
	var item: ItemData = inventory[inventory_index]
	if not (item is EquipmentData):
		return false
	var eq: EquipmentData = item as EquipmentData
	if target_slot >= 0 and not eq.can_fit_in_slot(target_slot):
		return false
	return _equip_from_inventory_internal(inventory_index, target_slot)

## Визначає цільовий слот (для перснів, сережок і рун автоматично шукає перший вільний слот; дворучна зброя завжди йде в WEAPON)
func _resolve_equip_slot(eq: EquipmentData, preferred_slot: int = -1) -> int:
	if eq.is_two_handed and eq.slot_type == EquipmentData.EquipmentSlot.WEAPON:
		return EquipmentData.EquipmentSlot.WEAPON
	if preferred_slot >= 0 and eq.can_fit_in_slot(preferred_slot):
		return preferred_slot
	if EquipmentData.is_ring_slot(eq.slot_type):
		if not equipped_items.has(EquipmentData.EquipmentSlot.ACCESSORY):
			return EquipmentData.EquipmentSlot.ACCESSORY
		if not equipped_items.has(EquipmentData.EquipmentSlot.RING_2):
			return EquipmentData.EquipmentSlot.RING_2
		return EquipmentData.EquipmentSlot.ACCESSORY
	if EquipmentData.is_earring_slot(eq.slot_type):
		if not equipped_items.has(EquipmentData.EquipmentSlot.EARRING_1):
			return EquipmentData.EquipmentSlot.EARRING_1
		if not equipped_items.has(EquipmentData.EquipmentSlot.EARRING_2):
			return EquipmentData.EquipmentSlot.EARRING_2
		return EquipmentData.EquipmentSlot.EARRING_1
	if EquipmentData.is_rune_slot(eq.slot_type):
		var rune_slots: Array[int] = [
			EquipmentData.EquipmentSlot.RUNE_1,
			EquipmentData.EquipmentSlot.RUNE_2,
			EquipmentData.EquipmentSlot.RUNE_3,
			EquipmentData.EquipmentSlot.RUNE_4
		]
		for r_slot: int in rune_slots:
			if not equipped_items.has(r_slot):
				return r_slot
		return EquipmentData.EquipmentSlot.RUNE_1
	return eq.slot_type

## Ущільнення стаків і двостороннє сортування інвентарю (0=Рідкість, 1=Тип, 2=Назва, 3=Ціна, 4=Кількість)
func sort_inventory(sort_mode: int, descending: bool = true) -> void:
	if inventory_comp != null:
		inventory_comp.sort_items(sort_mode, descending)

## Одягання предмета з інвентарю зі зворотним перенесенням попереднього у сумку
func equip_from_inventory(inventory_index: int) -> bool:
	return _equip_from_inventory_internal(inventory_index, -1)

func _equip_from_inventory_internal(inventory_index: int, preferred_slot: int) -> bool:
	if inventory_index < 0 or inventory_index >= inventory.size():
		return false

	var item: ItemData = inventory[inventory_index]
	if not (item is EquipmentData):
		return false

	var equip_data: EquipmentData = item as EquipmentData
	var slot: int = _resolve_equip_slot(equip_data, preferred_slot)
	var previous_equip: EquipmentData = null
	if equipped_items.has(slot) and equipped_items[slot] is EquipmentData:
		previous_equip = equipped_items[slot] as EquipmentData

	# Дворучна зброя додатково знімає щит із Лівої руки; щит у Ліву руку знімає дворучну зброю з Правої руки
	var extra_unequip_slot: int = -1
	var extra_previous: EquipmentData = null
	if equip_data.is_two_handed and slot == EquipmentData.EquipmentSlot.WEAPON:
		if equipped_items.has(EquipmentData.EquipmentSlot.OFFHAND) and equipped_items[EquipmentData.EquipmentSlot.OFFHAND] is EquipmentData:
			extra_unequip_slot = EquipmentData.EquipmentSlot.OFFHAND
			extra_previous = equipped_items[extra_unequip_slot] as EquipmentData
	elif slot == EquipmentData.EquipmentSlot.OFFHAND:
		var two_h: EquipmentData = get_two_handed_weapon()
		if two_h != null:
			extra_unequip_slot = EquipmentData.EquipmentSlot.WEAPON
			extra_previous = two_h

	# Перевіряємо, щоб після заміни (включно зі зняттям другої руки та зміною бонусних слотів) сумка не переповнилась
	var prev_bonus: int = (maxi(0, previous_equip.bonus_inventory_slots) if previous_equip != null else 0) + (maxi(0, extra_previous.bonus_inventory_slots) if extra_previous != null else 0)
	var next_bonus: int = maxi(0, equip_data.bonus_inventory_slots)
	var returned_count: int = (1 if previous_equip != null else 0) + (1 if extra_previous != null else 0)
	var capacity_after: int = mini(TOTAL_DISPLAY_SLOTS, BASE_INVENTORY_SLOTS + get_bonus_inventory_slots() - prev_bonus + next_bonus)
	var size_after: int = inventory.size() - 1 + returned_count
	if size_after > capacity_after:
		notify_inventory_full()
		return false

	inventory.remove_at(inventory_index)
	if extra_unequip_slot >= 0:
		unequip_slot(extra_unequip_slot)
	equip_item(equip_data, slot)

	if previous_equip != null:
		inventory.append(previous_equip)
	if extra_previous != null:
		inventory.append(extra_previous)

	inventory_updated.emit()
	return true

## Зняття одягненого предмета зі слота назад у інвентар
func unequip_to_inventory(slot: int) -> bool:
	var target_slot: int = slot
	# Клік по Лівій руці, коли вона зайнята дворучною зброєю, знімає цю дворучну зброю
	if target_slot == EquipmentData.EquipmentSlot.OFFHAND and not equipped_items.has(target_slot) and get_two_handed_weapon() != null:
		target_slot = EquipmentData.EquipmentSlot.WEAPON
	if not equipped_items.has(target_slot):
		return false

	var removed_equip: EquipmentData = equipped_items[target_slot] as EquipmentData
	if removed_equip != null:
		# Місткість після зняття (якщо річ сама розширювала сумку — вона зменшиться)
		var capacity_after: int = BASE_INVENTORY_SLOTS + get_bonus_inventory_slots() - maxi(0, removed_equip.bonus_inventory_slots)
		if inventory.size() + 1 > capacity_after:
			notify_inventory_full()
			return false
	unequip_slot(target_slot)
	if removed_equip != null:
		inventory.append(removed_equip)
		inventory_updated.emit()
	return true

## Використання витратного предмета з інвентарю (зілля здоров'я, зілля мани, їжа тощо)
func use_consumable_from_inventory(inventory_index: int) -> bool:
	if inventory_index < 0 or inventory_index >= inventory.size():
		return false

	var item: ItemData = inventory[inventory_index]
	if item == null or item.type != ItemData.ItemType.CONSUMABLE:
		return false

	if health == null or stats == null or is_dead:
		return false

	if get_item_cooldown_remaining(item.id) > 0.0:
		return false

	# 1. Їжа та алхімічні еліксири накладають тимчасовий баф (відображається в HUDBuffBar)
	if buffs != null and BuffComponent.is_buff_consumable(item.id):
		if not buffs.apply_consumable_buff(item):
			return false
		var settings_b: GameSettings = GameSettings.get_instance()
		if (settings_b == null or not settings_b.hud_hidden) and get_tree() != null and get_tree().current_scene != null:
			DamageNumber.spawn(get_tree().current_scene, global_position + Vector2(0.0, -230.0), "✦ " + item.get_localized_name(), UIPalette.GOLD_BRIGHT, false)
	else:
		var is_mana_potion: bool = item.id == "con_0004" or item.id.to_lower().contains("mana") or item.id.to_lower().contains("_mp")
		if is_mana_potion:
			var max_mp: float = maxf(1.0, stats.get_stat("max_mana"))
			if current_mana >= max_mp - 0.5:
				return false
			var mana_amount: float = maxf(35.0, max_mp * 0.35)
			var prev_mp: float = current_mana
			restore_mana(mana_amount)
			var gained_mp: int = int(roundf(current_mana - prev_mp))
			var settings: GameSettings = GameSettings.get_instance()
			if gained_mp > 0 and (settings == null or (not settings.hud_hidden and settings.show_heal_numbers)) and get_tree() != null and get_tree().current_scene != null:
				DamageNumber.spawn_mana(get_tree().current_scene, global_position + Vector2(0.0, -225.0), gained_mp)
		else:
			var max_hp: float = maxf(1.0, stats.get_stat("max_health"))
			if health.current_health >= max_hp:
				return false
			# Базове лікування для зілля (35% макс. ХП, мінімум 50 ХП)
			var heal_amount: float = maxf(50.0, max_hp * 0.35)
			health.heal(heal_amount)

	item.quantity -= 1
	if item.quantity <= 0:
		inventory.remove_at(inventory_index)

	_start_item_cooldown(item.id, POTION_COOLDOWN_SECONDS)
	AudioManager.play_sfx("potion_drink")
	inventory_updated.emit()
	hotbar_updated.emit()
	return true

# ==============================================================================
# ПАНЕЛЬ ШВИДКОГО ДОСТУПУ (HOTBAR 1–6: делегує керування в InventoryComponent)
# ==============================================================================
func _ensure_hotbar_initialized() -> void:
	if inventory_comp != null:
		inventory_comp.ensure_hotbar_initialized()

func get_hotbar_slot(slot_idx: int) -> Dictionary:
	return inventory_comp.get_hotbar_slot(slot_idx) if inventory_comp != null else {}

func set_hotbar_item(slot_idx: int, item_id: String) -> bool:
	return inventory_comp.set_hotbar_item(slot_idx, item_id) if inventory_comp != null else false

func set_hotbar_skill(slot_idx: int, skill_id: String) -> bool:
	return inventory_comp.set_hotbar_skill(slot_idx, skill_id, skills) if inventory_comp != null else false

func assign_skill_to_first_free_hotbar_slot(skill_id: String) -> int:
	return inventory_comp.assign_skill_to_first_free_slot(skill_id, skills) if inventory_comp != null else -1

func assign_item_to_first_free_hotbar_slot(item_id: String) -> int:
	return inventory_comp.assign_item_to_first_free_slot(item_id) if inventory_comp != null else -1

func swap_hotbar_slots(from_idx: int, to_idx: int) -> void:
	if inventory_comp != null:
		inventory_comp.swap_hotbar_slots(from_idx, to_idx)

func clear_hotbar_slot(slot_idx: int) -> void:
	if inventory_comp != null:
		inventory_comp.clear_hotbar_slot(slot_idx)

func is_hotbar_slot_auto(slot_idx: int) -> bool:
	return inventory_comp.is_hotbar_slot_auto(slot_idx) if inventory_comp != null else false

func toggle_hotbar_slot_auto(slot_idx: int) -> bool:
	return inventory_comp.toggle_hotbar_slot_auto(slot_idx) if inventory_comp != null else false

func use_hotbar_slot(slot_idx: int, allow_buffer: bool = true) -> bool:
	_ensure_hotbar_initialized()
	if slot_idx < 0 or slot_idx >= HOTBAR_SLOT_COUNT or is_dead:
		return false
	var entry: Dictionary = hotbar_slots[slot_idx]
	var kind: String = str(entry.get("kind", ""))
	var target_id: String = str(entry.get("id", ""))
	if target_id.is_empty():
		return false

	if kind == "skill":
		if cast_skill(target_id):
			return true
		if allow_buffer and not is_gathering and skills != null and GameDB.skills != null and skills.is_skill_unlocked(target_id):
			var sk: SkillData = GameDB.skills.get_skill(target_id)
			if sk != null and current_mana >= sk.mana_cost:
				var rem_cd: float = skills.get_cooldown_remaining(target_id)
				if (is_attacking or _pickup_action_lock_timer > 0.0) and rem_cd <= INPUT_BUFFER_WINDOW_SEC:
					_buffered_hotbar_slot = slot_idx
					_buffered_hotbar_timer = INPUT_BUFFER_WINDOW_SEC
				elif not is_busy_with_action() and rem_cd > 0.0 and rem_cd <= INPUT_BUFFER_WINDOW_SEC:
					_buffered_hotbar_slot = slot_idx
					_buffered_hotbar_timer = INPUT_BUFFER_WINDOW_SEC
		return false

	if kind != "item":
		return false
	if get_item_cooldown_remaining(target_id) > 0.0:
		return false

	for i: int in range(inventory.size()):
		var inv_item: ItemData = inventory[i]
		if inv_item != null and inv_item.id == target_id:
			return use_consumable_from_inventory(i)
	return false

## Застосування активної навички зброї (витрачає MP, запускає кулдаун, VFX та дає досвід майстерності)
func cast_skill(skill_id: String) -> bool:
	if is_busy_with_action() or skills == null or GameDB.skills == null:
		return false
	if not skills.is_skill_unlocked(skill_id):
		return false
	var skill: SkillData = GameDB.skills.get_skill(skill_id)
	if skill == null:
		return false
	if skills.get_cooldown_remaining(skill_id) > 0.0:
		return false

	if is_mounted() and skill.skill_type != SkillData.SkillType.BUFF:
		dismount(false)

	if current_mana < skill.mana_cost:
		AudioManager.play_sfx("bag_full")
		if get_tree() != null and get_tree().current_scene != null:
			DamageNumber.spawn(get_tree().current_scene, global_position + Vector2(0.0, -220.0), LocalizationManager.t("SKILL_NO_MANA"), Color(0.48, 0.76, 1.0), false)
		return false

	if skill.mana_cost > 0.0:
		spend_mana(skill.mana_cost)

	var rank: int = skills.get_skill_rank(skill_id)
	var cdr: float = stats.get_stat("cooldown_reduction") if stats != null else 0.0
	var cd_sec: float = skill.get_effective_cooldown(rank, cdr)
	skills.start_cooldown(skill_id, cd_sec)

	match skill.skill_type:
		SkillData.SkillType.HEAVY_STRIKE:
			_execute_heavy_strike_skill(skill, rank)
		SkillData.SkillType.WHIRLWIND:
			_execute_whirlwind_skill(skill, rank)
		SkillData.SkillType.BUFF:
			_execute_buff_skill(skill, rank)
		SkillData.SkillType.DASH_STRIKE:
			_execute_dash_strike_skill(skill, rank)

	hotbar_updated.emit()
	return true

func _get_facing_dir() -> float:
	if visuals != null and visuals.scale.x < 0.0:
		return -1.0
	return 1.0

func _face_direction(dir_x: float) -> void:
	if is_zero_approx(dir_x) or visuals == null:
		return
	var current_scale_y: float = absf(visuals.scale.y)
	if dir_x > 0.0:
		visuals.scale.x = current_scale_y
		if sword_area != null:
			sword_area.scale.x = 1.0
		update_ik_flip(false)
	else:
		visuals.scale.x = -current_scale_y
		if sword_area != null:
			sword_area.scale.x = -1.0
		update_ik_flip(false)

func _clear_input_buffers() -> void:
	_buffered_attack_timer = 0.0
	_buffered_attack_face_dir = 0.0
	_buffered_hotbar_slot = -1
	_buffered_hotbar_timer = 0.0

func _deal_skill_damage_to_enemy(enemy: Enemy, skill: SkillData, rank: int) -> void:
	if enemy == null or not is_instance_valid(enemy) or enemy.is_dead:
		return
	var base_dmg: float = stats.get_stat("physical_damage") if stats != null else 10.0
	var crit_chance: float = (stats.get_stat("critical_chance") if stats != null else 0.05) + skill.crit_bonus
	var crit_mult: float = stats.get_stat("critical_multiplier") if stats != null else 1.5
	var life_steal: float = stats.get_stat("life_steal") if stats != null else 0.0

	var is_crit: bool = randf() < clampf(crit_chance, 0.0, 1.0)
	var mult: float = skill.get_scaled_damage_mult(rank)
	var final_dmg: float = base_dmg * mult * (crit_mult if is_crit else 1.0)
	var data: DamageData = DamageData.new(final_dmg, self, GameEnums.DamageType.PHYSICAL)
	data.is_critical = is_crit
	enemy.take_damage(data)
	add_camera_shake(6.0 if is_crit else 3.8, 0.16)
	if life_steal > 0.0 and health != null:
		health.heal(final_dmg * life_steal)
	if skills != null:
		skills.add_mastery_xp(skill.weapon_branch, 6)

func _execute_heavy_strike_skill(skill: SkillData, rank: int) -> void:
	is_attacking = true
	AudioManager.play_sfx("sword_swing")
	var dir_x: float = _get_facing_dir()
	if weapon_sprite != null:
		weapon_sprite.show()
	if animation_player != null and animation_player.has_animation("attack"):
		animation_player.speed_scale = 1.25
		animation_player.play("attack")
	await get_tree().create_timer(0.10).timeout
	if not is_instance_valid(self):
		return

	if get_tree().current_scene != null:
		CombatVFX.spawn_skill_slash(get_tree().current_scene, global_position, dir_x, false)
	var hit_any: bool = false
	for node: Node in get_tree().get_nodes_in_group("Enemy"):
		if not (node is Enemy):
			continue
		var enemy: Enemy = node as Enemy
		if not is_instance_valid(enemy) or enemy.is_dead:
			continue
		var dx: float = (enemy.global_position.x - global_position.x) * dir_x
		var half_w: float = enemy.get_body_half_width()
		if dx >= -half_w * 0.4 and dx <= skill.range_px + half_w:
			_deal_skill_damage_to_enemy(enemy, skill, rank)
			hit_any = true
	if hit_any:
		AudioManager.play_sfx("hit_crit")
	if weapon_sprite != null:
		weapon_sprite.hide()
	await get_tree().create_timer(0.24).timeout
	if is_instance_valid(self):
		is_attacking = false

func _execute_whirlwind_skill(skill: SkillData, rank: int) -> void:
	is_attacking = true
	AudioManager.play_sfx("sword_swing")
	if weapon_sprite != null:
		weapon_sprite.show()
	if animation_player != null and animation_player.has_animation("attack"):
		animation_player.speed_scale = 1.6
		animation_player.play("attack")
	await get_tree().create_timer(0.08).timeout
	if not is_instance_valid(self):
		return

	if get_tree().current_scene != null:
		CombatVFX.spawn_skill_slash(get_tree().current_scene, global_position, _get_facing_dir(), true)
	var hit_any: bool = false
	for node: Node in get_tree().get_nodes_in_group("Enemy"):
		if not (node is Enemy):
			continue
		var enemy: Enemy = node as Enemy
		if not is_instance_valid(enemy) or enemy.is_dead:
			continue
		var dist_x: float = absf(enemy.global_position.x - global_position.x)
		if dist_x <= skill.range_px + enemy.get_body_half_width():
			_deal_skill_damage_to_enemy(enemy, skill, rank)
			hit_any = true
	if hit_any:
		AudioManager.play_sfx("hit_crit")
	if weapon_sprite != null:
		weapon_sprite.hide()
	await get_tree().create_timer(0.28).timeout
	if is_instance_valid(self):
		is_attacking = false

func _execute_buff_skill(skill: SkillData, rank: int) -> void:
	skills.apply_skill_buff(skill, rank)
	AudioManager.play_sfx("quest_complete")
	if get_tree().current_scene != null:
		CombatVFX.spawn_skill_warcry(get_tree().current_scene, global_position)
		DamageNumber.spawn(get_tree().current_scene, global_position + Vector2(0.0, -230.0), "⚔ " + skill.get_localized_title().to_upper() + "!", UIPalette.GOLD_BRIGHT, true)
	skills.add_mastery_xp(skill.weapon_branch, 5)

func _execute_dash_strike_skill(skill: SkillData, rank: int) -> void:
	is_attacking = true
	AudioManager.play_sfx("sword_swing")
	var dir_x: float = _get_facing_dir()
	var start_pos: Vector2 = global_position
	var max_x: float = float(camera.limit_right - 40) if camera != null else 11960.0
	var target_x: float = clampf(start_pos.x + dir_x * skill.range_px, 48.0, maxf(48.0, max_x))
	var end_pos: Vector2 = Vector2(target_x, start_pos.y)

	if get_tree().current_scene != null:
		CombatVFX.spawn_skill_dash_trail(get_tree().current_scene, start_pos, end_pos)

	var tw: Tween = create_tween()
	tw.tween_property(self, "global_position:x", target_x, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	if not is_instance_valid(self):
		return

	var min_x: float = minf(start_pos.x, target_x) - 35.0
	var hi_x: float = maxf(start_pos.x, target_x) + 35.0
	var hit_any: bool = false
	for node: Node in get_tree().get_nodes_in_group("Enemy"):
		if not (node is Enemy):
			continue
		var enemy: Enemy = node as Enemy
		if not is_instance_valid(enemy) or enemy.is_dead:
			continue
		var hw: float = enemy.get_body_half_width()
		if enemy.global_position.x + hw >= min_x and enemy.global_position.x - hw <= hi_x:
			_deal_skill_damage_to_enemy(enemy, skill, rank)
			hit_any = true
	if hit_any:
		AudioManager.play_sfx("hit_crit")
	await get_tree().create_timer(0.14).timeout
	if is_instance_valid(self):
		is_attacking = false

func _start_item_cooldown(item_id: String, duration: float) -> void:
	if inventory_comp != null:
		inventory_comp.start_item_cooldown(item_id, duration)

func get_item_cooldown_remaining(item_id: String) -> float:
	return inventory_comp.get_item_cooldown_remaining(item_id) if inventory_comp != null else 0.0

func get_item_cooldown_duration(item_id: String) -> float:
	return inventory_comp.get_item_cooldown_duration(item_id) if inventory_comp != null else POTION_COOLDOWN_SECONDS

func has_active_hotbar_cooldowns() -> bool:
	var has_item_cd: bool = inventory_comp != null and inventory_comp.has_active_item_cooldowns()
	return has_item_cd or (skills != null and skills.has_active_cooldowns())

func _tick_item_cooldowns(delta: float) -> void:
	if inventory_comp != null:
		inventory_comp.tick_item_cooldowns(delta)

## Автоматично п'є зілля ХП / МП із панелі, коли увімкнено Авто-режим (ПКМ по банці)
func _tick_auto_potions(delta: float) -> void:
	if is_dead or inventory_comp == null or health == null or stats == null:
		return
	_auto_potion_timer += delta
	if _auto_potion_timer < AUTO_POTION_CHECK_INTERVAL:
		return
	_auto_potion_timer = 0.0

	var max_hp: float = maxf(1.0, stats.get_stat("max_health"))
	var max_mp: float = maxf(1.0, stats.get_stat("max_mana"))
	var hp_ratio: float = health.current_health / max_hp
	var mp_ratio: float = current_mana / max_mp

	var hp_threshold: float = AUTO_HP_THRESHOLD
	var mp_threshold: float = AUTO_MP_THRESHOLD
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		hp_threshold = clampf(float(settings.auto_hp_threshold_percent) * 0.01, 0.10, 0.95)
		mp_threshold = clampf(float(settings.auto_mp_threshold_percent) * 0.01, 0.10, 0.95)

	for i: int in range(HOTBAR_SLOT_COUNT):
		if not inventory_comp.is_hotbar_slot_auto(i):
			continue
		var entry: Dictionary = inventory_comp.get_hotbar_slot(i)
		var item_id: String = str(entry.get("id", ""))
		if item_id.is_empty() or get_item_cooldown_remaining(item_id) > 0.0:
			continue
		if count_item_by_id(item_id) <= 0:
			continue

		var auto_kind: InventoryComponent.AutoPotionKind = InventoryComponent.get_auto_potion_kind(item_id)
		var should_drink: bool = false
		if auto_kind == InventoryComponent.AutoPotionKind.HP:
			should_drink = health.current_health > 0.0 and hp_ratio < hp_threshold
		elif auto_kind == InventoryComponent.AutoPotionKind.MP:
			should_drink = mp_ratio < mp_threshold

		if should_drink and use_hotbar_slot(i, false):
			hotbar_slot_auto_triggered.emit(i)

# ==============================================================================
# СУПУТНИК-ЛУТЕР (ПЕТ: ВИКЛИК / ВІДКЛИКАННЯ ТА АВТОЗБІР ДРОПУ)
# ==============================================================================
func toggle_pet() -> bool:
	set_pet_summoned(not is_pet_summoned)
	return is_pet_summoned

func set_pet_summoned(summoned: bool) -> void:
	is_pet_summoned = summoned
	_sync_pet_companion()
	pet_state_changed.emit(is_pet_summoned, active_pet_id)
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave()

func _sync_pet_companion() -> void:
	if not is_inside_tree():
		return
	if not is_pet_summoned:
		if _pet_node != null and is_instance_valid(_pet_node):
			_pet_node.queue_free()
		_pet_node = null
		return

	if _pet_node != null and is_instance_valid(_pet_node):
		_pet_node.pet_id = active_pet_id
		_pet_node.bind_owner(self)
		return

	var parent_node: Node = get_parent()
	if parent_node == null:
		return

	var packed: PackedScene = pet_scene
	if packed == null and ResourceLoader.exists(FALLBACK_PET_SCENE_PATH):
		packed = load(FALLBACK_PET_SCENE_PATH) as PackedScene

	var pet_inst: PetCompanion = null
	if packed != null:
		pet_inst = packed.instantiate() as PetCompanion
	if pet_inst == null:
		pet_inst = PetCompanion.new()

	pet_inst.name = "PetCompanion"
	pet_inst.pet_id = active_pet_id
	parent_node.add_child(pet_inst)
	pet_inst.bind_owner(self)
	_pet_node = pet_inst

## Викидання предмета з інвентарю на землю як окремого фізичного дропу
func drop_from_inventory(inventory_index: int) -> bool:
	if inventory_index < 0 or inventory_index >= inventory.size():
		return false

	var dropped_item: ItemData = inventory[inventory_index]
	inventory.remove_at(inventory_index)
	inventory_updated.emit()

	if get_tree().current_scene != null and dropped_item != null:
		var drop_dir: float = 1.0 if visuals == null or visuals.scale.x >= 0.0 else -1.0
		var origin: Vector2 = Vector2(global_position.x + (drop_dir * 42.0), 0.0)
		var drop_list: Array[ItemData] = [dropped_item]
		LootBag.spawn_drops(get_tree().current_scene, origin, drop_list, loot_bag_scene, 18.0)

	return true

## Одягання екіпірування з автоматичним нарахуванням бонусів характеристик
func equip_item(equip_data: EquipmentData, override_slot: int = -1) -> void:
	if equip_data == null or stats == null:
		return
		
	var slot: int = override_slot if override_slot >= 0 else equip_data.slot_type
	if equipped_items.has(slot):
		unequip_slot(slot)
		
	equipped_items[slot] = equip_data
	var source_key: String = "equip_slot_" + str(slot)
	
	var eff_damage: float = equip_data.get_effective_damage()
	var eff_defense: float = equip_data.get_effective_defense()
	var eff_str: float = equip_data.get_effective_bonus_stat(equip_data.bonus_strength)
	var eff_dex: float = equip_data.get_effective_bonus_stat(equip_data.bonus_dexterity)
	var eff_int: float = equip_data.get_effective_bonus_stat(equip_data.bonus_intelligence)
	var eff_con: float = equip_data.get_effective_bonus_stat(equip_data.bonus_constitution)
	var eff_spd: float = equip_data.get_effective_bonus_stat(equip_data.bonus_speed)

	if eff_damage > 0.0:
		stats.add_modifier("physical_damage", source_key, eff_damage)
	if eff_defense > 0.0:
		stats.add_modifier("armor", source_key, eff_defense)
	if eff_str != 0.0:
		stats.add_modifier("strength", source_key, eff_str)
	if eff_dex != 0.0:
		stats.add_modifier("dexterity", source_key, eff_dex)
	if eff_int != 0.0:
		stats.add_modifier("intelligence", source_key, eff_int)
	if eff_con != 0.0:
		stats.add_modifier("constitution", source_key, eff_con)
	if eff_spd != 0.0:
		stats.add_modifier("movement_speed", source_key, eff_spd)
		
	var eq_tex: Texture2D = equip_data.get_equipment_texture()
	if eq_tex != null and weapon_sprite != null and slot == EquipmentData.EquipmentSlot.WEAPON:
		weapon_sprite.texture = eq_tex
		
	equipment_changed.emit()

## Зняття предмета зі слота екіпірування
func unequip_slot(slot: int) -> void:
	if not equipped_items.has(slot) or stats == null:
		return
	var source_key: String = "equip_slot_" + str(slot)
	stats.remove_all_modifiers_from_source(source_key)
	equipped_items.erase(slot)
	if slot == EquipmentData.EquipmentSlot.WEAPON and weapon_sprite != null:
		weapon_sprite.texture = _default_weapon_texture
	equipment_changed.emit()

# --- ФІЗИКА І РУХ (Без стрибків, суворо по лінії землі) ---
func _physics_process(delta: float) -> void:
	if is_dead:
		velocity.x = 0.0
		move_and_slide()
		return

	# Гравітація утримує персонажа на поверхні землі
	if not is_on_floor():
		var current_gravity: float = player_data.fall_gravity if player_data != null else 1200.0
		velocity.y += current_gravity * delta
	else:
		velocity.y = 0.0

	# Якщо фокус у текстовому полі (напр. консоль F1 або пошук) — не рухаємось і не атакуємо
	var is_typing: bool = get_viewport().gui_get_focus_owner() is LineEdit
	var keyboard_axis: float = 0.0 if is_typing else Input.get_axis("ui_left", "ui_right")
	var direction: float = _touch_move_axis if not is_zero_approx(_touch_move_axis) else keyboard_axis
	if _pickup_action_lock_timer > 0.0:
		_pickup_action_lock_timer = maxf(0.0, _pickup_action_lock_timer - delta)
	if _respawn_invuln_timer > 0.0:
		_respawn_invuln_timer = maxf(0.0, _respawn_invuln_timer - delta)
	# Якщо герой збирає ресурс і гравець натиснув рух — миттєво перериваємо збір
	if is_gathering and not is_zero_approx(direction):
		cancel_gathering()
	if is_gathering:
		direction = 0.0
	var target_speed: float = 0.0
	
	if direction != 0.0:
		var rpg_speed: float = stats.get_stat("movement_speed") if stats != null else 200.0
		target_speed = direction * rpg_speed
		if not is_attacking:
			_face_direction(direction)
	
	var base_accel: float = maxf(2100.0, player_data.acceleration if player_data != null else 2100.0)
	var base_friction: float = maxf(2500.0, player_data.friction if player_data != null else 2500.0)
	var accel: float = base_friction
	if direction != 0.0:
		var is_reversing: bool = not is_zero_approx(velocity.x) and signf(direction) != signf(velocity.x)
		accel = base_accel * TURNAROUND_ACCEL_MULTIPLIER if is_reversing else base_accel
	if mount_comp != null:
		accel *= mount_comp.get_acceleration_multiplier()
	velocity.x = move_toward(velocity.x, target_speed, accel * delta)

	move_and_slide()
	_update_animation_state()
	if mount_comp != null:
		mount_comp.tick_visuals(delta, velocity.x, _get_facing_dir(), is_on_floor())
	_update_camera_look_ahead(delta)

	# Input Buffering: обробка буферизованих скілів та ударів у перший доступний кадр
	if _buffered_hotbar_timer > 0.0:
		_buffered_hotbar_timer = maxf(0.0, _buffered_hotbar_timer - delta)
		if _buffered_hotbar_timer <= 0.0:
			_buffered_hotbar_slot = -1
	if _buffered_attack_timer > 0.0:
		_buffered_attack_timer = maxf(0.0, _buffered_attack_timer - delta)
		if _buffered_attack_timer <= 0.0:
			_buffered_attack_face_dir = 0.0

	if not is_busy_with_action():
		if _buffered_hotbar_timer > 0.0 and _buffered_hotbar_slot >= 0:
			var queued_slot: int = _buffered_hotbar_slot
			if use_hotbar_slot(queued_slot, false):
				_clear_input_buffers()
		elif _buffered_attack_timer > 0.0:
			var queued_face: float = _buffered_attack_face_dir
			_buffered_attack_timer = 0.0
			_buffered_attack_face_dir = 0.0
			if not is_zero_approx(queued_face):
				_face_direction(queued_face)
			perform_attack()

	# Пакетний підрахунок пройденої відстані та часу гри (ігноруємо телепорти > 400 px за кадр)
	var step_dx: float = absf(global_position.x - _last_tracked_pos_x)
	_last_tracked_pos_x = global_position.x
	if step_dx > 0.01 and step_dx < 400.0:
		_pending_walk_px += step_dx
	_stat_flush_timer += delta
	if _stat_flush_timer >= STAT_FLUSH_INTERVAL_SEC:
		if achievements != null:
			achievements.record_travel_and_time(_pending_walk_px / PIXELS_PER_METER, _stat_flush_timer, self)
		_pending_walk_px = 0.0
		_stat_flush_timer = 0.0

	# М'який пил з-під ніг на лінії землі Y = 0 під час бігу (верхи пил і стукіт копит генерує MountComponent)
	if not is_mounted() and is_on_floor() and absf(velocity.x) > 45.0:
		_footstep_dust_timer -= delta
		if _footstep_dust_timer <= 0.0:
			var speed_ratio: float = clampf(absf(velocity.x) / ANIMATION_BASE_SPEED, 0.7, 1.8)
			_footstep_dust_timer = 0.25 / speed_ratio
			if get_tree() != null and get_tree().current_scene != null:
				CombatVFX.spawn_footstep_dust(get_tree().current_scene, global_position, signf(velocity.x))
			AudioManager.play_sfx("footstep")
	else:
		_footstep_dust_timer = 0.06

	# Пасивна регенерація ХП/МП та відлік кулдаунів зілля, навичок і бафів
	_tick_item_cooldowns(delta)
	_tick_auto_potions(delta)
	if skills != null:
		skills.tick(delta)
	if buffs != null:
		buffs.tick(delta)
	if stats != null:
		if health != null:
			var max_hp_now: float = maxf(1.0, stats.get_stat("max_health"))
			if health.current_health > 0.0 and health.current_health < max_hp_now:
				var hp_regen: float = maxf(0.0, stats.get_stat("health_regeneration"))
				if hp_regen > 0.0:
					var hp_step: float = hp_regen * delta
					health.current_health = minf(max_hp_now, health.current_health + hp_step)
					_hp_regen_emit_accum += hp_step
					if _hp_regen_emit_accum >= 0.5 or health.current_health >= max_hp_now:
						_hp_regen_emit_accum = 0.0
						_on_health_updated(health.current_health, max_hp_now)
			else:
				_hp_regen_emit_accum = 0.0
		var max_mp: float = maxf(1.0, stats.get_stat("max_mana"))
		if current_mana < max_mp:
			var regen: float = maxf(0.0, stats.get_stat("mana_regeneration"))
			if regen > 0.0:
				var mp_step: float = regen * delta
				current_mana = minf(max_mp, current_mana + mp_step)
				_mp_regen_emit_accum += mp_step
				if _mp_regen_emit_accum >= 0.5 or current_mana >= max_mp:
					_mp_regen_emit_accum = 0.0
					mana_changed.emit(current_mana, max_mp)
		else:
			_mp_regen_emit_accum = 0.0

	# Утримання клавіші підбору луту (F) — почерговий підбір по 1 предмету (лише коли герой не зайнятий боєм/збором)
	if Input.is_action_pressed("pickup_loot") and not is_attacking and not is_gathering and not (get_viewport().gui_get_focus_owner() is LineEdit):
		if _loot_hold_timer > 0.0:
			_loot_hold_timer -= delta
		else:
			if _try_pickup_nearest_loot():
				_pickup_action_lock_timer = 0.14
				_loot_hold_timer = 0.16
			else:
				_loot_hold_timer = 0.25
	else:
		_loot_hold_timer = 0.0

## Обробка підбору луту (F або клік по предмету), вибору цілі та атаки
func _unhandled_input(event: InputEvent) -> void:
	if is_dead:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return

	if event.is_action_pressed("pickup_loot"):
		if not is_attacking and not is_gathering and _try_pickup_nearest_loot():
			_pickup_action_lock_timer = 0.14
			_loot_hold_timer = 0.22
			get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
			if get_viewport().gui_get_hovered_control() != null:
				return
			var world_click: Vector2 = get_global_mouse_position()
			# Вибірковий підбір конкретного предмета кліком ЛКМ (не перериває атаку/збір і не махає зброєю)
			if mb.button_index == MOUSE_BUTTON_LEFT:
				var clicked_loot: LootBag = _find_loot_at_world_pos(world_click)
				if clicked_loot != null and absf(clicked_loot.global_position.x - global_position.x) <= LOOT_CLICK_PICKUP_RANGE:
					if not is_attacking and not is_gathering:
						if clicked_loot.collect_by(self):
							_pickup_action_lock_timer = 0.14
					get_viewport().set_input_as_handled()
					return

			var clicked_enemy: Enemy = _find_enemy_at_world_pos(world_click)
			if clicked_enemy != null:
				_notify_target_enemy(clicked_enemy)
				if mb.button_index == MOUSE_BUTTON_RIGHT:
					get_viewport().set_input_as_handled()
					return
				# Якщо клікнули ЛКМ по далекому ворогу — беремо його в таргет без помаху зброєю в повітря
				# (міряємо від краю хітбокса ворога, щоб по великих РБ атака спрацьовувала одразу впритул)
				var base_reach: float = stats.get_stat("attack_range") if stats != null else 80.0
				var melee_threshold: float = maxf(base_reach, 80.0) * 1.85
				var edge_dist_x: float = maxf(0.0, absf(clicked_enemy.global_position.x - global_position.x) - clicked_enemy.get_body_half_width())
				if edge_dist_x > melee_threshold:
					get_viewport().set_input_as_handled()
					return
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				_notify_target_enemy(null)
				return

	if event.is_action_pressed("attack"):
		var mouse_face_dir: float = 0.0
		if event is InputEventMouseButton:
			# Додатковий захист: якщо курсор миші зараз над будь-яким UI-елементом — атаку блокуємо
			if get_viewport().gui_get_hovered_control() != null:
				return
			var dx_click: float = get_global_mouse_position().x - global_position.x
			if absf(dx_click) > 22.0:
				mouse_face_dir = signf(dx_click)
		if is_busy_with_action():
			if is_attacking or _pickup_action_lock_timer > 0.0:
				_buffered_attack_timer = INPUT_BUFFER_WINDOW_SEC
				_buffered_attack_face_dir = mouse_face_dir
			return
		if not is_zero_approx(mouse_face_dir):
			_face_direction(mouse_face_dir)
		perform_attack()

## Підбирає 1 найближчий фізичний предмет із землі в межах LOOT_PICKUP_RANGE.
## Якщо сумка повна, пріоритетно підбирає найближчий стакабельний предмет, який ще вміщається у наявний стак.
func _try_pickup_nearest_loot() -> bool:
	var best_fit_loot: LootBag = null
	var best_fit_dist: float = LOOT_PICKUP_RANGE
	var best_any_loot: LootBag = null
	var best_any_dist: float = LOOT_PICKUP_RANGE
	for node: Node in get_tree().get_nodes_in_group("Loot"):
		if not (node is LootBag):
			continue
		var loot: LootBag = node as LootBag
		if not is_instance_valid(loot) or not loot.can_be_collected():
			continue
		var dist_x: float = absf(loot.global_position.x - global_position.x)
		if dist_x > LOOT_PICKUP_RANGE:
			continue
		if dist_x <= best_any_dist:
			best_any_dist = dist_x
			best_any_loot = loot
		if loot.item_data != null and get_addable_quantity(loot.item_data) > 0 and dist_x <= best_fit_dist:
			best_fit_dist = dist_x
			best_fit_loot = loot
	if best_fit_loot != null:
		return best_fit_loot.collect_by(self)
	if best_any_loot != null:
		notify_inventory_full()
	return false

## Пошук конкретного предмета луту під курсором миші для вибіркового підбору кліком ЛКМ
func _find_loot_at_world_pos(world_pos: Vector2) -> LootBag:
	var best_loot: LootBag = null
	var best_dist_sq: float = INF
	for node: Node in get_tree().get_nodes_in_group("Loot"):
		if not (node is LootBag):
			continue
		var loot: LootBag = node as LootBag
		if is_instance_valid(loot) and loot.contains_world_point(world_pos):
			var center: Vector2 = loot.global_position + Vector2(0.0, -18.0)
			var d_sq: float = world_pos.distance_squared_to(center)
			if d_sq < best_dist_sq:
				best_dist_sq = d_sq
				best_loot = loot
	return best_loot

## Пошук найближчого до точки кліку живого ворога (викликається лише по натисканню миші)
func _find_enemy_at_world_pos(world_pos: Vector2) -> Enemy:
	var best_enemy: Enemy = null
	var best_dist_sq: float = INF
	for node: Node in get_tree().get_nodes_in_group("Enemy"):
		if node is Enemy:
			var enemy: Enemy = node as Enemy
			if is_instance_valid(enemy) and enemy.contains_world_point(world_pos):
				var center_y: float = enemy.global_position.y - 90.0
				var dist_sq: float = world_pos.distance_squared_to(Vector2(enemy.global_position.x, center_y))
				if dist_sq < best_dist_sq:
					best_dist_sq = dist_sq
					best_enemy = enemy
	return best_enemy

func _notify_target_enemy(enemy: Enemy) -> void:
	var ui_node: Node = get_tree().get_first_node_in_group("GameUI")
	if ui_node != null and ui_node.has_method("set_target_enemy"):
		ui_node.call("set_target_enemy", enemy)

## Корекція згину кісток інверсної кінематики Skeleton2D
func update_ik_flip(should_flip: bool) -> void:
	if skeleton == null:
		return
	var stack: SkeletonModificationStack2D = skeleton.get_modification_stack()
	if stack == null:
		return
	for i: int in range(stack.get_modification_count()):
		var mod: SkeletonModification2D = stack.get_modification(i)
		if mod is SkeletonModification2DTwoBoneIK:
			var ik_mod: SkeletonModification2DTwoBoneIK = mod as SkeletonModification2DTwoBoneIK
			ik_mod.flip_bend_direction = should_flip

## Керування станами анімацій скелета
func _update_animation_state() -> void:
	if is_attacking or animation_player == null:
		return
	if is_mounted():
		if animation_player.has_animation("idle"):
			animation_player.play("idle")
			animation_player.speed_scale = 0.65
		return
	
	if is_on_floor():
		if absf(velocity.x) > 1.0:
			if animation_player.has_animation("run"):
				animation_player.play("run")
				var speed_ratio: float = absf(velocity.x) / ANIMATION_BASE_SPEED
				animation_player.speed_scale = clampf(speed_ratio, 0.5, 3.0)
		else:
			if animation_player.has_animation("idle"):
				animation_player.play("idle")
				animation_player.speed_scale = 1.0

# --- БІЙ І ЗДОРОВ'Я ---
## Девелоперський режим безсмертя (God Mode) — блокує всю шкоду
func set_god_mode(enabled: bool) -> void:
	is_god_mode = enabled
	if is_god_mode:
		if is_dead:
			respawn()
		elif health != null:
			health.heal(999999.0)

## Девелоперський режим невидимості (Invis / Ghost) — вороги ігнорують гравця
func set_invisible(enabled: bool) -> void:
	is_invisible = enabled
	if visuals != null and is_instance_valid(visuals) and not is_dead:
		visuals.modulate.a = 0.45 if is_invisible else 1.0

func take_damage(data: DamageData) -> void:
	if is_dead or is_god_mode or _respawn_invuln_timer > 0.0 or health == null:
		return
	cancel_gathering()
	health.take_damage(data)
	var is_boss_hit: bool = data.source is Enemy and (data.source as Enemy).is_boss
	if data.is_critical or is_boss_hit:
		add_camera_shake(7.5, 0.22)
	else:
		add_camera_shake(3.2, 0.12)
	if is_inside_tree() and visuals != null:
		var base_alpha: float = 0.45 if is_invisible else 1.0
		visuals.modulate = Color(1.0, 0.25, 0.25, base_alpha)
		await get_tree().create_timer(0.1).timeout
		if is_instance_valid(visuals):
			visuals.modulate = Color(1.0, 1.0, 1.0, 0.45 if is_invisible else 1.0)

func _on_death() -> void:
	if is_dead:
		return
	cancel_gathering()
	dismount(true)
	_clear_input_buffers()
	is_dead = true
	collision_layer = 0
	collision_mask = 0
	if visuals != null:
		visuals.modulate.a = 0.5
	player_died.emit()

func respawn() -> void:
	is_dead = false
	_respawn_invuln_timer = 2.0
	_clear_input_buffers()
	collision_layer = 0
	set_collision_layer_value(PLAYER_LAYER, true)
	set_collision_mask_value(WORLD_LAYER, true)
	set_collision_mask_value(ENEMY_LAYER, false)
	
	if visuals != null:
		visuals.modulate = Color(1.0, 1.0, 1.0, 0.45 if is_invisible else 1.0)
	global_position = spawn_point
	_last_tracked_pos_x = global_position.x
	_pending_walk_px = 0.0
	velocity = Vector2.ZERO
	snap_camera_immediately()
	if _pet_node != null and is_instance_valid(_pet_node):
		_pet_node.snap_to_owner()
	if health != null:
		health.heal(99999.0)
		health_changed.emit(health.current_health)
	if stats != null:
		var max_mp: float = maxf(1.0, stats.get_stat("max_mana"))
		current_mana = max_mp
		mana_changed.emit(current_mana, max_mp)
	var am: AudioManager = AudioManager.get_instance()
	if am != null:
		am.enter_world_music()
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave(true)

func _on_health_updated(current: float, max_hp: float) -> void:
	if overhead_health_bar != null:
		overhead_health_bar.max_value = max_hp
		overhead_health_bar.value = current
		if _overhead_hp_trail != null:
			_overhead_hp_trail.set_health_value(current, max_hp)
	health_changed.emit(current)

func perform_attack() -> void:
	if is_busy_with_action():
		return
	if is_mounted():
		dismount(false)
	is_attacking = true
	AudioManager.play_sfx("sword_swing")

	var atk_speed: float = maxf(0.25, stats.get_stat("attack_speed")) if stats != null else 1.0
	var windup_time: float = clampf(0.1 / atk_speed, 0.04, 0.25)
	var recovery_time: float = clampf(0.3 / atk_speed, 0.10, 0.60)

	if weapon_sprite != null:
		weapon_sprite.show()

	if animation_player != null and animation_player.has_animation("attack"):
		animation_player.speed_scale = clampf(atk_speed, 0.5, 3.0)
		animation_player.play("attack")

	if sword_collision != null:
		sword_collision.disabled = false
	await get_tree().create_timer(windup_time).timeout
	if not is_instance_valid(self):
		return

	var base_damage: float = stats.get_stat("physical_damage") if stats != null else 10.0
	var crit_chance: float = stats.get_stat("critical_chance") if stats != null else 0.05
	var crit_mult: float = stats.get_stat("critical_multiplier") if stats != null else 1.5
	var life_steal: float = stats.get_stat("life_steal") if stats != null else 0.0

	if sword_area != null:
		var settings: GameSettings = GameSettings.get_instance()
		var hit_any: bool = false
		var crit_any: bool = false
		var bodies: Array[Node2D] = sword_area.get_overlapping_bodies()
		for body: Node2D in bodies:
			if body != self and is_instance_valid(body) and body.has_method("take_damage"):
				var is_crit: bool = randf() < crit_chance
				var final_dmg: float = base_damage * crit_mult if is_crit else base_damage
				var data: DamageData = DamageData.new(final_dmg, self, GameEnums.DamageType.PHYSICAL)
				data.is_critical = is_crit
				body.call("take_damage", data)
				hit_any = true
				if is_crit:
					crit_any = true

				if life_steal > 0.0 and health != null:
					health.heal(final_dmg * life_steal)
				if skills != null:
					skills.add_mastery_xp(SkillComponent.DEFAULT_BRANCH, 6)
		if hit_any:
			if crit_any:
				add_camera_shake(4.5, 0.14)
			if settings != null:
				if crit_any:
					settings.rumble_gamepad(0.55, 0.45, 0.14)
				else:
					settings.rumble_gamepad(0.22, 0.12, 0.08)

	if sword_collision != null:
		sword_collision.disabled = true
	if weapon_sprite != null:
		weapon_sprite.hide()
	await get_tree().create_timer(recovery_time).timeout
	if is_instance_valid(self):
		is_attacking = false
