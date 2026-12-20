extends Node
class_name CodexDB

## Шлях до CSV-таблиці записів Кодексу / Колекції
const CSV_PATH: String = "res://data/source/codex.csv"

static var _instance: CodexDB = null

# Упорядкований список та типізований кеш: { codex_id (String): CodexEntryData }
var _order: Array[String] = []
var _entries: Dictionary = {}
var _load_issues: Array[String] = []

## Повертає активний екземпляр бази даних Кодексу (належить GameDB)
static func get_instance() -> CodexDB:
	return _instance

func _ready() -> void:
	_instance = self
	reload_database()

## Повне перезавантаження записів Кодексу з CSV
func reload_database() -> void:
	_order.clear()
	_entries.clear()
	_load_issues.clear()
	_load_from_csv()

func has_entry(codex_id: String) -> bool:
	return _entries.has(codex_id)

func get_entry(codex_id: String) -> CodexEntryData:
	return _entries.get(codex_id, null) as CodexEntryData

func get_all_entries() -> Array[CodexEntryData]:
	var result: Array[CodexEntryData] = []
	for cid: String in _order:
		var entry: CodexEntryData = _entries.get(cid, null) as CodexEntryData
		if entry != null:
			result.append(entry)
	return result

func get_categories() -> Array[String]:
	var cats: Array[String] = []
	for cid: String in _order:
		var entry: CodexEntryData = _entries.get(cid, null) as CodexEntryData
		if entry != null and not entry.category.is_empty() and not cats.has(entry.category):
			cats.append(entry.category)
	return cats

func get_count() -> int:
	return _entries.size()

## Крос-таблична валідація записів Кодексу, предметів та назв бонусних статів
func validate(item_db: ItemDB) -> Array[String]:
	var issues: Array[String] = _load_issues.duplicate()

	for cid: String in _order:
		var entry: CodexEntryData = _entries.get(cid, null) as CodexEntryData
		if entry == null:
			continue

		if entry.required_items.is_empty():
			issues.append("CodexDB: У записі '%s' не вказано жодного предмета." % cid)
		for req: ItemQuantity in entry.required_items:
			if item_db != null and not item_db.has_item(req.item_id):
				issues.append("CodexDB: У записі '%s' вказано неіснуючий предмет '%s'." % [cid, req.item_id])

		if not entry.bonus_stat.is_empty() and not StatsComponent.VALID_STAT_NAMES.has(entry.bonus_stat):
			issues.append("CodexDB: У записі '%s' невідомий бонусний стат '%s'." % [cid, entry.bonus_stat])

	return issues

func _load_from_csv() -> void:
	var rows: Array[Dictionary] = CsvUtils.load_table(CSV_PATH, "CodexDB")

	for row: Dictionary in rows:
		var line_num: int = CsvUtils.get_line_number(row)
		var codex_id: String = CsvUtils.get_str(row, "id")
		if codex_id.is_empty():
			continue

		if _entries.has(codex_id):
			_load_issues.append("CodexDB (рядок %d): Дублікат ID '%s' — попередній запис перезаписано." % [line_num, codex_id])
		else:
			_order.append(codex_id)

		var entry: CodexEntryData = CodexEntryData.new()
		entry.id = codex_id
		entry.title = CsvUtils.get_str(row, "title", codex_id)
		entry.category = CsvUtils.get_str(row, "category")

		var raw_req: String = CsvUtils.get_str(row, "required_items")
		entry.required_items = CsvUtils.parse_item_qty_list(raw_req)
		if not raw_req.is_empty():
			for part: String in raw_req.split("|", false):
				if part.split(":").size() < 2:
					_load_issues.append("CodexDB (рядок %d, '%s'): Некоректний формат предмета '%s' (очікується id:qty)." % [line_num, codex_id, part])

		entry.bonus_stat = CsvUtils.get_str(row, "bonus_stat")
		entry.bonus_value = CsvUtils.get_float(row, "bonus_value", 0.0)
		entry.bonus_label = CsvUtils.get_str(row, "bonus_label")

		_entries[codex_id] = entry
