extends Node
class_name MonsterDB

## Шлях до вихідної CSV-таблиці всіх ворогів та рейд-босів
const CSV_PATH: String = "res://data/source/monsters.csv"

static var _instance: MonsterDB = null

# Типізований кеш бази монстрів у пам'яті: { mob_id (String): MonsterData }
var _monsters: Dictionary = {}
var _load_issues: Array[String] = []

## Повертає активний екземпляр бази монстрів (належить GameDB)
static func get_instance() -> MonsterDB:
	return _instance

func _ready() -> void:
	_instance = self
	reload_database()

## Перезавантаження бази монстрів із CSV (підтримує гаряче оновлення з Адмін-панелі F1)
func reload_database() -> void:
	_monsters.clear()
	_load_issues.clear()
	_load_from_csv()

func has_monster(mob_id: String) -> bool:
	return _monsters.has(mob_id)

func get_monster(mob_id: String) -> MonsterData:
	return _monsters.get(mob_id, null) as MonsterData

## Повертає відсортований список усіх доступних ID монстрів (для Адмін-панелі)
func get_all_mob_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: Variant in _monsters.keys():
		ids.append(str(key))
	ids.sort()
	return ids

func get_count() -> int:
	return _monsters.size()

## Створює екземпляр AttributeData для ініціалізації StatsComponent конкретного моба
func create_attributes(mob_id: String) -> AttributeData:
	var mob: MonsterData = get_monster(mob_id)
	if mob == null:
		push_error("MonsterDB: ID моба не знайдено -> " + mob_id)
		return AttributeData.new()
	return mob.create_attributes()

## Розрахунок луту при смерті моба за його типізованою таблицею дропу
func calculate_loot(mob_id: String) -> Array[ItemData]:
	var dropped_items: Array[ItemData] = []
	var mob: MonsterData = get_monster(mob_id)
	if mob == null or mob.drops.is_empty():
		return dropped_items

	var item_db: ItemDB = ItemDB.get_instance()
	if item_db == null:
		return dropped_items

	for drop: MonsterDropEntry in mob.drops:
		if drop == null or drop.item_id.is_empty():
			continue
		if randf() <= drop.chance:
			var rolled_qty: int = randi_range(drop.min_quantity, drop.max_quantity)
			var created_item: ItemData = item_db.create_item(drop.item_id, rolled_qty)
			if created_item != null:
				dropped_items.append(created_item)

	return dropped_items

## Крос-таблична валідація монстрів та їхніх таблиць дропу
func validate(item_db: ItemDB) -> Array[String]:
	var issues: Array[String] = _load_issues.duplicate()

	for mob_id_var: Variant in _monsters.keys():
		var mob_id: String = str(mob_id_var)
		var mob: MonsterData = _monsters[mob_id] as MonsterData
		if mob == null:
			continue

		if mob.monster_name.strip_edges().is_empty():
			issues.append("MonsterDB: Порожня назва у моба '%s'." % mob_id)
		if mob.max_health <= 0.0:
			issues.append("MonsterDB: Некоректне max_health (<= 0) у моба '%s'." % mob_id)
		if mob.level < 1:
			issues.append("MonsterDB: Некоректний рівень (< 1) у моба '%s'." % mob_id)
		if mob.minion_count > 0 and not mob.minion_id.is_empty() and not _monsters.has(mob.minion_id):
			issues.append("MonsterDB: У пачці лідера '%s' вказано неіснуючого охоронця '%s'." % [mob_id, mob.minion_id])
		if not mob.sprite_path.is_empty() and not ResourceLoader.exists(mob.sprite_path):
			issues.append("MonsterDB: У моба '%s' не знайдено спрайт '%s'." % [mob_id, mob.sprite_path])

		for drop: MonsterDropEntry in mob.drops:
			if item_db != null and not item_db.has_item(drop.item_id):
				issues.append("MonsterDB: У дропі моба '%s' вказано неіснуючий предмет '%s'." % [mob_id, drop.item_id])
			if drop.chance <= 0.0:
				issues.append("MonsterDB: У дропі моба '%s' нульовий шанс для предмета '%s'." % [mob_id, drop.item_id])

	return issues

## Читання CSV-таблиці монстрів за назвами колонок
func _load_from_csv() -> void:
	var rows: Array[Dictionary] = CsvUtils.load_table(CSV_PATH, "MonsterDB")

	for row: Dictionary in rows:
		var line_num: int = CsvUtils.get_line_number(row)
		var mob_id: String = CsvUtils.get_str(row, "id")
		if mob_id.is_empty():
			continue

		if _monsters.has(mob_id):
			_load_issues.append("MonsterDB (рядок %d): Дублікат ID '%s' — попередній запис перезаписано." % [line_num, mob_id])

		var mob: MonsterData = MonsterData.new()
		mob.id = mob_id
		mob.monster_name = CsvUtils.get_str(row, "monster_name", mob_id)
		mob.level = maxi(1, CsvUtils.get_int(row, "level", 1))
		mob.is_aggressive = CsvUtils.get_bool(row, "is_aggressive", false)
		mob.xp_reward = maxi(0, CsvUtils.get_int(row, "xp_reward", 10))
		mob.strength = CsvUtils.get_float(row, "strength", 10.0)
		mob.dexterity = CsvUtils.get_float(row, "dexterity", 0.0)
		mob.intelligence = CsvUtils.get_float(row, "intelligence", 0.0)
		mob.constitution = CsvUtils.get_float(row, "constitution", 0.0)
		mob.max_health = maxf(1.0, CsvUtils.get_float(row, "max_health", 100.0))
		mob.physical_damage = maxf(0.0, CsvUtils.get_float(row, "physical_damage", 0.0))
		mob.armor = maxf(0.0, CsvUtils.get_float(row, "armor", 0.0))
		mob.movement_speed = maxf(10.0, CsvUtils.get_float(row, "movement_speed", 150.0))
		mob.detection_radius = maxf(10.0, CsvUtils.get_float(row, "detection_radius", 200.0))
		mob.chase_limit = maxf(10.0, CsvUtils.get_float(row, "chase_limit", 400.0))
		mob.attack_range = maxf(10.0, CsvUtils.get_float(row, "attack_range", 40.0))
		mob.attack_speed = maxf(0.1, CsvUtils.get_float(row, "attack_speed", 1.0))
		mob.respawn_time = maxf(0.5, CsvUtils.get_float(row, "respawn_time", 15.0))
		mob.social_radius = maxf(0.0, CsvUtils.get_float(row, "social_radius", 0.0))
		mob.social_group = CsvUtils.get_str(row, "social_group", "")
		mob.minion_id = CsvUtils.get_str(row, "minion_id", "")
		mob.minion_count = maxi(0, CsvUtils.get_int(row, "minion_count", 0))
		mob.is_boss = CsvUtils.get_bool(row, "is_boss", mob_id.begins_with("boss_"))
		mob.sprite_path = CsvUtils.get_str(row, "sprite_path", "")
		mob.sprite_target_height = maxf(0.0, CsvUtils.get_float(row, "sprite_target_height", 0.0))

		var drops_raw: String = CsvUtils.get_str(row, "drops")
		mob.drops = CsvUtils.parse_drop_list(drops_raw)
		if not drops_raw.is_empty() and drops_raw.to_lower() != "none":
			for raw_entry: String in drops_raw.split("|", false):
				if raw_entry.split(":").size() < 4:
					_load_issues.append("MonsterDB (рядок %d, '%s'): Некоректний формат дропу '%s' (очікується id:chance:min:max)." % [line_num, mob_id, raw_entry])

		_monsters[mob_id] = mob
