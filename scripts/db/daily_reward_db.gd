extends Node
class_name DailyRewardDB

## Шлях до CSV-таблиці 30-денного циклу щоденних нагород за вхід
const CSV_PATH: String = "res://data/source/daily_rewards.csv"
const CYCLE_DAYS: int = 30

static var _instance: DailyRewardDB = null

var _days_order: Array[int] = []
var _rewards: Dictionary = {}
var _load_issues: Array[String] = []

static func get_instance() -> DailyRewardDB:
	return _instance

func _ready() -> void:
	_instance = self
	reload_database()

## Повне перезавантаження таблиці щоденних нагород із CSV
func reload_database() -> void:
	_days_order.clear()
	_rewards.clear()
	_load_issues.clear()
	_load_from_csv()

func has_day(day_num: int) -> bool:
	return _rewards.has(day_num)

func get_reward(day_num: int) -> DailyRewardData:
	return _rewards.get(day_num, null) as DailyRewardData

func get_all_rewards() -> Array[DailyRewardData]:
	var result: Array[DailyRewardData] = []
	for d: int in _days_order:
		var r: DailyRewardData = _rewards.get(d, null) as DailyRewardData
		if r != null:
			result.append(r)
	return result

func get_count() -> int:
	return _rewards.size()

## Крос-таблична валідація: перевіряє дні 1..30, кількість та існування предметів в ItemDB
func validate(item_db: ItemDB) -> Array[String]:
	var issues: Array[String] = _load_issues.duplicate()
	for day_num: int in range(1, CYCLE_DAYS + 1):
		if not _rewards.has(day_num):
			issues.append("DailyRewardDB: Відсутня нагорода для дня %d (очікується 1..%d)." % [day_num, CYCLE_DAYS])
	for d: int in _days_order:
		var r: DailyRewardData = _rewards.get(d, null) as DailyRewardData
		if r == null:
			continue
		if r.quantity < 1:
			issues.append("DailyRewardDB: Некоректна кількість (%d) для дня %d." % [r.quantity, d])
		if r.reward_type == DailyRewardData.RewardType.ITEM:
			if r.item_id.is_empty() or (item_db != null and not item_db.has_item(r.item_id)):
				issues.append("DailyRewardDB: У дні %d невідомий предмет '%s'." % [d, r.item_id])
	return issues

func _load_from_csv() -> void:
	var rows: Array[Dictionary] = CsvUtils.load_table(CSV_PATH, "DailyRewardDB")
	for row: Dictionary in rows:
		var line_num: int = CsvUtils.get_line_number(row)
		var day_num: int = CsvUtils.get_int(row, "day", 0)
		if day_num < 1 or day_num > CYCLE_DAYS:
			_load_issues.append("DailyRewardDB (рядок %d): Некоректний номер дня '%d'." % [line_num, day_num])
			continue

		if _rewards.has(day_num):
			_load_issues.append("DailyRewardDB (рядок %d): Дублікат дня %d — попередній запис перезаписано." % [line_num, day_num])
		else:
			_days_order.append(day_num)

		var entry: DailyRewardData = DailyRewardData.new()
		entry.day = day_num
		entry.reward_type = DailyRewardData.parse_reward_type(CsvUtils.get_str(row, "reward_type", "ITEM"))
		entry.item_id = CsvUtils.get_str(row, "item_id", "")
		entry.quantity = maxi(1, CsvUtils.get_int(row, "quantity", 1))
		entry.is_milestone = CsvUtils.get_bool(row, "is_milestone", day_num == CYCLE_DAYS)

		_rewards[day_num] = entry

	_days_order.sort()
