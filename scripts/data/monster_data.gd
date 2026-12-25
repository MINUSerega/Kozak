extends Resource
class_name MonsterData

@export_category("Основна Інформація")
@export var id: String = ""
@export var monster_name: String = "Unknown Monster"
@export var level: int = 1
@export var is_aggressive: bool = false
@export var is_boss: bool = false
@export var xp_reward: int = 10
## Шлях до окремого спрайту монстра/боса (якщо порожньо — використовується стандартний спрайт сцени enemy.tscn)
@export var sprite_path: String = ""
## Бажана висота спрайту у світових пікселях (0 = стандартний масштаб enemy.tscn)
@export var sprite_target_height: float = 0.0

@export_category("Соціальність та Пачка (Lineage 2)")
## Радіус виклику союзників на допомогу (0 = одинак, >0 = соціальний моб)
@export var social_radius: float = 0.0
## Група соціальності (якщо порожня — збігається з id моба)
@export var social_group: String = ""
## ID мобів-охоронців (Minions) для пачки «Лідер + Охорона»
@export var minion_id: String = ""
## Кількість охоронців у пачці (0 = без охорони)
@export var minion_count: int = 0

@export_category("Характеристики")
@export var strength: float = 10.0
@export var dexterity: float = 0.0
@export var intelligence: float = 0.0
@export var constitution: float = 0.0
@export var max_health: float = 100.0
@export var physical_damage: float = 0.0
@export var armor: float = 0.0
@export var movement_speed: float = 150.0
@export var detection_radius: float = 200.0
@export var chase_limit: float = 400.0
@export var attack_range: float = 40.0
@export var attack_speed: float = 1.0
@export var respawn_time: float = 15.0

@export_category("Таблиця Луту (Дроп)")
@export var drops: Array[MonsterDropEntry] = []

## Створює незалежний екземпляр AttributeData для ініціалізації StatsComponent ворога.
## ВАЖЛИВО: StatsComponent.get_stat("physical_damage") вже додає strength * 2.0,
## а get_stat("max_health") додає constitution * 10.0 — тому тут передаємо точні значення без дублювання.
func create_attributes() -> AttributeData:
	var attrs: AttributeData = AttributeData.new()
	attrs.strength = strength
	attrs.dexterity = dexterity
	attrs.intelligence = intelligence
	attrs.constitution = constitution
	attrs.wit = 0.0
	attrs.mentality = 0.0
	attrs.max_health = maxf(1.0, max_health)
	attrs.physical_damage = maxf(0.0, physical_damage)
	attrs.armor = maxf(0.0, armor)
	attrs.movement_speed = maxf(10.0, movement_speed)
	attrs.detection_radius = maxf(10.0, detection_radius)
	attrs.chase_limit = maxf(10.0, chase_limit)
	attrs.attack_range = maxf(10.0, attack_range)
	attrs.attack_speed = maxf(0.1, attack_speed)
	attrs.respawn_time = maxf(0.5, respawn_time)
	attrs.xp_reward = maxi(0, xp_reward)
	return attrs
