extends Node
class_name CodexDB

## Шлях до CSV-таблиці записів Кодексу / Колекції
const CSV_PATH: String = "res://data/source/codex.csv"

static var _instance: CodexDB = null

var _order: Array[String] = []
var _entries: Dictionary = {}

## Повертає активний екземпляр бази даних Кодексу
static func get_instance() -> CodexDB:
	return _instance

func _ready() -> void:
	_instance = self
	reload_database()

## Повне перезавантаження записів Кодексу з CSV
func reload_database() -> void:
	_order.clear()
	_entries.clear()
	_load_from_csv()

func get_all_entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for cid: String in _order:
		result.append(_entries[cid] as Dictionary)
	return result

func get_entry(codex_id: String) -> Dictionary:
	return _entries.get(codex_id, {}) as Dictionary

func get_categories() -> Array[String]:
	var cats: Array[String] = []
	for cid: String in _order:
		var entry: Dictionary = _entries[cid] as Dictionary
		var cat: String = str(entry.get("category", ""))
		if not cat.is_empty() and not cats.has(cat):
			cats.append(cat)
	return cats

func _load_from_csv() -> void:
	if not FileAccess.file_exists(CSV_PATH):
		push_warning("CodexDB: Файл бази Кодексу не знайдено -> " + CSV_PATH)
		return

	var file: FileAccess = FileAccess.open(CSV_PATH, FileAccess.READ)
	if file == null:
		push_error("CodexDB: Не вдалося відкрити файл -> " + CSV_PATH)
		return

	var first_line: String = file.get_line()
	var delim: String = ";" if first_line.contains(";") else ","
	file.seek(0)

	var _headers: PackedStringArray = file.get_csv_line(delim)

	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line(delim)
		if row.size() < 7:
			continue

		var codex_id: String = row[0].strip_edges()
		if codex_id.is_empty():
			continue

		var req_list: Array[Dictionary] = []
		var raw_req: String = row[3].strip_edges()
		for part: String in raw_req.split("|", false):
			var kv: PackedStringArray = part.split(":")
			if kv.size() >= 2:
				req_list.append({
					"item_id": kv[0].strip_edges(),
					"qty": maxi(1, kv[1].to_int())
				})

		_order.append(codex_id)
		_entries[codex_id] = {
			"id": codex_id,
			"title": row[1].strip_edges(),
			"category": row[2].strip_edges(),
			"required_items": req_list,
			"bonus_stat": row[4].strip_edges(),
			"bonus_value": row[5].to_float(),
			"bonus_label": row[6].strip_edges()
		}

	file.close()
