extends Node
class_name NpcDB

## Шлях до вихідної CSV-таблиці всіх NPC гри
const CSV_PATH: String = "res://data/source/npcs.csv"

static var _instance: NpcDB = null

# Кеш даних NPC у пам'яті: { npc_id (String): Dictionary }
var _npcs: Dictionary = {}

## Повертає активний екземпляр бази даних NPC
static func get_instance() -> NpcDB:
	return _instance

func _ready() -> void:
	_instance = self
	reload_database()

## Повне перезавантаження бази NPC із CSV (підтримує гаряче оновлення з Адмін-панелі F1)
func reload_database() -> void:
	_npcs.clear()
	_load_from_csv()

func has_npc(npc_id: String) -> bool:
	return _npcs.has(npc_id)

func get_npc_info(npc_id: String) -> Dictionary:
	return _npcs.get(npc_id, {}) as Dictionary

func get_all_npc_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: Variant in _npcs.keys():
		ids.append(str(key))
	ids.sort()
	return ids

func _load_from_csv() -> void:
	if not FileAccess.file_exists(CSV_PATH):
		push_warning("NpcDB: Файл бази NPC не знайдено -> " + CSV_PATH)
		return

	var file: FileAccess = FileAccess.open(CSV_PATH, FileAccess.READ)
	if file == null:
		push_error("NpcDB: Не вдалося відкрити файл -> " + CSV_PATH)
		return

	var first_line: String = file.get_line()
	var delim: String = ";" if first_line.contains(";") else ","
	file.seek(0)

	var _headers: PackedStringArray = file.get_csv_line(delim)

	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line(delim)
		if row.size() < 12:
			continue

		var npc_id: String = row[0].strip_edges()
		if npc_id.is_empty():
			continue

		var talk_lines_raw: String = row[6].strip_edges()
		var talk_lines: Array[String] = []
		if not talk_lines_raw.is_empty():
			for line_part: String in talk_lines_raw.split("|", false):
				var trimmed_line: String = line_part.strip_edges()
				if not trimmed_line.is_empty():
					talk_lines.append(trimmed_line)

		var shop_items_raw: String = row[7].strip_edges()
		var shop_items: Array[String] = []
		if not shop_items_raw.is_empty():
			for item_part: String in shop_items_raw.split("|", false):
				var trimmed_id: String = item_part.strip_edges()
				if not trimmed_id.is_empty():
					shop_items.append(trimmed_id)

		_npcs[npc_id] = {
			"id": npc_id,
			"name": row[1].strip_edges(),
			"role": row[2].strip_edges(),
			"schedule_mode": row[3].strip_edges().to_upper(),
			"greeting_day": row[4].strip_edges(),
			"greeting_night": row[5].strip_edges(),
			"talk_lines": talk_lines,
			"shop_items": shop_items,
			"buy_multiplier": maxf(0.1, row[8].to_float()),
			"sell_multiplier": clampf(row[9].to_float(), 0.05, 1.0),
			"move_speed": maxf(10.0, row[10].to_float()),
			"patrol_radius": maxf(0.0, row[11].to_float())
		}

	file.close()
