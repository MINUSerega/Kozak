extends Node
class_name SkillComponent

## Сигнал оновлення майстерності, рангів або кулдаунів навичок
signal skills_updated
## Сигнал підвищення рівня володіння зброєю
signal mastery_leveled_up(branch_id: String, new_level: int)
## Сигнал відкриття нової навички зброї
signal skill_unlocked(skill: SkillData)
## Сигнал зміни активних бафів (оновлює HUDBuffBar)
signal buffs_updated

const MAX_MASTERY_LEVEL: int = 20
const DEFAULT_BRANCH: String = "blade"
const BONUS_DAMAGE_PER_MASTERY: float = 2.0

## Поточні рівні володіння гілками зброї: { branch_id: int }
var mastery_levels: Dictionary = {DEFAULT_BRANCH: 1}
## Поточний досвід володіння гілками зброї: { branch_id: int }
var mastery_xp: Dictionary = {DEFAULT_BRANCH: 0}
## Вільні очки навичок для покращення рангів (1 очко за кожен новий рівень майстерності)
var skill_points: int = 0
## Відкриті навички та їхні ранги: { skill_id: rank (1..max_rank) }
var skill_ranks: Dictionary = {}

## Активні кулдауни навичок: { skill_id: remaining_seconds }
var _cooldowns: Dictionary = {}
var _cooldown_totals: Dictionary = {}
## Активні тимчасові бафи від навичок: { skill_id: Dictionary }
var _active_buffs: Dictionary = {}

@export var stats_component: StatsComponent = null

func _ready() -> void:
	var parent_node: Node = get_parent()
	if parent_node != null and stats_component == null:
		stats_component = parent_node.get_node_or_null("StatsComponent") as StatsComponent
	_sync_unlocks_for_branch(DEFAULT_BRANCH, false)
	_apply_mastery_passive_bonuses()

func get_mastery_level(branch_id: String = DEFAULT_BRANCH) -> int:
	return clampi(int(mastery_levels.get(branch_id, 1)), 1, MAX_MASTERY_LEVEL)

func get_mastery_xp(branch_id: String = DEFAULT_BRANCH) -> int:
	return maxi(0, int(mastery_xp.get(branch_id, 0)))

func get_mastery_xp_for_next(branch_id: String = DEFAULT_BRANCH) -> int:
	var lvl: int = get_mastery_level(branch_id)
	if lvl >= MAX_MASTERY_LEVEL:
		return 0
	return maxi(30, int(round(60.0 * pow(float(lvl), 1.45))))

func get_mastery_bonus_damage(branch_id: String = DEFAULT_BRANCH) -> float:
	return float(maxi(0, get_mastery_level(branch_id) - 1)) * BONUS_DAMAGE_PER_MASTERY

func is_skill_unlocked(skill_id: String) -> bool:
	return int(skill_ranks.get(skill_id, 0)) >= 1

func get_skill_rank(skill_id: String) -> int:
	return maxi(0, int(skill_ranks.get(skill_id, 0)))

## Нараховує досвід володіння зброєю в бою, піднімає рівень майстерності й відкриває нові навички
func add_mastery_xp(branch_id: String, amount: int) -> void:
	if amount <= 0:
		return
	var lvl: int = get_mastery_level(branch_id)
	if lvl >= MAX_MASTERY_LEVEL:
		return

	var cur_xp: int = get_mastery_xp(branch_id) + amount
	var leveled: bool = false
	while lvl < MAX_MASTERY_LEVEL:
		var req: int = get_mastery_xp_for_next(branch_id)
		if req <= 0 or cur_xp < req:
			break
		cur_xp -= req
		lvl += 1
		mastery_levels[branch_id] = lvl
		skill_points += 1
		leveled = true

	if lvl >= MAX_MASTERY_LEVEL:
		cur_xp = 0
	mastery_xp[branch_id] = cur_xp

	if leveled:
		_apply_mastery_passive_bonuses()
		_sync_unlocks_for_branch(branch_id, true)
		AudioManager.play_sfx("level_up")
		mastery_leveled_up.emit(branch_id, lvl)
		var save_mgr: SaveManager = SaveManager.get_instance()
		if save_mgr != null:
			save_mgr.request_autosave()

	skills_updated.emit()

## Покращує ранг відкритої навички за 1 очко навичок
func upgrade_skill(skill_id: String) -> bool:
	if skill_points <= 0 or not is_skill_unlocked(skill_id):
		return false
	var db: SkillDB = GameDB.skills
	if db == null:
		return false
	var s: SkillData = db.get_skill(skill_id)
	if s == null:
		return false
	var cur_rank: int = get_skill_rank(skill_id)
	if cur_rank >= s.max_rank:
		return false

	skill_points -= 1
	skill_ranks[skill_id] = cur_rank + 1
	AudioManager.play_sfx("enchant_ok")
	skills_updated.emit()
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave()
	return true

func start_cooldown(skill_id: String, duration: float) -> void:
	if skill_id.is_empty() or duration <= 0.0:
		return
	_cooldowns[skill_id] = duration
	_cooldown_totals[skill_id] = duration
	skills_updated.emit()

func get_cooldown_remaining(skill_id: String) -> float:
	return maxf(0.0, float(_cooldowns.get(skill_id, 0.0)))

func get_cooldown_total(skill_id: String) -> float:
	return maxf(0.01, float(_cooldown_totals.get(skill_id, 1.0)))

func has_active_cooldowns() -> bool:
	return not _cooldowns.is_empty()

## Застосовує тимчасовий бойовий баф від навички (напр. Бойовий клич) у StatsComponent
func apply_skill_buff(skill: SkillData, rank: int) -> void:
	if skill == null or stats_component == null or not is_instance_valid(stats_component):
		return
	var base_atk: float = maxf(10.0, stats_component.get_stat("physical_damage"))
	var pct: float = skill.get_scaled_buff_value(rank)
	var atk_bonus: float = maxf(4.0, roundf(base_atk * pct))
	var spd_bonus: float = 0.20 + float(maxi(0, rank - 1)) * 0.04
	var dur: float = maxf(3.0, skill.duration_sec)
	var src_key: String = "skill_buff_" + skill.id

	stats_component.add_modifier("physical_damage", src_key, atk_bonus)
	stats_component.add_modifier("attack_speed", src_key, spd_bonus)

	_active_buffs[skill.id] = {
		"id": skill.id,
		"remaining": dur,
		"duration": dur,
		"icon_path": skill.icon_path,
		"title": skill.get_localized_title(),
		"atk_bonus": atk_bonus,
		"spd_bonus": spd_bonus
	}
	buffs_updated.emit()

func get_active_buffs() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for k: Variant in _active_buffs.keys():
		var entry: Variant = _active_buffs[k]
		if entry is Dictionary:
			list.append(entry as Dictionary)
	return list

func has_active_buffs() -> bool:
	return not _active_buffs.is_empty()

## Щокадровий тік кулдаунів і тривалості активних бафів (викликається з Player._physics_process)
func tick(delta: float) -> bool:
	var cd_changed: bool = false
	if not _cooldowns.is_empty():
		var finished_cds: Array[String] = []
		for key: Variant in _cooldowns.keys():
			var sid: String = str(key)
			var rem: float = float(_cooldowns[sid]) - delta
			if rem <= 0.0:
				finished_cds.append(sid)
			else:
				_cooldowns[sid] = rem
		if not finished_cds.is_empty():
			for sid: String in finished_cds:
				_cooldowns.erase(sid)
			cd_changed = true

	var buffs_changed: bool = false
	if not _active_buffs.is_empty():
		var expired_buffs: Array[String] = []
		for key: Variant in _active_buffs.keys():
			var bid: String = str(key)
			var b: Dictionary = _active_buffs[bid] as Dictionary
			var rem_b: float = float(b.get("remaining", 0.0)) - delta
			if rem_b <= 0.0:
				expired_buffs.append(bid)
			else:
				b["remaining"] = rem_b
		if not expired_buffs.is_empty():
			for bid: String in expired_buffs:
				_active_buffs.erase(bid)
				if stats_component != null and is_instance_valid(stats_component):
					stats_component.remove_all_modifiers_from_source("skill_buff_" + bid)
			buffs_changed = true

	if cd_changed:
		skills_updated.emit()
	if buffs_changed:
		buffs_updated.emit()
	return cd_changed or buffs_changed

func _sync_unlocks_for_branch(branch_id: String, emit_unlock_signal: bool) -> void:
	var db: SkillDB = GameDB.skills
	if db == null:
		return
	var lvl: int = get_mastery_level(branch_id)
	for s: SkillData in db.get_skills_for_branch(branch_id):
		if lvl >= s.required_mastery and not is_skill_unlocked(s.id):
			skill_ranks[s.id] = 1
			if emit_unlock_signal:
				skill_unlocked.emit(s)

func _apply_mastery_passive_bonuses() -> void:
	if stats_component == null or not is_instance_valid(stats_component):
		return
	var blade_bonus: float = get_mastery_bonus_damage(DEFAULT_BRANCH)
	if blade_bonus > 0.0:
		stats_component.add_modifier("physical_damage", "weapon_mastery_" + DEFAULT_BRANCH, blade_bonus)
	else:
		stats_component.remove_all_modifiers_from_source("weapon_mastery_" + DEFAULT_BRANCH)

## Серіалізація для SaveManager та Steam Cloud
func to_dict() -> Dictionary:
	return {
		"mastery_levels": mastery_levels.duplicate(),
		"mastery_xp": mastery_xp.duplicate(),
		"skill_points": skill_points,
		"skill_ranks": skill_ranks.duplicate()
	}

## Відновлення зі збереження
func from_dict(data: Dictionary) -> void:
	mastery_levels = {DEFAULT_BRANCH: 1}
	mastery_xp = {DEFAULT_BRANCH: 0}
	skill_points = maxi(0, int(data.get("skill_points", 0)))
	skill_ranks.clear()

	var raw_lvls: Variant = data.get("mastery_levels", {})
	if raw_lvls is Dictionary:
		for k: Variant in (raw_lvls as Dictionary).keys():
			mastery_levels[str(k)] = clampi(int((raw_lvls as Dictionary)[k]), 1, MAX_MASTERY_LEVEL)

	var raw_xp: Variant = data.get("mastery_xp", {})
	if raw_xp is Dictionary:
		for k: Variant in (raw_xp as Dictionary).keys():
			mastery_xp[str(k)] = maxi(0, int((raw_xp as Dictionary)[k]))

	var raw_ranks: Variant = data.get("skill_ranks", {})
	if raw_ranks is Dictionary:
		for k: Variant in (raw_ranks as Dictionary).keys():
			var r_val: int = maxi(1, int((raw_ranks as Dictionary)[k]))
			skill_ranks[str(k)] = r_val

	# Очищаємо активні бафи попередньої сесії
	for bid: Variant in _active_buffs.keys():
		if stats_component != null and is_instance_valid(stats_component):
			stats_component.remove_all_modifiers_from_source("skill_buff_" + str(bid))
	_active_buffs.clear()
	_cooldowns.clear()

	_sync_unlocks_for_branch(DEFAULT_BRANCH, false)
	_apply_mastery_passive_bonuses()
	skills_updated.emit()
	buffs_updated.emit()
