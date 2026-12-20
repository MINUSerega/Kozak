extends RefCounted
class_name CsvUtils

## Службовий ключ номера рядка у словнику, що повертає load_table()
const LINE_KEY: String = "__line"

## Зчитує CSV-таблицю за назвами колонок із першого рядка (заголовка).
## Автоматично прибирає UTF-8 BOM, визначає роздільник ("," або ";") та пропускає порожні рядки.
## Кожен рядок повертається як Dictionary: { "header_lower": "trimmed_value", "__line": int }.
static func load_table(csv_path: String, owner_tag: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []

	if not FileAccess.file_exists(csv_path):
		push_warning("%s: Файл бази даних не знайдено -> %s" % [owner_tag, csv_path])
		return rows

	var file: FileAccess = FileAccess.open(csv_path, FileAccess.READ)
	if file == null:
		push_error("%s: Не вдалося відкрити файл -> %s" % [owner_tag, csv_path])
		return rows

	var first_line: String = file.get_line()
	var cleaned_first: String = _strip_bom(first_line)
	var delim: String = ";" if cleaned_first.contains(";") else ","
	file.seek(0)

	var raw_headers: PackedStringArray = file.get_csv_line(delim)
	if raw_headers.is_empty():
		file.close()
		push_warning("%s: Порожній рядок заголовків у файлі -> %s" % [owner_tag, csv_path])
		return rows

	var headers: Array[String] = []
	for i: int in range(raw_headers.size()):
		var h: String = raw_headers[i]
		if i == 0:
			h = _strip_bom(h)
		headers.append(h.strip_edges().to_lower())

	var line_number: int = 1
	while not file.eof_reached():
		var raw_row: PackedStringArray = file.get_csv_line(delim)
		line_number += 1

		if _is_empty_row(raw_row):
			continue

		var row_dict: Dictionary = {LINE_KEY: line_number}
		for col_idx: int in range(headers.size()):
			var col_name: String = headers[col_idx]
			if col_name.is_empty():
				continue
			var cell_val: String = raw_row[col_idx].strip_edges() if col_idx < raw_row.size() else ""
			row_dict[col_name] = cell_val

		rows.append(row_dict)

	file.close()
	return rows

## Повертає обрізане рядкове значення колонки або default_val, якщо колонка порожня / відсутня
static func get_str(row: Dictionary, col_name: String, default_val: String = "") -> String:
	var key: String = col_name.to_lower()
	if not row.has(key):
		return default_val
	var val: String = str(row[key]).strip_edges()
	return val if not val.is_empty() else default_val

## Повертає ціле значення колонки (підтримує порожні клітинки як default_val)
static func get_int(row: Dictionary, col_name: String, default_val: int = 0) -> int:
	var raw: String = get_str(row, col_name, "")
	if raw.is_empty():
		return default_val
	return raw.to_int() if raw.is_valid_int() else int(roundf(raw.to_float()))

## Повертає дробове значення колонки (підтримує порожні клітинки як default_val)
static func get_float(row: Dictionary, col_name: String, default_val: float = 0.0) -> float:
	var raw: String = get_str(row, col_name, "")
	if raw.is_empty():
		return default_val
	return raw.to_float()

## Повертає логічне значення колонки ("true", "1", "yes" -> true)
static func get_bool(row: Dictionary, col_name: String, default_val: bool = false) -> bool:
	var raw: String = get_str(row, col_name, "").to_lower()
	if raw.is_empty():
		return default_val
	return raw == "true" or raw == "1" or raw == "yes"

## Розбиває рядок-список (напр. "wpn_0001|arm_0001") на масив непорожніх рядків
static func get_str_list(row: Dictionary, col_name: String, sep: String = "|") -> Array[String]:
	var result: Array[String] = []
	var raw: String = get_str(row, col_name, "")
	if raw.is_empty():
		return result
	for part: String in raw.split(sep, false):
		var trimmed: String = part.strip_edges()
		if not trimmed.is_empty():
			result.append(trimmed)
	return result

## Парсить рядок формату "res_0001:2|res_0003:1" у масив типізованих ItemQuantity
static func parse_item_qty_list(raw: String) -> Array[ItemQuantity]:
	var result: Array[ItemQuantity] = []
	var cleaned: String = raw.strip_edges()
	if cleaned.is_empty() or cleaned.to_lower() == "none":
		return result
	for part: String in cleaned.split("|", false):
		var kv: PackedStringArray = part.split(":")
		if kv.size() >= 2:
			var item_id: String = kv[0].strip_edges()
			var qty: int = maxi(1, kv[1].strip_edges().to_int())
			if not item_id.is_empty():
				result.append(ItemQuantity.new(item_id, qty))
	return result

## Парсить рядок дропу формату "res_0001:0.9:1:5|wpn_0001:0.2:1:1" у масив MonsterDropEntry
static func parse_drop_list(raw: String) -> Array[MonsterDropEntry]:
	var result: Array[MonsterDropEntry] = []
	var cleaned: String = raw.strip_edges()
	if cleaned.is_empty() or cleaned.to_lower() == "none":
		return result
	for entry: String in cleaned.split("|", false):
		var parts: PackedStringArray = entry.split(":")
		if parts.size() < 4:
			continue
		var item_id: String = parts[0].strip_edges()
		if item_id.is_empty():
			continue
		var chance: float = clampf(parts[1].strip_edges().to_float(), 0.0, 1.0)
		var min_qty: int = maxi(1, parts[2].strip_edges().to_int())
		var max_qty: int = maxi(min_qty, parts[3].strip_edges().to_int())
		result.append(MonsterDropEntry.new(item_id, chance, min_qty, max_qty))
	return result

## Повертає номер рядка у вихідному CSV для інформативних повідомлень валідації
static func get_line_number(row: Dictionary) -> int:
	return int(row.get(LINE_KEY, 0))

static func _strip_bom(text: String) -> String:
	if text.length() > 0 and text.unicode_at(0) == 0xFEFF:
		return text.substr(1)
	return text

static func _is_empty_row(raw_row: PackedStringArray) -> bool:
	for cell: String in raw_row:
		if not cell.strip_edges().is_empty():
			return false
	return true
