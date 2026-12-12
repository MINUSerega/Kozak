extends CharacterBody2D
class_name Player

# --- СИГНАЛИ ---
signal health_changed(new_value: float)
signal player_died
signal inventory_updated
signal equipment_changed
signal gold_changed(new_gold: int)
signal level_changed(new_level: int)
signal experience_changed(current_xp: int, xp_to_next: int)

# --- ДАНІ ---
@export var player_data: PlayerData
## Сцена мішечка луту при викиданні предмета з інвентарю (опціонально)
@export var loot_bag_scene: PackedScene

const FALLBACK_LOOT_BAG_PATH: String = "res://items/loot_bag.tscn"

# --- ІНВЕНТАР, ВАЛЮТА ТА ЕКІПІРУВАННЯ ---
var inventory: Array[ItemData] = []
# Словник одягнених речей: { EquipmentData.EquipmentSlot: EquipmentData }
var equipped_items: Dictionary = {}
var gold: int = 0

# --- КОМПОНЕНТИ ---
@onready var stats: StatsComponent = $StatsComponent as StatsComponent
@onready var health: HealthComponent = $HealthComponent as HealthComponent
var experience: ExperienceComponent = null
var equipment_visuals: EquipmentVisuals = null
var codex: CodexComponent = null

# --- ВУЗЛИ ГРАВЦЯ (Збережено структуру player.tscn) ---
@onready var visuals: Node2D = $Visuals as Node2D
@onready var skeleton: Skeleton2D = $Visuals/Skeleton2D as Skeleton2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer as AnimationPlayer

@onready var sword_area: Area2D = $SwordArea as Area2D
@onready var sword_collision: CollisionShape2D = $SwordArea/CollisionShape2D as CollisionShape2D
@onready var weapon_sprite: Sprite2D = $SwordArea/WeaponSprite as Sprite2D

@onready var overhead_health_bar: Range = $HealthBarPlayer as Range

# --- КОНСТАНТИ ФІЗИКИ ---
const PLAYER_LAYER: int = 2
const WORLD_LAYER: int = 1
const ENEMY_LAYER: int = 3
const ANIMATION_BASE_SPEED: float = 200.0

var is_attacking: bool = false
var is_dead: bool = false
var spawn_point: Vector2 = Vector2.ZERO
var _default_weapon_texture: Texture2D = null
var _touch_move_axis: float = 0.0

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

	_setup_experience_component()
	_setup_equipment_visuals()
	_setup_codex_component()
	_bind_ui_settings()
	
	spawn_point = global_position
	
	if weapon_sprite != null:
		_default_weapon_texture = weapon_sprite.texture
		weapon_sprite.hide()
	if sword_collision != null:
		sword_collision.disabled = true

	if overhead_health_bar != null and stats != null and health != null:
		overhead_health_bar.max_value = stats.get_stat("max_health")
		overhead_health_bar.value = health.current_health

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

func _on_experience_updated(current_xp: int, xp_to_next: int) -> void:
	experience_changed.emit(current_xp, xp_to_next)

func _on_level_up(new_level: int, _unspent_points: int) -> void:
	level_changed.emit(new_level)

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

func _on_codex_collection_completed(_codex_id: String, _title: String, bonus_label: String) -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		settings.rumble_gamepad(0.40, 0.35, 0.18)
	if get_tree().current_scene != null and (settings == null or not settings.hud_hidden):
		DamageNumber.spawn(
			get_tree().current_scene,
			global_position + Vector2(0.0, -240.0),
			"КОДЕКС: " + bonus_label,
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

func _on_player_evaded() -> void:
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

## Списання золота гравця (повертає false, якщо коштів недостатньо)
func spend_gold(amount: int) -> bool:
	if amount <= 0 or gold < amount:
		return false
	gold -= amount
	gold_changed.emit(gold)
	return true

## Підрахунок загальної кількості предмета в інвентарі за його ID
func count_item_by_id(item_id: String) -> int:
	var total: int = 0
	for item: ItemData in inventory:
		if item != null and item.id == item_id:
			total += maxi(1, item.quantity)
	return total

## Видалення заданої кількості предмета з інвентарю за його ID
func remove_item_by_id(item_id: String, quantity: int = 1) -> bool:
	if item_id.is_empty() or quantity <= 0:
		return false

	var available: int = 0
	for item: ItemData in inventory:
		if item.id == item_id:
			available += item.quantity

	if available < quantity:
		return false

	var remaining: int = quantity
	for i: int in range(inventory.size() - 1, -1, -1):
		var item: ItemData = inventory[i]
		if item.id != item_id:
			continue
		if item.quantity > remaining:
			item.quantity -= remaining
			remaining = 0
			break
		else:
			remaining -= item.quantity
			inventory.remove_at(i)
			if remaining <= 0:
				break

	inventory_updated.emit()
	return true

## Серіалізація стану гравця для SaveManager та Steam Cloud
func to_dict() -> Dictionary:
	var inv_array: Array[Dictionary] = []
	for item: ItemData in inventory:
		if item != null:
			var item_entry: Dictionary = {
				"id": item.id,
				"quantity": item.quantity
			}
			if item is EquipmentData:
				var eq_item: EquipmentData = item as EquipmentData
				if eq_item.enchant_level > 0:
					item_entry["enchant_level"] = eq_item.enchant_level
			inv_array.append(item_entry)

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
		"gold": gold,
		"experience": experience.to_dict() if experience != null else {},
		"codex": codex.to_dict() if codex != null else {},
		"inventory": inv_array,
		"equipped_items": equip_dict
	}

## Відновлення стану гравця зі збереження
func from_dict(data: Dictionary) -> void:
	global_position = Vector2(
		float(data.get("position_x", spawn_point.x)),
		float(data.get("position_y", spawn_point.y))
	)
	gold = maxi(0, int(data.get("gold", 0)))
	gold_changed.emit(gold)

	var exp_data: Variant = data.get("experience", {})
	if experience != null and exp_data is Dictionary:
		experience.from_dict(exp_data as Dictionary)

	var codex_data: Variant = data.get("codex", {})
	if codex != null and codex_data is Dictionary:
		codex.from_dict(codex_data as Dictionary)

	var item_db: Node = get_node_or_null("/root/ItemDB")
	inventory.clear()
	var saved_inv: Variant = data.get("inventory", [])
	if saved_inv is Array and item_db != null and item_db.has_method("create_item"):
		for entry: Variant in saved_inv as Array:
			if entry is Dictionary:
				var entry_dict: Dictionary = entry as Dictionary
				var item_id: String = str(entry_dict.get("id", ""))
				var qty: int = maxi(1, int(entry_dict.get("quantity", 1)))
				var created: Variant = item_db.call("create_item", item_id, qty)
				if created is ItemData:
					var item_obj: ItemData = created as ItemData
					if item_obj is EquipmentData:
						(item_obj as EquipmentData).enchant_level = clampi(int(entry_dict.get("enchant_level", 0)), 0, EquipmentData.MAX_ENCHANT_LEVEL)
					inventory.append(item_obj)
	inventory_updated.emit()

	for slot_key: Variant in equipped_items.keys().duplicate():
		unequip_slot(int(slot_key))

	var saved_eq: Variant = data.get("equipped_items", {})
	if saved_eq is Dictionary and item_db != null and item_db.has_method("create_item"):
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
			var created: Variant = item_db.call("create_item", item_id, 1)
			if created is EquipmentData:
				var eq_inst: EquipmentData = created as EquipmentData
				eq_inst.enchant_level = ench_lvl
				equip_item(eq_inst)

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

## Додавання предмета в інвентар з урахуванням ліміту стаків
func add_item(new_item: ItemData) -> void:
	if new_item == null or new_item.quantity <= 0:
		return
		
	if new_item.is_stackable:
		for existing_item: ItemData in inventory:
			if existing_item.id == new_item.id:
				var max_limit: int = maxi(1, existing_item.max_stack_size)
				if existing_item.quantity < max_limit:
					var space_left: int = max_limit - existing_item.quantity
					var to_add: int = mini(space_left, new_item.quantity)
					existing_item.quantity += to_add
					new_item.quantity -= to_add
					if new_item.quantity <= 0:
						inventory_updated.emit()
						return

	var item_copy: ItemData = new_item.duplicate() as ItemData
	item_copy.quantity = maxi(1, new_item.quantity)
	inventory.append(item_copy)
	inventory_updated.emit()

## Синхронізація максимального ХП при зміні екіпірування або характеристик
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

## Задає горизонтальний напрямок руху від сенсорного керування (Android / iOS)
func set_touch_move_axis(axis: float) -> void:
	_touch_move_axis = clampf(axis, -1.0, 1.0)

## Одягання предмета з інвентарю зі зворотним перенесенням попереднього у сумку
func equip_from_inventory(inventory_index: int) -> bool:
	if inventory_index < 0 or inventory_index >= inventory.size():
		return false

	var item: ItemData = inventory[inventory_index]
	if not (item is EquipmentData):
		return false

	var equip_data: EquipmentData = item as EquipmentData
	var slot: int = equip_data.slot_type
	var previous_equip: EquipmentData = null
	if equipped_items.has(slot) and equipped_items[slot] is EquipmentData:
		previous_equip = equipped_items[slot] as EquipmentData

	inventory.remove_at(inventory_index)
	equip_item(equip_data)

	if previous_equip != null:
		inventory.append(previous_equip)

	inventory_updated.emit()
	return true

## Зняття одягненого предмета зі слота назад у інвентар
func unequip_to_inventory(slot: int) -> bool:
	if not equipped_items.has(slot):
		return false

	var removed_equip: EquipmentData = equipped_items[slot] as EquipmentData
	unequip_slot(slot)
	if removed_equip != null:
		inventory.append(removed_equip)
		inventory_updated.emit()
	return true

## Використання витратного предмета з інвентарю (зілля здоров'я, їжа тощо)
func use_consumable_from_inventory(inventory_index: int) -> bool:
	if inventory_index < 0 or inventory_index >= inventory.size():
		return false

	var item: ItemData = inventory[inventory_index]
	if item == null or item.type != ItemData.ItemType.CONSUMABLE:
		return false

	if health == null or stats == null or is_dead:
		return false

	var max_hp: float = maxf(1.0, stats.get_stat("max_health"))
	if health.current_health >= max_hp:
		return false

	# Базове лікування для зілля (35% макс. ХП, мінімум 50 ХП)
	var heal_amount: float = maxf(50.0, max_hp * 0.35)
	health.heal(heal_amount)

	item.quantity -= 1
	if item.quantity <= 0:
		inventory.remove_at(inventory_index)

	inventory_updated.emit()
	return true

## Викидання предмета з інвентарю на землю у вигляді мішечка луту
func drop_from_inventory(inventory_index: int) -> bool:
	if inventory_index < 0 or inventory_index >= inventory.size():
		return false

	var dropped_item: ItemData = inventory[inventory_index]
	inventory.remove_at(inventory_index)
	inventory_updated.emit()

	var bag_packed: PackedScene = loot_bag_scene
	if bag_packed == null and ResourceLoader.exists(FALLBACK_LOOT_BAG_PATH):
		bag_packed = load(FALLBACK_LOOT_BAG_PATH) as PackedScene

	if bag_packed != null and get_tree().current_scene != null:
		var bag_node: Node = bag_packed.instantiate()
		if bag_node is Node2D:
			var bag_2d: Node2D = bag_node as Node2D
			var drop_dir: float = 1.0 if visuals == null or visuals.scale.x >= 0.0 else -1.0
			bag_2d.global_position = Vector2(global_position.x + (drop_dir * 48.0), 0.0)
			var drop_list: Array[ItemData] = [dropped_item]
			bag_2d.set("items_inside", drop_list)
			get_tree().current_scene.add_child(bag_2d)

	return true

## Одягання екіпірування з автоматичним нарахуванням бонусів характеристик
func equip_item(equip_data: EquipmentData) -> void:
	if equip_data == null or stats == null:
		return
		
	var slot: int = equip_data.slot_type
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
		
	if equip_data.equipment_texture != null and weapon_sprite != null and slot == EquipmentData.EquipmentSlot.WEAPON:
		weapon_sprite.texture = equip_data.equipment_texture
		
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
	var target_speed: float = 0.0
	
	if direction != 0.0:
		var rpg_speed: float = stats.get_stat("movement_speed") if stats != null else 200.0
		target_speed = direction * rpg_speed
		
		if visuals != null:
			var current_scale_y: float = absf(visuals.scale.y)
			if direction > 0.0:
				visuals.scale.x = current_scale_y
				if sword_area != null:
					sword_area.scale.x = 1.0
				update_ik_flip(false)
			elif direction < 0.0:
				visuals.scale.x = -current_scale_y
				if sword_area != null:
					sword_area.scale.x = -1.0
				update_ik_flip(false)
	
	var accel: float = 1200.0
	if player_data != null:
		accel = player_data.acceleration if direction != 0.0 else player_data.friction
	velocity.x = move_toward(velocity.x, target_speed, accel * delta)

	move_and_slide()
	_update_animation_state()

## Обробка атаки лише коли клік/кнопка не перехоплені інтерфейсом (UI)
func _unhandled_input(event: InputEvent) -> void:
	if is_dead or is_attacking:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	if event.is_action_pressed("attack"):
		# Додатковий захист: якщо курсор миші зараз над будь-яким UI-елементом — атаку блокуємо
		if event is InputEventMouseButton and get_viewport().gui_get_hovered_control() != null:
			return
		perform_attack()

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
func take_damage(data: DamageData) -> void:
	if is_dead or health == null:
		return
	health.take_damage(data)
	if is_inside_tree() and visuals != null:
		visuals.modulate = Color.RED
		await get_tree().create_timer(0.1).timeout
		if is_instance_valid(visuals):
			visuals.modulate = Color.WHITE

func _on_death() -> void:
	if is_dead:
		return
	is_dead = true
	collision_layer = 0
	collision_mask = 0
	if visuals != null:
		visuals.modulate.a = 0.5
	player_died.emit()

func respawn() -> void:
	is_dead = false
	collision_layer = 0
	set_collision_layer_value(PLAYER_LAYER, true)
	set_collision_mask_value(WORLD_LAYER, true)
	set_collision_mask_value(ENEMY_LAYER, false)
	
	if visuals != null:
		visuals.modulate.a = 1.0
	global_position = spawn_point
	velocity = Vector2.ZERO
	if health != null:
		health.heal(99999.0)
		health_changed.emit(health.current_health)

func _on_health_updated(current: float, max_hp: float) -> void:
	if overhead_health_bar != null:
		overhead_health_bar.max_value = max_hp
		overhead_health_bar.value = current
	health_changed.emit(current)

func perform_attack() -> void:
	if is_dead or is_attacking:
		return
	is_attacking = true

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
		if hit_any and settings != null:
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
