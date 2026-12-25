extends Node
class_name ExperienceComponent

## Сигнал зміни поточного досвіду (для смужки XP у HUD)
signal experience_changed(current_xp: int, xp_to_next_level: int)
## Сигнал підвищення рівня персонажа
signal level_up(new_level: int, unspent_stat_points: int)
## Деталізований сигнал підвищення рівня з точним приростом характеристик (для банера Level Up)
signal level_up_details(new_level: int, gains: Dictionary)
## Сигнал зміни вільних очок характеристик
signal stat_points_changed(unspent_stat_points: int)

@export_category("Налаштування прогресії")
## Максимально можливий рівень персонажа
@export var max_level: int = 100
## Кількість досвіду для переходу з 1-го на 2-й рівень
@export var base_xp_required: int = 100
## Степінь поліноміальної кривої досвіду (класична RPG-крива без переповнення на високих рівнях)
@export var xp_growth_multiplier: float = 2.2
## Захисний ліміт досвіду на рівень (запобігає переповненню чисел)
const MAX_SAFE_XP_PER_LEVEL: int = 1000000000
## Кількість вільних очок характеристик за кожен новий рівень
@export var stat_points_per_level: int = 3

@export_group("Базовий приріст за рівень")
@export var hp_per_level: float = 18.0
@export var mp_per_level: float = 8.0
@export var attack_per_level: float = 2.0
@export var defense_per_level: float = 1.0

@export_category("Посилання на компоненти (опціонально)")
@export var stats_component: StatsComponent
@export var health_component: HealthComponent

var current_level: int = 1
var current_xp: int = 0
var unspent_stat_points: int = 0

# Розподілені гравцем очки 6 первинних атрибутів (фізичні: СИЛ/СПР/ВИТ, магічні: ІНТ/МУД/ДУХ)
var allocated_stats: Dictionary = {
	"strength": 0,
	"dexterity": 0,
	"constitution": 0,
	"intelligence": 0,
	"wit": 0,
	"mentality": 0
}

func _ready() -> void:
	var parent_node: Node = get_parent()
	if parent_node != null:
		if stats_component == null:
			stats_component = parent_node.get_node_or_null("StatsComponent") as StatsComponent
		if health_component == null:
			health_component = parent_node.get_node_or_null("HealthComponent") as HealthComponent

	_apply_level_growth_to_component()
	experience_changed.emit(current_xp, get_xp_for_next_level())
	stat_points_changed.emit(unspent_stat_points)

## Розрахунок необхідного досвіду для переходу на наступний рівень (поліноміальна RPG-крива: 100 → ~1.23M на 99-му)
func get_xp_for_next_level() -> int:
	if current_level >= max_level:
		return 0
	var exponent: float = clampf(xp_growth_multiplier, 1.1, 3.0)
	var scaled: float = float(base_xp_required) * pow(float(current_level), exponent)
	# Округлення до охайних значень (до десятків після 1000, до сотень після 10000)
	var raw_int: int = clampi(int(round(scaled)), 1, MAX_SAFE_XP_PER_LEVEL)
	if raw_int >= 10000:
		return int(round(float(raw_int) / 100.0)) * 100
	if raw_int >= 1000:
		return int(round(float(raw_int) / 10.0)) * 10
	return raw_int

## Нарахування досвіду з автоматичною обробкою одного або кількох рівнів підряд
func add_experience(amount: int) -> void:
	if amount <= 0 or current_level >= max_level:
		return

	current_xp += amount
	var levels_gained: int = 0

	while current_level < max_level:
		var required_xp: int = get_xp_for_next_level()
		if current_xp < required_xp:
			break
		current_xp -= required_xp
		current_level += 1
		unspent_stat_points += stat_points_per_level
		levels_gained += 1

	if current_level >= max_level:
		current_xp = 0

	if levels_gained > 0:
		_apply_level_growth_to_component()
		if health_component != null and is_instance_valid(health_component):
			health_component.initialize_health()
		var gains: Dictionary = _build_level_gains_dict(levels_gained)
		level_up.emit(current_level, unspent_stat_points)
		level_up_details.emit(current_level, gains)
		stat_points_changed.emit(unspent_stat_points)

	experience_changed.emit(current_xp, get_xp_for_next_level())

## Примусове встановлення рівня (використовується Адмін-панеллю та завантаженням збережень)
func set_level(target_level: int) -> void:
	var clamped_level: int = clampi(target_level, 1, max_level)
	var delta_levels: int = clamped_level - current_level
	current_level = clamped_level
	current_xp = 0

	var max_total_points: int = maxi(0, (current_level - 1) * stat_points_per_level)
	if delta_levels > 0:
		unspent_stat_points += delta_levels * stat_points_per_level
	elif delta_levels < 0:
		# При пониженні рівня коректно перераховуємо очки й прибираємо зайві вкладені стати
		var total_allocated: int = 0
		for key: Variant in allocated_stats.keys():
			total_allocated += maxi(0, int(allocated_stats[key]))
		if total_allocated > max_total_points:
			for key: Variant in allocated_stats.keys():
				allocated_stats[key] = 0
			unspent_stat_points = max_total_points
			_apply_allocated_stats_to_component()
		else:
			unspent_stat_points = clampi(max_total_points - total_allocated, 0, max_total_points)

	_apply_level_growth_to_component()
	if health_component != null and is_instance_valid(health_component):
		health_component.initialize_health()

	level_up.emit(current_level, unspent_stat_points)
	if delta_levels > 0:
		level_up_details.emit(current_level, _build_level_gains_dict(delta_levels))
	stat_points_changed.emit(unspent_stat_points)
	experience_changed.emit(current_xp, get_xp_for_next_level())

## Повертає кількість очок, вкладених гравцем у конкретний первинний атрибут
func get_allocated_stat(stat_name: String) -> int:
	return maxi(0, int(allocated_stats.get(stat_name, 0)))

## Вкладання очок характеристик у вибраний первинний атрибут
func allocate_stat_point(stat_name: String, amount: int = 1) -> bool:
	if amount <= 0 or unspent_stat_points < amount:
		return false
	if not allocated_stats.has(stat_name):
		push_warning("ExperienceComponent: Невідомий атрибут для прокачки -> " + stat_name)
		return false

	unspent_stat_points -= amount
	allocated_stats[stat_name] = int(allocated_stats[stat_name]) + amount
	_apply_allocated_stats_to_component()
	if health_component != null and is_instance_valid(health_component):
		health_component.sync_max_health()
	stat_points_changed.emit(unspent_stat_points)
	return true

## Вільне повернення вкладених очок із первинного атрибуту назад у вільні очки (без зменшення нижче 0)
func deallocate_stat_point(stat_name: String, amount: int = 1) -> bool:
	if amount <= 0:
		return false
	if not allocated_stats.has(stat_name):
		push_warning("ExperienceComponent: Невідомий атрибут для зняття очок -> " + stat_name)
		return false

	var current_alloc: int = maxi(0, int(allocated_stats[stat_name]))
	if current_alloc < amount:
		return false

	allocated_stats[stat_name] = current_alloc - amount
	unspent_stat_points += amount
	_apply_allocated_stats_to_component()
	if health_component != null and is_instance_valid(health_component):
		health_component.sync_max_health()
	stat_points_changed.emit(unspent_stat_points)
	return true

## Природний приріст базових характеристик героя за рівні (1-й рівень = база без бонусу)
func _apply_level_growth_to_component() -> void:
	if stats_component == null or not is_instance_valid(stats_component):
		return
	var gained_levels: int = maxi(0, current_level - 1)
	if gained_levels > 0:
		stats_component.add_modifier("max_health", "level_growth", float(gained_levels) * hp_per_level)
		stats_component.add_modifier("max_mana", "level_growth", float(gained_levels) * mp_per_level)
		stats_component.add_modifier("physical_damage", "level_growth", float(gained_levels) * attack_per_level)
		stats_component.add_modifier("armor", "level_growth", float(gained_levels) * defense_per_level)
	else:
		stats_component.remove_all_modifiers_from_source("level_growth")

func _build_level_gains_dict(levels_gained: int) -> Dictionary:
	var n: int = maxi(1, levels_gained)
	return {
		"stat_points": n * stat_points_per_level,
		"max_health": int(roundf(float(n) * hp_per_level)),
		"max_mana": int(roundf(float(n) * mp_per_level)),
		"physical_damage": int(roundf(float(n) * attack_per_level)),
		"armor": int(roundf(float(n) * defense_per_level))
	}

## Синхронізація розподілених очок із StatsComponent через модифікатори
func _apply_allocated_stats_to_component() -> void:
	if stats_component == null or not is_instance_valid(stats_component):
		return

	for key: Variant in allocated_stats.keys():
		var stat_name: String = str(key)
		var points: int = maxi(0, int(allocated_stats[stat_name]))
		var source_id: String = "level_alloc_" + stat_name
		if points > 0:
			stats_component.add_modifier(stat_name, source_id, float(points))
		else:
			stats_component.remove_modifier(stat_name, source_id)

## Серіалізація стану прогресії для SaveManager / Steam Cloud
func to_dict() -> Dictionary:
	return {
		"level": current_level,
		"xp": current_xp,
		"unspent_stat_points": unspent_stat_points,
		"allocated_stats": allocated_stats.duplicate(true)
	}

## Відновлення стану прогресії зі збереження
func from_dict(data: Dictionary) -> void:
	current_level = clampi(int(data.get("level", 1)), 1, max_level)
	current_xp = maxi(0, int(data.get("xp", 0)))
	unspent_stat_points = maxi(0, int(data.get("unspent_stat_points", 0)))

	var saved_alloc: Variant = data.get("allocated_stats", {})
	if saved_alloc is Dictionary:
		var saved_dict: Dictionary = saved_alloc as Dictionary
		var refunded_legacy_points: int = 0
		for raw_key: Variant in saved_dict.keys():
			var stat_name: String = str(raw_key)
			var pts: int = maxi(0, int(saved_dict[raw_key]))
			if allocated_stats.has(stat_name):
				allocated_stats[stat_name] = pts
			else:
				# Повертаємо гравцю очки зі старих видалених атрибутів (наприклад, legacy "luck")
				refunded_legacy_points += pts
		for key: Variant in allocated_stats.keys():
			var stat_key: String = str(key)
			if not saved_dict.has(stat_key):
				allocated_stats[stat_key] = 0
		unspent_stat_points += refunded_legacy_points

	_apply_level_growth_to_component()
	_apply_allocated_stats_to_component()
	experience_changed.emit(current_xp, get_xp_for_next_level())
	stat_points_changed.emit(unspent_stat_points)
