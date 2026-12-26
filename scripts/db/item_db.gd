extends Node
class_name ItemDB

## Шлях до вихідної CSV-таблиці предметів (масштабується на 1000+ сутностей)
const CSV_PATH: String = "res://data/source/items.csv"

const VALID_ITEM_TYPES: PackedStringArray = ["WEAPON", "ARMOR", "CONSUMABLE", "RESOURCE", "QUEST", "MISC"]
const VALID_RARITIES: PackedStringArray = ["COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY", "UNIQUE"]
const VALID_SLOT_ALIASES: PackedStringArray = [
	"", "NONE", "WEAPON", "WEAPON_2H", "TWO_HANDED", "RIGHT_HAND",
	"OFFHAND", "LEFT_HAND", "SHIELD", "STAFF", "HEAD", "HAT", "HELMET",
	"CHEST", "SHIRT", "LEGS", "PANTS", "FEET", "BOOTS",
	"ACCESSORY", "RING", "RING_1", "OUTERWEAR", "ARMOR", "COAT", "CLOAK",
	"BELT", "AMULET", "NECKLACE", "RING_2",
	"EARRING", "EARRING_1", "EARRING_2",
	"RUNE", "RELIC", "RUNE_1", "RUNE_2", "RUNE_3", "RUNE_4"
]

static var _instance: ItemDB = null

# Кеш шаблонів предметів у пам'яті: { item_id (String): ItemData }
var _templates: Dictionary = {}
var _load_issues: Array[String] = []

## Повертає активний екземпляр бази предметів (належить GameDB)
static func get_instance() -> ItemDB:
	return _instance

func _ready() -> void:
	_instance = self
	reload_database()

## Повне перезавантаження бази даних предметів із CSV
func reload_database() -> void:
	_templates.clear()
	_load_issues.clear()
	_load_from_csv()

## Перевірка наявності предмета в базі даних за його ID
func has_item(item_id: String) -> bool:
	return _templates.has(item_id)

## Повертає шаблон предмета лише для читання (для прев'ю, назв і цін без зайвого дублювання)
func get_template(item_id: String) -> ItemData:
	return _templates.get(item_id, null) as ItemData

## Повертає локалізовану назву предмета за ID без створення нового екземпляра
func get_localized_name(item_id: String) -> String:
	var tmpl: ItemData = get_template(item_id)
	if tmpl != null:
		return tmpl.get_localized_name()
	return LocalizationManager.item_name(item_id, item_id)

## Створення нового незалежного екземпляра предмета за ID із заданою кількістю
func create_item(item_id: String, quantity: int = 1) -> ItemData:
	var template: ItemData = get_template(item_id)
	if template == null:
		push_warning("ItemDB: Предмет із ID '" + item_id + "' не знайдено в базі даних.")
		return null

	var instance: ItemData = template.duplicate() as ItemData
	var max_qty: int = maxi(1, instance.max_stack_size) if instance.is_stackable else 1
	instance.quantity = clampi(quantity, 1, max_qty)
	return instance

## Повертає відсортований список усіх доступних ID предметів (для Адмін-панелі та Кодексу)
func get_all_item_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: Variant in _templates.keys():
		ids.append(str(key))
	ids.sort()
	return ids

## Кількість завантажених предметів
func get_count() -> int:
	return _templates.size()

## Валідація цілісності бази предметів (дублікати ID, відсутні текстури, порожні назви)
func validate() -> Array[String]:
	var issues: Array[String] = _load_issues.duplicate()

	for item_id_var: Variant in _templates.keys():
		var item_id: String = str(item_id_var)
		var tmpl: ItemData = _templates[item_id] as ItemData
		if tmpl == null:
			continue

		if tmpl.name.strip_edges().is_empty():
			issues.append("ItemDB: Порожня назва у предмета '%s'." % item_id)

		if not tmpl.icon_path.is_empty() and not ResourceLoader.exists(tmpl.icon_path):
			issues.append("ItemDB: Не знайдено іконку для '%s' -> %s" % [item_id, tmpl.icon_path])

		if tmpl is EquipmentData:
			var eq: EquipmentData = tmpl as EquipmentData
			if not eq.equipment_texture_path.is_empty() and not ResourceLoader.exists(eq.equipment_texture_path):
				issues.append("ItemDB: Не знайдено текстуру спорядження для '%s' -> %s" % [item_id, eq.equipment_texture_path])

	return issues

## Зчитування предметів із CSV-таблиці за назвами колонок (без прив'язки до індексів)
func _load_from_csv() -> void:
	var rows: Array[Dictionary] = CsvUtils.load_table(CSV_PATH, "ItemDB")

	for row: Dictionary in rows:
		var line_num: int = CsvUtils.get_line_number(row)
		var item_id: String = CsvUtils.get_str(row, "id")
		if item_id.is_empty():
			continue

		if _templates.has(item_id):
			_load_issues.append("ItemDB (рядок %d): Дублікат ID '%s' — попередній запис перезаписано." % [line_num, item_id])

		var item_name: String = CsvUtils.get_str(row, "name")
		var type_str: String = CsvUtils.get_str(row, "type", "MISC").to_upper()
		var rarity_str: String = CsvUtils.get_str(row, "rarity", "COMMON").to_upper()
		var desc: String = CsvUtils.get_str(row, "description")
		var icon_path: String = CsvUtils.get_str(row, "icon_path")
		var price_val: int = maxi(0, CsvUtils.get_int(row, "price", 0))
		var stackable: bool = CsvUtils.get_bool(row, "is_stackable", false)
		var max_stack: int = maxi(1, CsvUtils.get_int(row, "max_stack_size", 1))
		var slot_str: String = CsvUtils.get_str(row, "slot_type", "NONE").to_upper()

		if not VALID_ITEM_TYPES.has(type_str):
			_load_issues.append("ItemDB (рядок %d, '%s'): Невідомий тип предмета '%s'." % [line_num, item_id, type_str])
		if not VALID_RARITIES.has(rarity_str):
			_load_issues.append("ItemDB (рядок %d, '%s'): Невідома рідкісність '%s'." % [line_num, item_id, rarity_str])
		if not VALID_SLOT_ALIASES.has(slot_str):
			_load_issues.append("ItemDB (рядок %d, '%s'): Невідомий слот спорядження '%s'." % [line_num, item_id, slot_str])

		var is_equipment: bool = (not slot_str.is_empty() and slot_str != "NONE")
		var item_res: ItemData

		if is_equipment:
			var equip: EquipmentData = EquipmentData.new()
			equip.slot_type = _parse_equipment_slot(slot_str)
			equip.is_two_handed = (slot_str == "WEAPON_2H" or slot_str == "TWO_HANDED" or CsvUtils.get_bool(row, "is_two_handed", false))
			equip.damage = CsvUtils.get_float(row, "damage", 0.0)
			equip.defense = CsvUtils.get_float(row, "defense", 0.0)
			equip.attack_range = CsvUtils.get_float(row, "attack_range", 40.0)
			var parsed_as: float = CsvUtils.get_float(row, "attack_speed", 1.0)
			equip.attack_speed = maxf(0.1, parsed_as) if parsed_as > 0.0 else 1.0
			equip.bonus_strength = CsvUtils.get_float(row, "bonus_str", 0.0)
			equip.bonus_dexterity = CsvUtils.get_float(row, "bonus_dex", 0.0)
			equip.bonus_intelligence = CsvUtils.get_float(row, "bonus_int", 0.0)
			equip.bonus_constitution = CsvUtils.get_float(row, "bonus_con", 0.0)
			equip.bonus_speed = CsvUtils.get_float(row, "bonus_spd", 0.0)
			equip.bonus_inventory_slots = maxi(0, CsvUtils.get_int(row, "bonus_inventory_slots", 0))
			# Ліниве завантаження: зберігаємо шлях, текстура підвантажиться лише при екіпіруванні
			equip.equipment_texture_path = CsvUtils.get_str(row, "equipment_texture_path")
			item_res = equip
		else:
			item_res = ItemData.new()

		item_res.id = item_id
		item_res.name = item_name
		item_res.type = _parse_item_type(type_str)
		item_res.rarity = _parse_rarity(rarity_str)
		item_res.description = desc
		item_res.price = price_val
		item_res.is_stackable = stackable
		item_res.max_stack_size = max_stack if stackable else 1
		# Ліниве завантаження: іконка підвантажиться й закешується при першому показі предмета
		item_res.icon_path = icon_path

		_templates[item_id] = item_res

func _parse_item_type(value: String) -> ItemData.ItemType:
	match value:
		"WEAPON":
			return ItemData.ItemType.WEAPON
		"ARMOR":
			return ItemData.ItemType.ARMOR
		"CONSUMABLE":
			return ItemData.ItemType.CONSUMABLE
		"RESOURCE":
			return ItemData.ItemType.RESOURCE
		"QUEST":
			return ItemData.ItemType.QUEST
		_:
			return ItemData.ItemType.MISC

func _parse_rarity(value: String) -> ItemData.Rarity:
	match value:
		"UNCOMMON":
			return ItemData.Rarity.UNCOMMON
		"RARE":
			return ItemData.Rarity.RARE
		"EPIC":
			return ItemData.Rarity.EPIC
		"LEGENDARY":
			return ItemData.Rarity.LEGENDARY
		"UNIQUE":
			return ItemData.Rarity.UNIQUE
		_:
			return ItemData.Rarity.COMMON

func _parse_equipment_slot(value: String) -> EquipmentData.EquipmentSlot:
	match value:
		"OFFHAND", "LEFT_HAND", "SHIELD", "STAFF":
			return EquipmentData.EquipmentSlot.OFFHAND
		"HEAD", "HAT", "HELMET":
			return EquipmentData.EquipmentSlot.HEAD
		"CHEST", "SHIRT":
			return EquipmentData.EquipmentSlot.CHEST
		"LEGS", "PANTS":
			return EquipmentData.EquipmentSlot.LEGS
		"FEET", "BOOTS":
			return EquipmentData.EquipmentSlot.FEET
		"ACCESSORY", "RING", "RING_1":
			return EquipmentData.EquipmentSlot.ACCESSORY
		"OUTERWEAR", "ARMOR", "COAT", "CLOAK":
			return EquipmentData.EquipmentSlot.OUTERWEAR
		"BELT":
			return EquipmentData.EquipmentSlot.BELT
		"AMULET", "NECKLACE":
			return EquipmentData.EquipmentSlot.AMULET
		"RING_2":
			return EquipmentData.EquipmentSlot.RING_2
		"EARRING", "EARRING_1":
			return EquipmentData.EquipmentSlot.EARRING_1
		"EARRING_2":
			return EquipmentData.EquipmentSlot.EARRING_2
		"RUNE", "RELIC", "RUNE_1":
			return EquipmentData.EquipmentSlot.RUNE_1
		"RUNE_2":
			return EquipmentData.EquipmentSlot.RUNE_2
		"RUNE_3":
			return EquipmentData.EquipmentSlot.RUNE_3
		"RUNE_4":
			return EquipmentData.EquipmentSlot.RUNE_4
		_:
			return EquipmentData.EquipmentSlot.WEAPON
