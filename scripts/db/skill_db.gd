extends Node
class_name SkillDB

## Шлях до CSV-таблиці активних навичок зброї
const CSV_PATH: String = "res://data/source/skills.csv"

static var _instance: SkillDB = null

var _order: Array[String] = []
var _skills: Dictionary = {}
var _load_issues: Array[String] = []

static func get_instance() -> SkillDB:
	return _instance

func _ready() -> void:
	_instance = self
	reload_database()

## Повне перезавантаження навичок із CSV
func reload_database() -> void:
	SkillData.clear_icon_cache()
	_order.clear()
	_skills.clear()
	_load_issues.clear()
	_load_from_csv()

func has_skill(skill_id: String) -> bool:
	return _skills.has(skill_id)

func get_skill(skill_id: String) -> SkillData:
	return _skills.get(skill_id, null) as SkillData

func get_all_skills() -> Array[SkillData]:
	var result: Array[SkillData] = []
	for sid: String in _order:
		var s: SkillData = _skills.get(sid, null) as SkillData
		if s != null:
			result.append(s)
	return result

func get_skills_for_branch(branch_id: String) -> Array[SkillData]:
	var result: Array[SkillData] = []
	for sid: String in _order:
		var s: SkillData = _skills.get(sid, null) as SkillData
		if s != null and s.weapon_branch == branch_id:
			result.append(s)
	return result

func get_count() -> int:
	return _skills.size()

## Валідація таблиці навичок (ID, іконки, відкати, вартість MP)
func validate() -> Array[String]:
	var issues: Array[String] = _load_issues.duplicate()
	for sid: String in _order:
		var s: SkillData = _skills.get(sid, null) as SkillData
		if s == null:
			continue
		if not sid.begins_with("skl_"):
			issues.append("SkillDB: ID '%s' не відповідає префіксу 'skl_'." % sid)
		if s.cooldown < 0.5:
			issues.append("SkillDB: У навичці '%s' надто малий cooldown (%.2f)." % [sid, s.cooldown])
		if not s.icon_path.is_empty() and not ResourceLoader.exists(s.icon_path):
			issues.append("SkillDB: У навичці '%s' не знайдено іконку '%s'." % [sid, s.icon_path])
	return issues

func _load_from_csv() -> void:
	var rows: Array[Dictionary] = CsvUtils.load_table(CSV_PATH, "SkillDB")
	for row: Dictionary in rows:
		var line_num: int = CsvUtils.get_line_number(row)
		var sid: String = CsvUtils.get_str(row, "id")
		if sid.is_empty():
			continue

		if _skills.has(sid):
			_load_issues.append("SkillDB (рядок %d): Дублікат ID '%s' — попередній запис перезаписано." % [line_num, sid])
		else:
			_order.append(sid)

		var s: SkillData = SkillData.new()
		s.id = sid
		s.weapon_branch = CsvUtils.get_str(row, "weapon_branch", "blade")
		s.skill_type = SkillData.parse_skill_type(CsvUtils.get_str(row, "skill_type", "HEAVY_STRIKE"))
		s.required_mastery = maxi(1, CsvUtils.get_int(row, "required_mastery", 1))
		s.max_rank = maxi(1, CsvUtils.get_int(row, "max_rank", 5))
		s.mana_cost = maxf(0.0, CsvUtils.get_float(row, "mana_cost", 10.0))
		s.cooldown = maxf(0.5, CsvUtils.get_float(row, "cooldown", 5.0))
		s.damage_mult = maxf(0.0, CsvUtils.get_float(row, "damage_mult", 1.5))
		s.range_px = maxf(0.0, CsvUtils.get_float(row, "range_px", 160.0))
		s.duration_sec = maxf(0.0, CsvUtils.get_float(row, "duration_sec", 0.0))
		s.buff_value = maxf(0.0, CsvUtils.get_float(row, "buff_value", 0.0))
		s.crit_bonus = clampf(CsvUtils.get_float(row, "crit_bonus", 0.0), 0.0, 1.0)
		s.icon_path = CsvUtils.get_str(row, "icon_path", "")
		s.title = CsvUtils.get_str(row, "title", sid)
		s.description = CsvUtils.get_str(row, "description", "")

		_skills[sid] = s
