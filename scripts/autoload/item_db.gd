extends Node

## Шлях до вихідної CSV-таблиці предметів (масштабується на 1000+ сутностей)
const CSV_PATH: String = "res://data/source/items.csv"
## Резервна папка з окремими .tres ресурсами предметів
const LEGACY_ITEMS_DIR: String = "res://data/items/"

# Кеш шаблонів предметів у пам'яті: { item_id (String): ItemData }
var _templates: Dictionary = {}
# Кеш сирих метаданих для швидкого пошуку та Адмін-панелі: { item_id (String): Dictionary }
var _raw_metadata: Dictionary = {}

func _ready() -> void:
	reload_database()

## Повне перезавантаження бази даних предметів із CSV та резервних .tres ресурсів
func reload_database() -> void:
	_templates.clear()
	_raw_metadata.clear()
	_load_from_csv()
	_load_legacy_tres_fallbacks()

## Перевірка наявності предмета в базі даних за його ID
func has_item(item_id: String) -> bool:
	return _templates.has(item_id)

## Створення нового незалежного екземпляра предмета за ID із заданою кількістю
func create_item(item_id: String, quantity: int = 1) -> ItemData:
	if not _templates.has(item_id):
		push_warning("ItemDB: Предмет із ID '" + item_id + "' не знайдено в базі даних.")
		return null

	var template: ItemData = _templates[item_id] as ItemData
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

## Повертає коротку довідку про предмет (назва, тип, рідкісність, ціна)
func get_item_info(item_id: String) -> Dictionary:
	return _raw_metadata.get(item_id, {}) as Dictionary

## Зчитування предметів із CSV-таблиці (автовизначення коми або крапки з комою)
func _load_from_csv() -> void:
	if not FileAccess.file_exists(CSV_PATH):
		push_warning("ItemDB: Файл бази предметів не знайдено -> " + CSV_PATH)
		return

	var file: FileAccess = FileAccess.open(CSV_PATH, FileAccess.READ)
	if file == null:
		push_error("ItemDB: Не вдалося відкрити файл -> " + CSV_PATH)
		return

	var first_line: String = file.get_line()
	var delim: String = ";" if first_line.contains(";") else ","
	file.seek(0)

	# Пропускаємо рядок заголовків
	var _headers: PackedStringArray = file.get_csv_line(delim)

	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line(delim)
		if row.size() < 9:
			continue

		var item_id: String = row[0].strip_edges()
		if item_id.is_empty():
			continue

		var item_name: String = row[1].strip_edges()
		var type_str: String = row[2].strip_edges().to_upper()
		var rarity_str: String = row[3].strip_edges().to_upper()
		var desc: String = row[4].strip_edges()
		var icon_path: String = row[5].strip_edges()
		var price_val: int = maxi(0, row[6].to_int())
		var stackable: bool = row[7].strip_edges().to_lower() == "true"
		var max_stack: int = maxi(1, row[8].to_int())

		var slot_str: String = row[9].strip_edges().to_upper() if row.size() > 9 else "NONE"
		var is_equipment: bool = (slot_str != "" and slot_str != "NONE")

		var item_res: ItemData
		if is_equipment:
			var equip: EquipmentData = EquipmentData.new()
			equip.slot_type = _parse_equipment_slot(slot_str)
			equip.damage = row[10].to_float() if row.size() > 10 else 0.0
			equip.defense = row[11].to_float() if row.size() > 11 else 0.0
			equip.attack_range = row[12].to_float() if row.size() > 12 else 40.0
			equip.attack_speed = maxf(0.1, row[13].to_float()) if row.size() > 13 and row[13].to_float() > 0.0 else 1.0
			equip.bonus_strength = row[14].to_float() if row.size() > 14 else 0.0
			equip.bonus_dexterity = row[15].to_float() if row.size() > 15 else 0.0
			equip.bonus_intelligence = row[16].to_float() if row.size() > 16 else 0.0
			equip.bonus_constitution = row[17].to_float() if row.size() > 17 else 0.0
			equip.bonus_speed = row[18].to_float() if row.size() > 18 else 0.0

			var equip_tex_path: String = row[19].strip_edges() if row.size() > 19 else ""
			if not equip_tex_path.is_empty() and ResourceLoader.exists(equip_tex_path):
				equip.equipment_texture = load(equip_tex_path) as Texture2D

			if row.size() > 20:
				equip.bonus_inventory_slots = maxi(0, row[20].strip_edges().to_int())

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

		if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
			item_res.icon = load(icon_path) as Texture2D
		elif not icon_path.is_empty():
			push_warning("ItemDB: Іконку не знайдено для " + item_id + " -> " + icon_path)

		_templates[item_id] = item_res
		_raw_metadata[item_id] = {
			"id": item_id,
			"name": item_name,
			"type": type_str,
			"rarity": rarity_str,
			"price": price_val,
			"is_equipment": is_equipment
		}

	file.close()

## Підхоплює кастомні .tres предмети з res://data/items/, якщо їх ще немає у CSV
func _load_legacy_tres_fallbacks() -> void:
	if not DirAccess.dir_exists_absolute(LEGACY_ITEMS_DIR):
		return

	var files: PackedStringArray = DirAccess.get_files_at(LEGACY_ITEMS_DIR)
	for file_name: String in files:
		if not (file_name.ends_with(".tres") or file_name.ends_with(".res")):
			continue
		var item_id: String = file_name.get_basename()
		if _templates.has(item_id):
			continue
		var full_path: String = LEGACY_ITEMS_DIR + file_name
		var loaded: Resource = load(full_path)
		if loaded is ItemData:
			var item_data: ItemData = loaded as ItemData
			if item_data.id.is_empty():
				item_data.id = item_id
			_templates[item_id] = item_data
			_raw_metadata[item_id] = {
				"id": item_id,
				"name": item_data.name,
				"type": str(item_data.type),
				"rarity": str(item_data.rarity),
				"price": item_data.price,
				"is_equipment": item_data is EquipmentData
			}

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
		"OFFHAND", "STAFF":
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
		"OUTERWEAR", "COAT", "CLOAK":
			return EquipmentData.EquipmentSlot.OUTERWEAR
		"BELT":
			return EquipmentData.EquipmentSlot.BELT
		"AMULET", "NECKLACE":
			return EquipmentData.EquipmentSlot.AMULET
		"RING_2":
			return EquipmentData.EquipmentSlot.RING_2
		"KNIFE", "DAGGER":
			return EquipmentData.EquipmentSlot.KNIFE
		"POUCH", "BAG":
			return EquipmentData.EquipmentSlot.POUCH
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
