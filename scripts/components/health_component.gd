extends Node
class_name HealthComponent

## Сигнал зміни здоров'я (передає поточне та максимальне значення)
signal health_changed(current_hp: float, max_hp: float)
## Сигнал фактичного отримання шкоди (для спливаючих цифр і візуальних ефектів)
signal damage_taken(final_amount: int, is_critical: bool)
## Сигнал успішного ухилення від удару
signal evaded
## Сигнал фактичного лікування
signal healed(actual_amount: int)
## Сигнал смерті сутності
signal died

@export var stats_component: StatsComponent

var current_health: float = 100.0
var _initialized: bool = false

func _ready() -> void:
	await get_tree().process_frame

	if _initialized:
		return
	if stats_component != null:
		initialize_health()
	else:
		push_error("HealthComponent: Не призначено StatsComponent!")

## Повне відновлення та ініціалізація здоров'я
func initialize_health() -> void:
	if stats_component == null:
		return

	_initialized = true
	var max_hp: float = maxf(1.0, stats_component.get_stat("max_health"))
	current_health = max_hp
	health_changed.emit(current_health, max_hp)

## Точне встановлення поточного ХП (використовується при завантаженні збереження)
func set_current_health(value: float) -> void:
	if stats_component == null:
		return
	_initialized = true
	var max_hp: float = maxf(1.0, stats_component.get_stat("max_health"))
	current_health = clampf(value, 0.0, max_hp)
	health_changed.emit(current_health, max_hp)

## Синхронізація поточного здоров'я з новим максимумом (без безкоштовного лікування при зміні Витривалості)
func sync_max_health() -> void:
	if stats_component == null:
		return

	var max_hp: float = maxf(1.0, stats_component.get_stat("max_health"))
	current_health = clampf(current_health, 0.0, max_hp)
	health_changed.emit(current_health, max_hp)

## Отримання шкоди з урахуванням ухилення, броні та валідацією значень
func take_damage(data: DamageData) -> void:
	if data == null or current_health <= 0.0:
		return

	if stats_component != null:
		var evasion_chance: float = clampf(stats_component.get_stat("evasion"), 0.0, 0.90)
		if evasion_chance > 0.0 and randf() < evasion_chance:
			evaded.emit()
			return

	var final_damage: int = DamageSystem.apply_defense(data, stats_component)
	var validated_damage: float = maxf(0.0, float(final_damage))

	current_health = maxf(0.0, current_health - validated_damage)

	var max_hp: float = stats_component.get_stat("max_health") if stats_component != null else 100.0
	damage_taken.emit(final_damage, data.is_critical)
	health_changed.emit(current_health, max_hp)

	if current_health <= 0.0:
		died.emit()

## Лікування сутності з обмеженням до максимального запасу здоров'я
func heal(amount: float) -> void:
	if stats_component == null or amount <= 0.0 or is_nan(amount):
		return

	var max_hp: float = maxf(1.0, stats_component.get_stat("max_health"))
	var prev_health: float = current_health
	current_health = clampf(current_health + amount, 0.0, max_hp)
	var actual_healed: int = int(roundf(current_health - prev_health))

	health_changed.emit(current_health, max_hp)
	if actual_healed > 0:
		healed.emit(actual_healed)
