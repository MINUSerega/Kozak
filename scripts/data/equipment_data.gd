extends ItemData
class_name EquipmentData

# Куди це вдягається? (Індекси збережено для повної сумісності зі збереженнями)
enum EquipmentSlot {
	WEAPON,    # 0: Права рука (одноручна або дворучна зброя)
	OFFHAND,   # 1: Ліва рука (щит / друга рука; блокується при дворучній зброї)
	HEAD,      # 2: Голова (шолом / головний убір)
	CHEST,     # 3: Сорочка (нижній шар одягу під обладунком)
	LEGS,      # 4: Штани
	FEET,      # 5: Взуття
	ACCESSORY, # 6: Перстень 1
	OUTERWEAR, # 7: Обладунок (жупан / броня)
	BELT,      # 8: Пояс (може додавати слоти інвентарю)
	AMULET,    # 9: Намисто
	RING_2,    # 10: Перстень 2
	EARRING_1, # 11: Сережка 1
	EARRING_2, # 12: Сережка 2
	RUNE_1,    # 13: Руна 1
	RUNE_2,    # 14: Руна 2
	RUNE_3,    # 15: Руна 3
	RUNE_4     # 16: Руна 4
}

## Перевіряє, чи підходить це спорядження для заданого слота (персні, сережки та руни підходять у свої групи слотів)
func can_fit_in_slot(target_slot: int) -> bool:
	if target_slot == slot_type:
		return true
	if is_two_handed and slot_type == EquipmentSlot.WEAPON and target_slot == EquipmentSlot.OFFHAND:
		return true
	if is_ring_slot(slot_type) and is_ring_slot(target_slot):
		return true
	if is_earring_slot(slot_type) and is_earring_slot(target_slot):
		return true
	if is_rune_slot(slot_type) and is_rune_slot(target_slot):
		return true
	return false

static func is_ring_slot(slot_id: int) -> bool:
	return slot_id == EquipmentSlot.ACCESSORY or slot_id == EquipmentSlot.RING_2

static func is_earring_slot(slot_id: int) -> bool:
	return slot_id == EquipmentSlot.EARRING_1 or slot_id == EquipmentSlot.EARRING_2

static func is_rune_slot(slot_id: int) -> bool:
	return (
		slot_id == EquipmentSlot.RUNE_1
		or slot_id == EquipmentSlot.RUNE_2
		or slot_id == EquipmentSlot.RUNE_3
		or slot_id == EquipmentSlot.RUNE_4
	)

@export var slot_type: EquipmentSlot = EquipmentSlot.WEAPON
## Дворучна зброя: автоматично займає і Праву, і Ліву руку (знімаючи щит у сумку)
@export var is_two_handed: bool = false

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
@export var bonus_inventory_slots: int = 0  # Пояс або броня можуть розширювати сумку (кратно 8)

# --- ЗАТОЧКА (ЕНЧАНТУВАННЯ) ---
@export_group("Enchanting")
@export_range(0, 15) var enchant_level: int = 0

# --- ВІЗУАЛ ---
# Сцена, яка прикріпиться до гравця (меч у руці або спрайт шолома)
@export_group("Visuals")
@export var equipment_scene: PackedScene
# Або якщо ми просто міняємо текстуру спрайта:
@export var equipment_texture: Texture2D
## Шлях до текстури екіпірування на Skeleton2D для лінивого завантаження
@export var equipment_texture_path: String = ""

const MAX_ENCHANT_LEVEL: int = 15
const SAFE_ENCHANT_LEVEL: int = 3

## Повертає текстуру спорядження для Skeleton2D із лінивим підвантаженням і кешуванням
func get_equipment_texture() -> Texture2D:
	if equipment_texture != null:
		return equipment_texture
	if not equipment_texture_path.is_empty():
		equipment_texture = ItemData.load_cached_texture(equipment_texture_path)
	return equipment_texture

## Локалізована назва предмета з рівнем заточки (напр. "Степова Шабля +5")
func get_display_name() -> String:
	var loc_name: String = get_localized_name()
	return ("%s +%d" % [loc_name, enchant_level]) if enchant_level > 0 else loc_name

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
	if slot_type == EquipmentSlot.WEAPON:
		return "con_0002"
	return "con_0003"

## Вартість послуги коваля в золоті для наступної заточки
func get_enchant_gold_cost() -> int:
	return 50 * (enchant_level + 1)
