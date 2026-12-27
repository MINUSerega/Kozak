extends Node
class_name QuestComponent

## Сигнал будь-якої зміни стану або прогресу квестів (оновлює журнал та знаки ! / ? над NPC)
signal quests_updated
signal quest_accepted(quest_id: String)
signal quest_completed(quest_id: String)

enum QuestState {
	LOCKED = 0,
	AVAILABLE = 1,
	IN_PROGRESS = 2,
	READY = 3,
	COMPLETED = 4
}

# Активні квести: { quest_id (String): int_progress }
var _active: Dictionary = {}
# Завершені квести: { quest_id (String): true }
var _completed: Dictionary = {}

func is_active(quest_id: String) -> bool:
	return _active.has(quest_id)

func is_completed(quest_id: String) -> bool:
	return bool(_completed.get(quest_id, false))

func get_active_ids() -> Array[String]:
	var result: Array[String] = []
	for k: Variant in _active.keys():
		result.append(str(k))
	return result

func get_completed_ids() -> Array[String]:
	var result: Array[String] = []
	for k: Variant in _completed.keys():
		if bool(_completed[k]):
			result.append(str(k))
	return result

## Повертає поточний числовий прогрес виконання цілі квесту
func get_progress(quest_id: String, player: Player) -> int:
	var db: QuestDB = GameDB.quests
	if db == null:
		return 0
	var q: QuestData = db.get_quest(quest_id)
	if q == null:
		return 0
	if is_completed(quest_id):
		return q.target_qty
	if not is_active(quest_id):
		return 0

	match q.objective_type:
		QuestData.ObjectiveType.COLLECT:
			if player != null and is_instance_valid(player):
				return mini(q.target_qty, player.count_item_by_id(q.target_id))
			return 0
		QuestData.ObjectiveType.TALK:
			# Як тільки квест-посилку взято — можна одразу здавати цільовому NPC
			return q.target_qty
		_:
			return mini(q.target_qty, maxi(0, int(_active.get(quest_id, 0))))

## Визначає точний стан квесту для поточного гравця
func get_quest_state(quest_id: String, player: Player) -> QuestState:
	if is_completed(quest_id):
		return QuestState.COMPLETED
	var db: QuestDB = GameDB.quests
	if db == null:
		return QuestState.LOCKED
	var q: QuestData = db.get_quest(quest_id)
	if q == null:
		return QuestState.LOCKED

	if is_active(quest_id):
		var cur: int = get_progress(quest_id, player)
		return QuestState.READY if cur >= q.target_qty else QuestState.IN_PROGRESS

	if not q.prereq_quest_id.is_empty() and not is_completed(q.prereq_quest_id):
		return QuestState.LOCKED
	return QuestState.AVAILABLE

## Приймає доступний квест у журнал гравця
func accept_quest(quest_id: String, player: Player) -> bool:
	if get_quest_state(quest_id, player) != QuestState.AVAILABLE:
		return false
	_active[quest_id] = 0
	AudioManager.play_sfx("quest_accept")
	quest_accepted.emit(quest_id)
	quests_updated.emit()

	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave()
	return true

## Реєструє вбивство ворога для всіх активних KILL-квестів
func notify_enemy_killed(monster_id: String) -> void:
	if monster_id.is_empty() or _active.is_empty():
		return
	var db: QuestDB = GameDB.quests
	if db == null:
		return
	var changed: bool = false
	for key: Variant in _active.keys():
		var qid: String = str(key)
		var q: QuestData = db.get_quest(qid)
		if q == null or q.objective_type != QuestData.ObjectiveType.KILL:
			continue
		if q.target_id != monster_id:
			continue
		var cur: int = int(_active[qid])
		if cur < q.target_qty:
			_active[qid] = cur + 1
			changed = true
	if changed:
		quests_updated.emit()
		var save_mgr: SaveManager = SaveManager.get_instance()
		if save_mgr != null:
			save_mgr.request_autosave()

## Здає готовий квест, забирає квестові речі (якщо потрібно), перевіряє місце під нагороди й видає їх
func turn_in_quest(quest_id: String, player: Player) -> Dictionary:
	if player == null or not is_instance_valid(player):
		return {"ok": false, "error": ""}
	var db: QuestDB = GameDB.quests
	var item_db: ItemDB = GameDB.items
	if db == null:
		return {"ok": false, "error": ""}
	var q: QuestData = db.get_quest(quest_id)
	if q == null:
		return {"ok": false, "error": ""}
	if get_quest_state(quest_id, player) != QuestState.READY:
		return {"ok": false, "error": ""}

	# 1. Перевіряємо, чи вмістяться предмети-нагороди в сумку (з урахуванням слотів, що звільняться при здачі)
	var reward_objs: Array[ItemData] = []
	if item_db != null:
		for rew: ItemQuantity in q.reward_items:
			var obj: ItemData = item_db.create_item(rew.item_id, maxi(1, rew.quantity))
			if obj != null:
				reward_objs.append(obj)

	var freed_slots: int = 0
	if q.objective_type == QuestData.ObjectiveType.COLLECT and q.consume_items:
		if player.count_item_by_id(q.target_id) == q.target_qty:
			freed_slots = player.count_item_stacks_by_id(q.target_id)

	if not reward_objs.is_empty() and not player.can_fit_items(reward_objs, freed_slots):
		player.notify_inventory_full()
		return {"ok": false, "error": LocalizationManager.t("INV_FULL_NOTICE")}

	# 2. Забираємо предмети для COLLECT-квесту
	if q.objective_type == QuestData.ObjectiveType.COLLECT and q.consume_items:
		if not player.remove_item_by_id(q.target_id, q.target_qty):
			return {"ok": false, "error": ""}

	# 3. Завершуємо квест і нараховуємо нагороди
	_active.erase(quest_id)
	_completed[quest_id] = true

	if q.reward_gold > 0:
		player.add_gold(q.reward_gold)
	if q.reward_xp > 0:
		player.add_experience(q.reward_xp)
	for rew_item: ItemData in reward_objs:
		player.add_item(rew_item)

	quest_completed.emit(quest_id)
	AudioManager.play_sfx("quest_complete")
	if player.achievements != null:
		player.achievements.add_stat("quests_completed", 1.0, player)
	quests_updated.emit()

	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave(true)
	return {"ok": true, "error": ""}

## Повне скидання всіх активних і завершених квестів (для тестування через Адмін-панель)
func reset_all_quests() -> void:
	_active.clear()
	_completed.clear()
	quests_updated.emit()
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave(true)

## Повертає групування актуальних квестів для діалогу з конкретним NPC
func get_quests_for_npc(npc_id: String, player: Player) -> Dictionary:
	var turnin_list: Array[QuestData] = []
	var available_list: Array[QuestData] = []
	var progress_list: Array[QuestData] = []

	var db: QuestDB = GameDB.quests
	if db != null and not npc_id.is_empty():
		for q: QuestData in db.get_all_quests():
			var st: QuestState = get_quest_state(q.id, player)
			if st == QuestState.READY and q.turnin_npc_id == npc_id:
				turnin_list.append(q)
			elif st == QuestState.AVAILABLE and q.giver_npc_id == npc_id:
				available_list.append(q)
			elif st == QuestState.IN_PROGRESS and (q.turnin_npc_id == npc_id or q.giver_npc_id == npc_id):
				progress_list.append(q)

	return {
		"turnin": turnin_list,
		"available": available_list,
		"in_progress": progress_list
	}

## Визначає стан квестового маркера над головою NPC (пріоритет: Золотий ? > Золотий ! > Срібний ?)
func get_npc_marker_state(npc_id: String, player: Player) -> NpcBase.QuestMarkerState:
	var grouped: Dictionary = get_quests_for_npc(npc_id, player)
	var turnin_list: Array[QuestData] = grouped["turnin"] as Array[QuestData]
	if not turnin_list.is_empty():
		return NpcBase.QuestMarkerState.READY_TO_TURN_IN
	var available_list: Array[QuestData] = grouped["available"] as Array[QuestData]
	if not available_list.is_empty():
		return NpcBase.QuestMarkerState.AVAILABLE
	var progress_list: Array[QuestData] = grouped["in_progress"] as Array[QuestData]
	if not progress_list.is_empty():
		return NpcBase.QuestMarkerState.IN_PROGRESS
	return NpcBase.QuestMarkerState.NONE

## Формує людиночитабельний рядок цілі квесту з поточним прогресом
static func format_objective_text(q: QuestData, current_qty: int) -> String:
	if q == null:
		return ""
	match q.objective_type:
		QuestData.ObjectiveType.KILL:
			var mob_name: String = q.target_id
			if GameDB.monsters != null:
				var m: MonsterData = GameDB.monsters.get_monster(q.target_id)
				if m != null:
					mob_name = LocalizationManager.mob_name(m.id, m.monster_name)
			return LocalizationManager.tf("QST_OBJ_KILL_FMT", [mob_name, mini(current_qty, q.target_qty), q.target_qty])
		QuestData.ObjectiveType.COLLECT:
			var item_name: String = q.target_id
			if GameDB.items != null:
				var it: ItemData = GameDB.items.create_item(q.target_id, 1)
				if it != null:
					item_name = it.get_localized_name()
			return LocalizationManager.tf("QST_OBJ_COLLECT_FMT", [item_name, mini(current_qty, q.target_qty), q.target_qty])
		QuestData.ObjectiveType.TALK:
			var npc_name: String = q.target_id
			if GameDB.npcs != null:
				var n: NpcData = GameDB.npcs.get_npc(q.target_id)
				if n != null:
					npc_name = LocalizationManager.npc_name(n.id, n.npc_name)
			return LocalizationManager.tf("QST_OBJ_TALK_FMT", [npc_name])
	return ""

## Серіалізація для SaveManager та Steam Cloud
func to_dict() -> Dictionary:
	return {
		"active": _active.duplicate(),
		"completed": _completed.duplicate()
	}

## Відновлення зі збереження
func from_dict(data: Dictionary) -> void:
	_active.clear()
	_completed.clear()

	var raw_active: Variant = data.get("active", {})
	if raw_active is Dictionary:
		for k: Variant in (raw_active as Dictionary).keys():
			var qid: String = str(k)
			if not qid.is_empty():
				_active[qid] = maxi(0, int((raw_active as Dictionary)[k]))

	var raw_completed: Variant = data.get("completed", {})
	if raw_completed is Dictionary:
		for k: Variant in (raw_completed as Dictionary).keys():
			var qid: String = str(k)
			if not qid.is_empty() and bool((raw_completed as Dictionary)[k]):
				_completed[qid] = true

	quests_updated.emit()
