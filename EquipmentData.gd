extends ItemData
class_name EquipmentData

# Куди це вдягається?
enum EquipmentSlot {
	WEAPON,   # Зброя (права рука)
	OFFHAND,  # Щит / Друга зброя (ліва рука)
	HEAD,     # Шолом
	CHEST,    # Броня / Тіло
	LEGS,     # Штани
	FEET,     # Чоботи
	ACCESSORY # Кільця / Амулети
}

@export var slot_type: EquipmentSlot = EquipmentSlot.WEAPON

# --- ЗБРОЯ (Заповнюємо тільки для мечів/посохів) ---
@export_group("Weapon Stats")
@export var damage: float = 0.0
@export var attack_range: float = 40.0
@export var attack_speed: float = 1.0
# Який стат збільшує шкоду? (strength / dexterity / intelligence)
@export_enum("strength", "dexterity", "intelligence", "none") var scaling_stat: String = "none"

# --- БРОНЯ (Заповнюємо для одягу) ---
@export_group("Defensive Stats")
@export var defense: float = 0.0      # Фізичний захист
@export var magic_resist: float = 0.0 # Магічний захист (на майбутнє)

# --- БОНУСИ ХАРАКТЕРИСТИК (Для кілець та магічної броні) ---
# Наприклад: Кільце дає +5 Сили.
@export_group("Stat Bonuses")
@export var bonus_strength: float = 0.0
@export var bonus_dexterity: float = 0.0
@export var bonus_intelligence: float = 0.0
@export var bonus_constitution: float = 0.0 # Це дасть +до Max HP
@export var bonus_speed: float = 0.0        # Чоботи можуть давати швидкість

# --- ЗАТОЧКА (ЕНЧАНТУВАННЯ) ---
@export_group("Enchanting")
@export_range(0, 15) var enchant_level: int = 0

# --- ВІЗУАЛ ---
# Сцена, яка прикріпиться до гравця (меч у руці або спрайт шолома)
@export_group("Visuals")
@export var equipment_scene: PackedScene
# Або якщо ми просто міняємо текстуру спрайта:
@export var equipment_texture: Texture2D

const MAX_ENCHANT_LEVEL: int = 15
const SAFE_ENCHANT_LEVEL: int = 3

## Назва предмета з рівнем заточки (напр. "Козацька Шабля +5")
func get_display_name() -> String:
	return ("%s +%d" % [name, enchant_level]) if enchant_level > 0 else name

## Ефективна фізична шкода з урахуванням рівня заточки
func get_effective_damage() -> float:
	if damage <= 0.0:
		return 0.0
	return damage + (float(enchant_level) * (damage * 0.12 + 2.0))

## Ефективна броня з урахуванням рівня заточки
func get_effective_defense() -> float:
	if defense <= 0.0:
		return 0.0
	return defense + (float(enchant_level) * (defense * 0.12 + 1.5))

## Ефективний бонус первинного атрибуту з урахуванням заточки
func get_effective_bonus_stat(base_bonus: float) -> float:
	if base_bonus <= 0.0 or enchant_level <= 0:
		return base_bonus
	return roundf(base_bonus * (1.0 + float(enchant_level) * 0.08))

## Шанс успіху наступного рівня заточки (до +3 включно — безпечна заточка 100%)
func get_next_enchant_chance() -> float:
	var next_lvl: int = enchant_level + 1
	if next_lvl > MAX_ENCHANT_LEVEL:
		return 0.0
	if next_lvl <= SAFE_ENCHANT_LEVEL:
		return 1.0
	return clampf(0.85 - float(next_lvl - SAFE_ENCHANT_LEVEL) * 0.10, 0.20, 0.85)

## ID сувою, потрібного для заточки цього типу екіпірування
func get_required_scroll_id() -> String:
	if slot_type == EquipmentSlot.WEAPON or slot_type == EquipmentSlot.OFFHAND:
		return "con_0002"
	return "con_0003"

## Вартість послуги коваля в золоті для наступної заточки
func get_enchant_gold_cost() -> int:
	return 50 * (enchant_level + 1)
