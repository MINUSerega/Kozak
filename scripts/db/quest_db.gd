extends Node
class_name QuestDB

## Шлях до CSV-таблиці квестів
const CSV_PATH: String = "res://data/source/quests.csv"

static var _instance: QuestDB = null

var _order: Array[String] = []
var _quests: Dictionary = {}
var _load_issues: Array[String] = []

static func get_instance() -> QuestDB:
	return _instance

func _ready() -> void:
	_instance = self
	reload_database()

## Повне перезавантаження квестів із CSV
func reload_database() -> void:
	_order.clear()
	_quests.clear()
	_load_issues.clear()
	_load_from_csv()

func has_quest(quest_id: String) -> bool:
	return _quests.has(quest_id)

func get_quest(quest_id: String) -> QuestData:
	return _quests.get(quest_id, null) as QuestData

func get_all_quests() -> Array[QuestData]:
	var result: Array[QuestData] = []
	for qid: String in _order:
		var q: QuestData = _quests.get(qid, null) as QuestData
		if q != null:
			result.append(q)
	return result

func get_count() -> int:
	return _quests.size()

## Крос-таблична валідація квестів (NPC, монстри, предмети, ланцюжки)
func validate(item_db: ItemDB, monster_db: MonsterDB, npc_db: NpcDB) -> Array[String]:
	var issues: Array[String] = _load_issues.duplicate()
	for qid: String in _order:
		var q: QuestData = _quests.get(qid, null) as QuestData
		if q == null:
			continue
		if npc_db != null and not q.giver_npc_id.is_empty() and not npc_db.has_npc(q.giver_npc_id):
			issues.append("QuestDB: У квесті '%s' невідомий giver_npc_id '%s'." % [qid, q.giver_npc_id])
		if npc_db != null and not q.turnin_npc_id.is_empty() and not npc_db.has_npc(q.turnin_npc_id):
			issues.append("QuestDB: У квесті '%s' невідомий turnin_npc_id '%s'." % [qid, q.turnin_npc_id])
		if not q.prereq_quest_id.is_empty() and not _quests.has(q.prereq_quest_id):
			issues.append("QuestDB: У квесті '%s' невідомий prereq_quest_id '%s'." % [qid, q.prereq_quest_id])

		match q.objective_type:
			QuestData.ObjectiveType.KILL:
				if monster_db != null and not monster_db.has_monster(q.target_id):
					issues.append("QuestDB: У квесті '%s' невідомий монстр '%s'." % [qid, q.target_id])
			QuestData.ObjectiveType.COLLECT:
				if item_db != null and not item_db.has_item(q.target_id):
					issues.append("QuestDB: У квесті '%s' невідомий предмет '%s'." % [qid, q.target_id])
			QuestData.ObjectiveType.TALK:
				if npc_db != null and not npc_db.has_npc(q.target_id):
					issues.append("QuestDB: У квесті '%s' невідомий цільовий NPC '%s'." % [qid, q.target_id])

		for rew: ItemQuantity in q.reward_items:
			if item_db != null and not item_db.has_item(rew.item_id):
				issues.append("QuestDB: У нагороді квесту '%s' невідомий предмет '%s'." % [qid, rew.item_id])
	return issues

func _load_from_csv() -> void:
	var rows: Array[Dictionary] = CsvUtils.load_table(CSV_PATH, "QuestDB")
	for row: Dictionary in rows:
		var line_num: int = CsvUtils.get_line_number(row)
		var qid: String = CsvUtils.get_str(row, "id")
		if qid.is_empty():
			continue

		if _quests.has(qid):
			_load_issues.append("QuestDB (рядок %d): Дублікат ID '%s' — попередній запис перезаписано." % [line_num, qid])
		else:
			_order.append(qid)

		var q: QuestData = QuestData.new()
		q.id = qid
		q.title = CsvUtils.get_str(row, "title", qid)
		q.description = CsvUtils.get_str(row, "description", "")
		q.giver_npc_id = CsvUtils.get_str(row, "giver_npc_id", "")
		q.turnin_npc_id = CsvUtils.get_str(row, "turnin_npc_id", q.giver_npc_id)
		q.objective_type = QuestData.parse_objective_type(CsvUtils.get_str(row, "objective_type", "KILL"))
		q.target_id = CsvUtils.get_str(row, "target_id", "")
		q.target_qty = maxi(1, CsvUtils.get_int(row, "target_qty", 1))
		q.consume_items = CsvUtils.get_bool(row, "consume_items", q.objective_type == QuestData.ObjectiveType.COLLECT)
		q.prereq_quest_id = CsvUtils.get_str(row, "prereq_quest_id", "")
		q.reward_gold = maxi(0, CsvUtils.get_int(row, "reward_gold", 0))
		q.reward_xp = maxi(0, CsvUtils.get_int(row, "reward_xp", 0))
		q.offer_dialogue = CsvUtils.get_str(row, "offer_dialogue", q.description)
		q.progress_dialogue = CsvUtils.get_str(row, "progress_dialogue", "")
		q.complete_dialogue = CsvUtils.get_str(row, "complete_dialogue", "")

		var raw_rewards: String = CsvUtils.get_str(row, "reward_items", "")
		if not raw_rewards.is_empty():
			for token: String in raw_rewards.split("|", false):
				var parts: PackedStringArray = token.strip_edges().split(":")
				if parts.is_empty():
					continue
				var item_id: String = parts[0].strip_edges()
				var qty: int = maxi(1, parts[1].strip_edges().to_int()) if parts.size() >= 2 else 1
				if not item_id.is_empty():
					var iq: ItemQuantity = ItemQuantity.new()
					iq.item_id = item_id
					iq.quantity = qty
					q.reward_items.append(iq)

		_quests[qid] = q
