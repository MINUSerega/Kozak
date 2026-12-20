extends Node
class_name NpcDB

## Шлях до вихідної CSV-таблиці всіх NPC гри
const CSV_PATH: String = "res://data/source/npcs.csv"
const VALID_SCHEDULE_MODES: PackedStringArray = ["SLEEP_AT_NIGHT", "PATROL_AT_NIGHT", "ALWAYS_ACTIVE"]

static var _instance: NpcDB = null

# Типізований кеш даних NPC у пам'яті: { npc_id (String): NpcData }
var _npcs: Dictionary = {}
var _load_issues: Array[String] = []

## Повертає активний екземпляр бази даних NPC (належить GameDB)
static func get_instance() -> NpcDB:
	return _instance

func _ready() -> void:
	_instance = self
	reload_database()

## Повне перезавантаження бази NPC із CSV (підтримує гаряче оновлення з Адмін-панелі F1)
func reload_database() -> void:
	_npcs.clear()
	_load_issues.clear()
	_load_from_csv()

func has_npc(npc_id: String) -> bool:
	return _npcs.has(npc_id)

func get_npc(npc_id: String) -> NpcData:
	return _npcs.get(npc_id, null) as NpcData

func get_all_npc_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: Variant in _npcs.keys():
		ids.append(str(key))
	ids.sort()
	return ids

func get_count() -> int:
	return _npcs.size()

## Крос-таблична валідація NPC та асортименту їхніх крамниць
func validate(item_db: ItemDB) -> Array[String]:
	var issues: Array[String] = _load_issues.duplicate()

	for npc_id_var: Variant in _npcs.keys():
		var npc_id: String = str(npc_id_var)
		var npc: NpcData = _npcs[npc_id] as NpcData
		if npc == null:
			continue

		if npc.npc_name.strip_edges().is_empty():
			issues.append("NpcDB: Порожнє ім'я у NPC '%s'." % npc_id)
		if not VALID_SCHEDULE_MODES.has(npc.schedule_mode):
			issues.append("NpcDB: Невідомий режим розкладу '%s' у NPC '%s'." % [npc.schedule_mode, npc_id])

		for shop_item_id: String in npc.shop_items:
			if item_db != null and not item_db.has_item(shop_item_id):
				issues.append("NpcDB: У крамниці NPC '%s' вказано неіснуючий предмет '%s'." % [npc_id, shop_item_id])

	return issues

func _load_from_csv() -> void:
	var rows: Array[Dictionary] = CsvUtils.load_table(CSV_PATH, "NpcDB")

	for row: Dictionary in rows:
		var line_num: int = CsvUtils.get_line_number(row)
		var npc_id: String = CsvUtils.get_str(row, "id")
		if npc_id.is_empty():
			continue

		if _npcs.has(npc_id):
			_load_issues.append("NpcDB (рядок %d): Дублікат ID '%s' — попередній запис перезаписано." % [line_num, npc_id])

		var npc: NpcData = NpcData.new()
		npc.id = npc_id
		npc.npc_name = CsvUtils.get_str(row, "npc_name", npc_id)
		npc.role = CsvUtils.get_str(row, "role")
		npc.schedule_mode = CsvUtils.get_str(row, "schedule_mode", "SLEEP_AT_NIGHT").to_upper()
		npc.greeting_day = CsvUtils.get_str(row, "greeting_day")
		npc.greeting_night = CsvUtils.get_str(row, "greeting_night")
		npc.talk_lines = CsvUtils.get_str_list(row, "talk_lines", "|")
		npc.shop_items = CsvUtils.get_str_list(row, "shop_items", "|")
		npc.buy_multiplier = maxf(0.1, CsvUtils.get_float(row, "buy_multiplier", 1.0))
		npc.sell_multiplier = clampf(CsvUtils.get_float(row, "sell_multiplier", 0.5), 0.05, 1.0)
		npc.move_speed = maxf(10.0, CsvUtils.get_float(row, "move_speed", 85.0))
		npc.patrol_radius = maxf(0.0, CsvUtils.get_float(row, "patrol_radius", 60.0))

		_npcs[npc_id] = npc
