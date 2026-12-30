extends Node
class_name MountDB

## База даних їздових маунтів (завантажується з data/source/mounts.csv)
const CSV_PATH: String = "res://data/source/mounts.csv"

var _mounts: Dictionary = {}
var _order: Array[String] = []

func _ready() -> void:
	reload_database()

func reload_database() -> void:
	_mounts.clear()
	_order.clear()
	MountData.clear_texture_cache()

	var rows: Array[Dictionary] = CsvUtils.load_table(CSV_PATH, "MountDB")
	for row: Dictionary in rows:
		var m_id: String = CsvUtils.get_str(row, "id", "")
		if m_id.is_empty():
			continue
		var data: MountData = MountData.new()
		data.id = m_id
		data.mount_name = CsvUtils.get_str(row, "name", m_id)
		data.description = CsvUtils.get_str(row, "description", "")
		data.speed_bonus = maxf(0.0, CsvUtils.get_float(row, "speed_bonus", 150.0))
		data.armor_bonus = maxf(0.0, CsvUtils.get_float(row, "armor_bonus", 0.0))
		data.saddle_offset_y = CsvUtils.get_float(row, "saddle_offset_y", -64.0)
		data.visual_height_px = clampf(CsvUtils.get_float(row, "visual_height_px", 195.0), 64.0, 420.0)
		data.sprite_path = CsvUtils.get_str(row, "sprite_path", "")
		data.icon_path = CsvUtils.get_str(row, "icon_path", "")
		data.can_attack_mounted = CsvUtils.get_bool(row, "can_attack_mounted", false)
		data.price = maxi(0, CsvUtils.get_int(row, "price", 0))

		_mounts[m_id] = data
		_order.append(m_id)

func get_mount(mount_id: String) -> MountData:
	return _mounts.get(mount_id, null) as MountData

func has_mount(mount_id: String) -> bool:
	return _mounts.has(mount_id)

func get_all_ids() -> Array[String]:
	return _order.duplicate()

func get_count() -> int:
	return _mounts.size()

func validate() -> Array[String]:
	var issues: Array[String] = []
	for m_id: String in _order:
		var data: MountData = _mounts[m_id] as MountData
		if data == null:
			continue
		if not data.id.begins_with("mnt_"):
			issues.append("MountDB: ID '%s' має починатися з префікса 'mnt_'." % data.id)
		if not data.sprite_path.is_empty() and not ResourceLoader.exists(data.sprite_path):
			issues.append("MountDB: Відсутній спрайт маунта '%s' -> %s" % [data.id, data.sprite_path])
		if not data.icon_path.is_empty() and not ResourceLoader.exists(data.icon_path):
			issues.append("MountDB: Відсутня іконка маунта '%s' -> %s" % [data.id, data.icon_path])
	return issues
