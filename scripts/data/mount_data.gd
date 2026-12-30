extends Resource
class_name MountData

## Дані одного їздового маунта (завантажуються з data/source/mounts.csv)
@export var id: String = ""
@export var mount_name: String = ""
@export var description: String = ""
@export var speed_bonus: float = 150.0
@export var armor_bonus: float = 0.0
@export var saddle_offset_y: float = -64.0
@export var visual_height_px: float = 195.0
@export var sprite_path: String = ""
@export var icon_path: String = ""
@export var can_attack_mounted: bool = false
@export var price: int = 0

static var _tex_cache: Dictionary = {}

func get_localized_name() -> String:
	return LocalizationManager.t("mnt_%s_name" % id, mount_name)

func get_localized_description() -> String:
	return LocalizationManager.t("mnt_%s_desc" % id, description)

func get_sprite_texture() -> Texture2D:
	return _load_cached_texture(sprite_path)

func get_icon_texture() -> Texture2D:
	return _load_cached_texture(icon_path)

static func _load_cached_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path) as Texture2D
		if tex != null:
			_tex_cache[path] = tex
			return tex
	return null

static func clear_texture_cache() -> void:
	_tex_cache.clear()
