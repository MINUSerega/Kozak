extends Node
class_name BuffComponent

## Сигнал зміни активних бафів (оновлює HUDBuffBar та вікно характеристик)
signal buffs_updated

## Реєстр бафів від їжі та алхімічних еліксирів (по ID предмета з items.csv)
const CONSUMABLE_BUFFS: Dictionary = {
	"con_0005": {
		"duration": 120.0,
		"mods": {"physical_damage": 10.0, "health_regeneration": 4.0},
		"accent": Color(0.95, 0.72, 0.32, 1.0),
		"summary_key": "BUFF_DESC_KULISH"
	},
	"con_0006": {
		"duration": 120.0,
		"mods": {"movement_speed": 45.0, "mana_regeneration": 4.0},
		"accent": Color(0.46, 0.80, 1.0, 1.0),
		"summary_key": "BUFF_DESC_UZVAR"
	},
	"con_0007": {
		"duration": 90.0,
		"mods": {"physical_damage": 18.0, "critical_chance": 0.08},
		"accent": Color(1.0, 0.48, 0.36, 1.0),
		"summary_key": "BUFF_DESC_ELIXIR_ATK"
	},
	"con_0008": {
		"duration": 90.0,
		"mods": {"armor": 12.0, "max_health": 60.0},
		"accent": Color(0.46, 0.88, 0.56, 1.0),
		"summary_key": "BUFF_DESC_ELIXIR_DEF"
	}
}

@export var stats_component: StatsComponent = null
@export var health_component: HealthComponent = null

## Активні тимчасові бафи від їжі та еліксирів: { item_id: Dictionary }
var _active: Dictionary = {}

static func is_buff_consumable(item_id: String) -> bool:
	return CONSUMABLE_BUFFS.has(item_id)

func _ready() -> void:
	var parent_node: Node = get_parent()
	if parent_node != null:
		if stats_component == null:
			stats_component = parent_node.get_node_or_null("StatsComponent") as StatsComponent
		if health_component == null:
			health_component = parent_node.get_node_or_null("HealthComponent") as HealthComponent

## Застосовує або оновлює баф від їжі чи еліксиру
func apply_consumable_buff(item: ItemData) -> bool:
	if item == null or not CONSUMABLE_BUFFS.has(item.id):
		return false
	var spec: Dictionary = CONSUMABLE_BUFFS[item.id] as Dictionary
	var dur: float = maxf(5.0, float(spec.get("duration", 60.0)))
	_activate_buff_entry(item.id, dur)
	buffs_updated.emit()
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave()
	return true

func _activate_buff_entry(item_id: String, remaining_sec: float) -> void:
	if not CONSUMABLE_BUFFS.has(item_id):
		return
	var spec: Dictionary = CONSUMABLE_BUFFS[item_id] as Dictionary
	var total_dur: float = maxf(5.0, float(spec.get("duration", 60.0)))
	var mods: Dictionary = spec.get("mods", {}) as Dictionary
	var src_key: String = "consumable_buff_" + item_id

	if stats_component != null and is_instance_valid(stats_component):
		for stat_k: Variant in mods.keys():
			stats_component.add_modifier(str(stat_k), src_key, float(mods[stat_k]))
	if health_component != null and is_instance_valid(health_component):
		health_component.sync_max_health()

	var icon_path: String = ""
	var title_str: String = item_id
	if GameDB.items != null:
		var tmpl: ItemData = GameDB.items.get_template(item_id)
		if tmpl != null:
			icon_path = tmpl.icon_path
			title_str = tmpl.get_localized_name()

	_active[item_id] = {
		"id": item_id,
		"remaining": clampf(remaining_sec, 0.1, total_dur),
		"duration": total_dur,
		"icon_path": icon_path,
		"title": title_str,
		"accent": spec.get("accent", UIPalette.GOLD_BRIGHT) as Color,
		"summary_key": str(spec.get("summary_key", ""))
	}

func has_active_buffs() -> bool:
	return not _active.is_empty()

## Повертає перелік активних бафів їжі/еліксирів для HUDBuffBar
func get_active_buffs() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for k: Variant in _active.keys():
		var entry: Variant = _active[k]
		if entry is Dictionary:
			var d: Dictionary = entry as Dictionary
			# Оновлюємо локалізовану назву на льоту, якщо гравець змінив мову
			var item_id: String = str(d.get("id", ""))
			if GameDB.items != null:
				d["title"] = GameDB.items.get_localized_name(item_id)
			result.append(d)
	return result

## Щокадровий тік тривалості бафів (викликається з Player._physics_process)
func tick(delta: float) -> void:
	if _active.is_empty():
		return
	var expired: Array[String] = []
	for k: Variant in _active.keys():
		var bid: String = str(k)
		var entry: Dictionary = _active[bid] as Dictionary
		var rem: float = float(entry.get("remaining", 0.0)) - delta
		if rem <= 0.0:
			expired.append(bid)
		else:
			entry["remaining"] = rem

	if expired.is_empty():
		return

	for bid: String in expired:
		_active.erase(bid)
		if stats_component != null and is_instance_valid(stats_component):
			stats_component.remove_all_modifiers_from_source("consumable_buff_" + bid)
	if health_component != null and is_instance_valid(health_component):
		health_component.sync_max_health()
	buffs_updated.emit()

## Очищає всі активні бафи (наприклад, при завантаженні нового сейву)
func clear_all_buffs() -> void:
	for k: Variant in _active.keys():
		if stats_component != null and is_instance_valid(stats_component):
			stats_component.remove_all_modifiers_from_source("consumable_buff_" + str(k))
	_active.clear()
	if health_component != null and is_instance_valid(health_component):
		health_component.sync_max_health()
	buffs_updated.emit()

## Серіалізація активних бафів для SaveManager та Steam Cloud
func to_dict() -> Dictionary:
	var saved: Dictionary = {}
	for k: Variant in _active.keys():
		var bid: String = str(k)
		var entry: Dictionary = _active[bid] as Dictionary
		var rem: float = float(entry.get("remaining", 0.0))
		if rem > 1.0:
			saved[bid] = snappedf(rem, 0.1)
	return {"active": saved}

## Відновлення активних бафів зі збереження
func from_dict(data: Dictionary) -> void:
	clear_all_buffs()
	var raw_active: Variant = data.get("active", {})
	if raw_active is Dictionary:
		for k: Variant in (raw_active as Dictionary).keys():
			var bid: String = str(k)
			var rem: float = float((raw_active as Dictionary)[k])
			if rem > 0.5 and CONSUMABLE_BUFFS.has(bid):
				_activate_buff_entry(bid, rem)
	buffs_updated.emit()
