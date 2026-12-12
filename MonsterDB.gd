extends Node

const ITEMS_PATH: String = "res://items/loot/"
const CSV_PATH: String = "res://data/source/monsters.csv"

# Кеш бази даних у пам'яті: { mob_id (String): Dictionary }
var MOBS: Dictionary = {}

func _ready() -> void:
	reload_database()

## Перезавантаження бази монстрів із CSV (підтримує гаряче оновлення з Адмін-панелі)
func reload_database() -> void:
	MOBS.clear()
	_load_database_from_csv()

## Читання CSV та генерація внутрішнього словника бази даних
func _load_database_from_csv() -> void:
	if not FileAccess.file_exists(CSV_PATH):
		push_error("MonsterDB: Файл бази даних не знайдено -> " + CSV_PATH)
		return

	var file: FileAccess = FileAccess.open(CSV_PATH, FileAccess.READ)
	if file == null:
		push_error("MonsterDB: Не вдалося відкрити файл бази даних -> " + CSV_PATH)
		return

	# Автовизначення роздільника (кома або крапка з комою)
	var first_line: String = file.get_line()
	var delim: String = ";" if first_line.contains(";") else ","
	file.seek(0)

	var _headers: PackedStringArray = file.get_csv_line(delim)

	while not file.eof_reached():
		var line: PackedStringArray = file.get_csv_line(delim)
		if line.size() < 15:
			continue

		var mob_id: String = line[0].strip_edges()
		if mob_id.is_empty():
			continue

		MOBS[mob_id] = {
			"name": line[1].strip_edges(),
			"level": line[2].to_int(),
			"is_aggressive": line[3].strip_edges().to_lower() == "true",
			"xp_reward": line[4].to_int(),
			"stats": {
				"strength": line[5].to_float(),
				"max_health": line[6].to_float(),
				"armor": line[7].to_float(),
				"movement_speed": line[8].to_float(),
				"detection_radius": line[9].to_float(),
				"chase_limit": line[10].to_float(),
				"attack_range": line[11].to_float(),
				"attack_speed": line[12].to_float(),
				"respawn_time": line[13].to_float()
			},
			"drops_raw": line[14].strip_edges()
		}

	file.close()

## Повертає відсортований список усіх доступних ID монстрів (для Адмін-панелі)
func get_all_mob_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: Variant in MOBS.keys():
		ids.append(str(key))
	ids.sort()
	return ids

## Отримання базових характеристик для моба за його ID
func get_attributes(mob_id: String) -> AttributeData:
	if not MOBS.has(mob_id):
		push_error("MonsterDB: ID моба не знайдено -> " + mob_id)
		return AttributeData.new()

	var data: Dictionary = MOBS[mob_id] as Dictionary
	var stats_data: Dictionary = data.get("stats", {}) as Dictionary

	var attrs: AttributeData = AttributeData.new()
	attrs.strength = float(stats_data.get("strength", 10.0))
	attrs.max_health = float(stats_data.get("max_health", 100.0))
	attrs.armor = float(stats_data.get("armor", 0.0))
	attrs.movement_speed = float(stats_data.get("movement_speed", 150.0))
	attrs.detection_radius = float(stats_data.get("detection_radius", 200.0))
	attrs.chase_limit = float(stats_data.get("chase_limit", 400.0))
	attrs.attack_range = float(stats_data.get("attack_range", 40.0))
	attrs.attack_speed = float(stats_data.get("attack_speed", 1.0))
	attrs.respawn_time = float(stats_data.get("respawn_time", 15.0))
	attrs.xp_reward = int(data.get("xp_reward", 10))

	# Фізична шкода моба напряму залежить від його сили (як в Lineage 2)
	attrs.physical_damage = attrs.strength * 2.0

	return attrs

## Отримання загальної інформації (ім'я, рівень, агресивність)
func get_mob_info(mob_id: String) -> Dictionary:
	return MOBS.get(mob_id, {}) as Dictionary

## Парсинг рядка дропу (наприклад, "res_0001:0.9:1:5|wpn_0001:0.2:1:1")
func calculate_loot(mob_id: String) -> Array[ItemData]:
	var dropped_items: Array[ItemData] = []

	if not MOBS.has(mob_id):
		return dropped_items

	var mob_data: Dictionary = MOBS[mob_id] as Dictionary
	var drops_string: String = str(mob_data.get("drops_raw", ""))

	if drops_string.is_empty() or drops_string.to_lower() == "none":
		return dropped_items

	var item_db: Node = get_node_or_null("/root/ItemDB")
	var drop_entries: PackedStringArray = drops_string.split("|", false)

	for entry: String in drop_entries:
		var parts: PackedStringArray = entry.split(":")
		if parts.size() < 4:
			continue

		var item_id: String = parts[0].strip_edges()
		var chance: float = parts[1].to_float()
		var min_qty: int = maxi(1, parts[2].to_int())
		var max_qty: int = maxi(min_qty, parts[3].to_int())

		if randf() <= chance:
			var rolled_qty: int = randi_range(min_qty, max_qty)
			var created_item: ItemData = _resolve_drop_item(item_db, item_id, rolled_qty)
			if created_item != null:
				dropped_items.append(created_item)

	return dropped_items

## Створення предмета луту через ItemDB (або резервно з res://items/loot/)
func _resolve_drop_item(item_db: Node, item_id: String, qty: int) -> ItemData:
	if item_db != null and item_db.has_method("has_item") and bool(item_db.call("has_item", item_id)):
		var db_item: Variant = item_db.call("create_item", item_id, qty)
		if db_item is ItemData:
			return db_item as ItemData

	var path: String = ITEMS_PATH + item_id + ".tres"
	if ResourceLoader.exists(path):
		var item_res: Resource = load(path)
		if item_res is ItemData:
			var new_item: ItemData = item_res.duplicate() as ItemData
			new_item.quantity = qty
			return new_item

	push_warning("MonsterDB: Предмет луту не знайдено ні в ItemDB, ні за шляхом -> " + path)
	return null
