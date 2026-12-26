extends Resource
class_name SkillData

enum SkillType {
	HEAVY_STRIKE = 0,
	WHIRLWIND = 1,
	BUFF = 2,
	DASH_STRIKE = 3
}

@export var id: String = ""
@export var weapon_branch: String = "blade"
@export var skill_type: SkillType = SkillType.HEAVY_STRIKE
@export var required_mastery: int = 1
@export var max_rank: int = 5
@export var mana_cost: float = 10.0
@export var cooldown: float = 5.0
@export var damage_mult: float = 1.5
@export var range_px: float = 160.0
@export var duration_sec: float = 0.0
@export var buff_value: float = 0.0
@export var crit_bonus: float = 0.0
@export var icon_path: String = ""
@export var title: String = ""
@export var description: String = ""

static var _icon_cache: Dictionary = {}

static func parse_skill_type(raw: String) -> SkillType:
	match raw.strip_edges().to_upper():
		"WHIRLWIND":
			return SkillType.WHIRLWIND
		"BUFF":
			return SkillType.BUFF
		"DASH_STRIKE":
			return SkillType.DASH_STRIKE
		_:
			return SkillType.HEAVY_STRIKE

static func clear_icon_cache() -> void:
	_icon_cache.clear()

func get_icon() -> Texture2D:
	if icon_path.is_empty():
		return null
	if _icon_cache.has(icon_path):
		return _icon_cache[icon_path] as Texture2D
	if ResourceLoader.exists(icon_path):
		var tex: Texture2D = load(icon_path) as Texture2D
		_icon_cache[icon_path] = tex
		return tex
	_icon_cache[icon_path] = null
	return null

## Множник шкоди з урахуванням рангу навички (+12% за кожен додатковий ранг)
func get_scaled_damage_mult(rank: int) -> float:
	var r: int = clampi(rank, 1, maxi(1, max_rank))
	return damage_mult * (1.0 + float(r - 1) * 0.12)

## Потужність бафа з урахуванням рангу (+5% до приросту за кожен додатковий ранг)
func get_scaled_buff_value(rank: int) -> float:
	var r: int = clampi(rank, 1, maxi(1, max_rank))
	return buff_value + float(r - 1) * 0.05

## Базовий відкат із урахуванням рангу (-5% за кожен додатковий ранг) та cooldown_reduction героя
func get_effective_cooldown(rank: int, cdr: float = 0.0) -> float:
	var r: int = clampi(rank, 1, maxi(1, max_rank))
	var rank_mult: float = maxf(0.60, 1.0 - float(r - 1) * 0.05)
	var cdr_mult: float = clampf(1.0 - cdr, 0.40, 1.0)
	return maxf(1.0, cooldown * rank_mult * cdr_mult)

func get_localized_title() -> String:
	return LocalizationManager.t("skill_%s_name" % id, title)

func get_localized_description() -> String:
	return LocalizationManager.t("skill_%s_desc" % id, description)
