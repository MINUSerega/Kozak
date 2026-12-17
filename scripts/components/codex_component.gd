extends Node
class_name CodexComponent

## Сигнал оновлення прогресу Кодексу
signal codex_updated
## Сигнал завершення колекції та отримання перманентного бонусу
signal collection_completed(codex_id: String, title: String, bonus_label: String)

@export var stats_component: StatsComponent

# Зареєстровані предмети: { codex_id (String): { item_id (String): int } }
var _registered: Dictionary = {}
# Завершені колекції: { codex_id (String): bool }
var _completed: Dictionary = {}

func _ready() -> void:
	if stats_component == null and get_parent() != null:
		stats_component = get_parent().get_node_or_null("StatsComponent") as StatsComponent

func get_registered_qty(codex_id: String, item_id: String) -> int:
	if not _registered.has(codex_id):
		return 0
	var item_map: Dictionary = _registered[codex_id] as Dictionary
	return maxi(0, int(item_map.get(item_id, 0)))

func is_collection_completed(codex_id: String) -> bool:
	return bool(_completed.get(codex_id, false))

func get_completed_count() -> int:
	var count: int = 0
	for cid: Variant in _completed.keys():
		if bool(_completed[cid]):
			count += 1
	return count

## Повертає список локалізованих текстів усіх активних перманентних бонусів Кодексу
func get_active_bonus_labels() -> Array[String]:
	var labels: Array[String] = []
	var db: CodexDB = CodexDB.get_instance()
	if db == null:
		return labels
	for entry: Dictionary in db.get_all_entries():
		var cid: String = str(entry.get("id", ""))
		if is_collection_completed(cid):
			labels.append(LocalizationManager.codex_bonus(cid, str(entry.get("bonus_label", ""))))
	return labels

## Реєстрація предмета (або дублікатів) із сумки гравця в обраний запис Кодексу
func register_item(codex_id: String, item_id: String, player: Player) -> int:
	if player == null or not is_instance_valid(player) or is_collection_completed(codex_id):
		return 0

	var db: CodexDB = CodexDB.get_instance()
	if db == null:
		return 0

	var entry: Dictionary = db.get_entry(codex_id)
	if entry.is_empty():
		return 0

	var target_qty: int = 0
	var req_items: Array = entry.get("required_items", []) as Array
	for req_var: Variant in req_items:
		if req_var is Dictionary:
			var req_dict: Dictionary = req_var as Dictionary
			if str(req_dict.get("item_id", "")) == item_id:
				target_qty = int(req_dict.get("qty", 1))
				break

	if target_qty <= 0:
		return 0

	var already_reg: int = get_registered_qty(codex_id, item_id)
	var needed: int = target_qty - already_reg
	if needed <= 0:
		return 0

	var player_has: int = player.count_item_by_id(item_id)
	if player_has <= 0:
		return 0

	var to_consume: int = mini(needed, player_has)
	if not player.remove_item_by_id(item_id, to_consume):
		return 0

	if not _registered.has(codex_id):
		_registered[codex_id] = {}
	var item_map: Dictionary = _registered[codex_id] as Dictionary
	item_map[item_id] = already_reg + to_consume

	var completed_now: bool = _check_and_complete_collection(codex_id, entry)
	codex_updated.emit()

	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave(completed_now)

	return to_consume

func _check_and_complete_collection(codex_id: String, entry: Dictionary) -> bool:
	if is_collection_completed(codex_id):
		return false

	var req_items: Array = entry.get("required_items", []) as Array
	for req_var: Variant in req_items:
		if req_var is Dictionary:
			var req_dict: Dictionary = req_var as Dictionary
			var req_id: String = str(req_dict.get("item_id", ""))
			var req_qty: int = int(req_dict.get("qty", 1))
			if get_registered_qty(codex_id, req_id) < req_qty:
				return false

	_completed[codex_id] = true
	_apply_single_bonus(codex_id, entry)
	collection_completed.emit(
		codex_id,
		str(entry.get("title", "")),
		str(entry.get("bonus_label", ""))
	)
	return true

func _apply_single_bonus(codex_id: String, entry: Dictionary) -> void:
	if stats_component == null or not is_instance_valid(stats_component):
		return
	var stat_name: String = str(entry.get("bonus_stat", ""))
	var bonus_val: float = float(entry.get("bonus_value", 0.0))
	if not stat_name.is_empty() and not is_zero_approx(bonus_val):
		stats_component.add_modifier(stat_name, "codex_" + codex_id, bonus_val)

## Повне повторне застосування всіх відкритих бонусів Кодексу до StatsComponent
func apply_all_bonuses() -> void:
	var db: CodexDB = CodexDB.get_instance()
	if db == null or stats_component == null:
		return

	# Спочатку прибираємо старі модифікатори Кодексу (на випадок завантаження іншого сейву)
	for entry: Dictionary in db.get_all_entries():
		var cid: String = str(entry.get("id", ""))
		stats_component.remove_all_modifiers_from_source("codex_" + cid)
		if is_collection_completed(cid):
			_apply_single_bonus(cid, entry)

## Серіалізація Кодексу для SaveManager / Steam Cloud
func to_dict() -> Dictionary:
	return {
		"registered": _registered.duplicate(true),
		"completed": _completed.duplicate(true)
	}

## Відновлення Кодексу зі збереження
func from_dict(data: Dictionary) -> void:
	_registered.clear()
	_completed.clear()

	var reg_val: Variant = data.get("registered", {})
	if reg_val is Dictionary:
		var reg_dict: Dictionary = reg_val as Dictionary
		for cid_key: Variant in reg_dict.keys():
			var cid: String = str(cid_key)
			var inner_val: Variant = reg_dict[cid_key]
			if inner_val is Dictionary:
				var inner_clean: Dictionary = {}
				var inner_dict: Dictionary = inner_val as Dictionary
				for item_key: Variant in inner_dict.keys():
					inner_clean[str(item_key)] = maxi(0, int(inner_dict[item_key]))
				_registered[cid] = inner_clean

	var comp_val: Variant = data.get("completed", {})
	if comp_val is Dictionary:
		var comp_dict: Dictionary = comp_val as Dictionary
		for cid_key: Variant in comp_dict.keys():
			if bool(comp_dict[cid_key]):
				_completed[str(cid_key)] = true

	apply_all_bonuses()
	codex_updated.emit()
