extends Node
class_name AchievementDB

## Шлях до CSV-таблиці досягнень
const CSV_PATH: String = "res://data/source/achievements.csv"

static var _instance: AchievementDB = null

var _order: Array[String] = []
var _achievements: Dictionary = {}
var _load_issues: Array[String] = []

static func get_instance() -> AchievementDB:
	return _instance

func _ready() -> void:
	_instance = self
	reload_database()

## Повне перезавантаження досягнень із CSV
func reload_database() -> void:
	_order.clear()
	_achievements.clear()
	_load_issues.clear()
	_load_from_csv()

func has_achievement(ach_id: String) -> bool:
	return _achievements.has(ach_id)

func get_achievement(ach_id: String) -> AchievementData:
	return _achievements.get(ach_id, null) as AchievementData

func get_all_achievements() -> Array[AchievementData]:
	var result: Array[AchievementData] = []
	for ach_id: String in _order:
		var a: AchievementData = _achievements.get(ach_id, null) as AchievementData
		if a != null:
			result.append(a)
	return result

func get_count() -> int:
	return _achievements.size()

## Валідація таблиці досягнень (ID, stat_key, Steam API ID, цільові значення)
func validate() -> Array[String]:
	var issues: Array[String] = _load_issues.duplicate()
	var seen_steam_ids: Dictionary = {}
	for ach_id: String in _order:
		var a: AchievementData = _achievements.get(ach_id, null) as AchievementData
		if a == null:
			continue
		if not ach_id.begins_with("ach_"):
			issues.append("AchievementDB: ID '%s' не відповідає префіксу 'ach_'." % ach_id)
		if not AchievementData.VALID_STAT_KEYS.has(a.stat_key):
			issues.append("AchievementDB: У досягненні '%s' невідомий stat_key '%s'." % [ach_id, a.stat_key])
		if a.target_value < 1:
			issues.append("AchievementDB: У досягненні '%s' некоректний target_value (%d)." % [ach_id, a.target_value])
		if a.steam_id.is_empty():
			issues.append("AchievementDB: У досягненні '%s' не задано steam_id." % ach_id)
		elif seen_steam_ids.has(a.steam_id):
			issues.append("AchievementDB: Дублікат steam_id '%s' у досягненні '%s'." % [a.steam_id, ach_id])
		else:
			seen_steam_ids[a.steam_id] = true
	return issues

func _load_from_csv() -> void:
	var rows: Array[Dictionary] = CsvUtils.load_table(CSV_PATH, "AchievementDB")
	for row: Dictionary in rows:
		var line_num: int = CsvUtils.get_line_number(row)
		var ach_id: String = CsvUtils.get_str(row, "id")
		if ach_id.is_empty():
			continue

		if _achievements.has(ach_id):
			_load_issues.append("AchievementDB (рядок %d): Дублікат ID '%s' — попередній запис перезаписано." % [line_num, ach_id])
		else:
			_order.append(ach_id)

		var a: AchievementData = AchievementData.new()
		a.id = ach_id
		a.steam_id = CsvUtils.get_str(row, "steam_id", ach_id.to_upper())
		a.title = CsvUtils.get_str(row, "title", ach_id)
		a.description = CsvUtils.get_str(row, "description", "")
		a.stat_key = CsvUtils.get_str(row, "stat_key", "enemies_killed")
		a.target_value = maxi(1, CsvUtils.get_int(row, "target_value", 1))
		a.reward_gold = maxi(0, CsvUtils.get_int(row, "reward_gold", 0))
		a.reward_premium = maxi(0, CsvUtils.get_int(row, "reward_premium", 0))
		a.reward_xp = maxi(0, CsvUtils.get_int(row, "reward_xp", 0))

		_achievements[ach_id] = a
