extends Node
class_name AchievementComponent

## Сигнал оновлення лічильників статистики (для відкритого вікна Досягнень)
signal stats_updated
## Сигнал розблокування нового досягнення (запускає святковий банер у HUD)
signal achievement_unlocked(achievement: AchievementData)

## Всі накопичені лічильники гравця (Save-Ready)
var _stats: Dictionary = {}
## Розблоковані досягнення: { ach_id (String): unix_timestamp (int) }
var _unlocked: Dictionary = {}
var _is_evaluating: bool = false

func _ready() -> void:
	_init_default_stats()

func _init_default_stats() -> void:
	for key: String in AchievementData.VALID_STAT_KEYS:
		if not _stats.has(key):
			_stats[key] = 0.0

## Повертає поточне значення лічильника статистики
func get_stat(stat_key: String) -> float:
	return maxf(0.0, float(_stats.get(stat_key, 0.0)))

## Повертає цілочисельне значення лічильника (зручно для прогресу досягнень)
func get_stat_int(stat_key: String) -> int:
	return int(floor(get_stat(stat_key)))

func is_unlocked(ach_id: String) -> bool:
	return _unlocked.has(ach_id)

func get_unlock_timestamp(ach_id: String) -> int:
	return int(_unlocked.get(ach_id, 0))

func get_unlocked_count() -> int:
	return _unlocked.size()

## Повертає кількість розблокованих досягнень серед актуальних записів AchievementDB
func get_valid_unlocked_count() -> int:
	var db: AchievementDB = GameDB.achievements
	if db == null:
		return _unlocked.size()
	var count: int = 0
	for a: AchievementData in db.get_all_achievements():
		if _unlocked.has(a.id):
			count += 1
	return count

## Додає приріст до накопичувального лічильника й перевіряє нові досягнення
func add_stat(stat_key: String, delta: float, player: Player = null) -> void:
	if stat_key.is_empty() or delta <= 0.0:
		return
	var current_val: float = float(_stats.get(stat_key, 0.0))
	_stats[stat_key] = current_val + delta
	stats_updated.emit()
	_evaluate_achievements_for_stat(stat_key, player)

## Оновлює рекордний лічильник (напр. максимальний рівень заточки +4)
func set_max_stat(stat_key: String, value: float, player: Player = null) -> void:
	if stat_key.is_empty() or value <= 0.0:
		return
	var current_val: float = float(_stats.get(stat_key, 0.0))
	if value <= current_val:
		return
	_stats[stat_key] = value
	stats_updated.emit()
	_evaluate_achievements_for_stat(stat_key, player)

## Пакетне оновлення пройденої відстані та часу гри (~1 раз на секунду без навантаження на кадр)
func record_travel_and_time(distance_meters: float, elapsed_seconds: float, player: Player = null) -> void:
	var changed: bool = false
	var check_distance: bool = false
	var check_time: bool = false

	if distance_meters > 0.0:
		_stats["distance_walked_m"] = float(_stats.get("distance_walked_m", 0.0)) + distance_meters
		changed = true
		check_distance = true

	if elapsed_seconds > 0.0:
		_stats["play_time_seconds"] = float(_stats.get("play_time_seconds", 0.0)) + elapsed_seconds
		changed = true
		check_time = true

	if not changed:
		return
	stats_updated.emit()
	if check_distance:
		_evaluate_achievements_for_stat("distance_walked_m", player)
	if check_time:
		_evaluate_achievements_for_stat("play_time_seconds", player)

## Перевіряє всі ще не відкриті досягнення для зміненого лічильника
func _evaluate_achievements_for_stat(stat_key: String, player: Player) -> void:
	if _is_evaluating:
		return
	var db: AchievementDB = GameDB.achievements
	if db == null:
		return

	_is_evaluating = true
	var cur_val: int = get_stat_int(stat_key)
	var newly_unlocked: Array[AchievementData] = []
	var now_unix: int = int(Time.get_unix_time_from_system())

	for ach: AchievementData in db.get_all_achievements():
		if ach.stat_key != stat_key:
			continue
		if _unlocked.has(ach.id):
			continue
		if cur_val >= ach.target_value:
			_unlocked[ach.id] = now_unix
			newly_unlocked.append(ach)

	_is_evaluating = false

	if newly_unlocked.is_empty():
		return

	for ach: AchievementData in newly_unlocked:
		_grant_rewards(ach, player)
		_sync_steam_achievement(ach.steam_id)
		AudioManager.play_sfx("achievement_unlock")
		achievement_unlocked.emit(ach)

	stats_updated.emit()
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave(true)

func _grant_rewards(ach: AchievementData, player: Player) -> void:
	if player == null or not is_instance_valid(player):
		return
	if ach.reward_gold > 0:
		player.add_gold(ach.reward_gold)
	if ach.reward_premium > 0:
		player.add_premium_currency(ach.reward_premium)
	if ach.reward_xp > 0:
		player.add_experience(ach.reward_xp)

## Безпечний місток до Steamworks (GodotSteam): у не-Steam білдах (ПК/Android/iOS) працює без жодних помилок
func _sync_steam_achievement(steam_api_name: String) -> void:
	if steam_api_name.is_empty():
		return
	if not Engine.has_singleton("Steam"):
		return
	var steam: Object = Engine.get_singleton("Steam")
	if steam == null:
		return
	if steam.has_method("setAchievement"):
		steam.call("setAchievement", steam_api_name)
	if steam.has_method("storeStats"):
		steam.call("storeStats")

## Масова синхронізація вже відкритих досягнень зі Steam при старті Steam-білда
func sync_all_unlocked_to_steam() -> void:
	if not Engine.has_singleton("Steam"):
		return
	var db: AchievementDB = GameDB.achievements
	if db == null:
		return
	var steam: Object = Engine.get_singleton("Steam")
	if steam == null or not steam.has_method("setAchievement"):
		return
	var any_synced: bool = false
	for ach_id: Variant in _unlocked.keys():
		var ach: AchievementData = db.get_achievement(str(ach_id))
		if ach != null and not ach.steam_id.is_empty():
			steam.call("setAchievement", ach.steam_id)
			any_synced = true
	if any_synced and steam.has_method("storeStats"):
		steam.call("storeStats")

## Форматування часу гри у вигляді ГГ:ХХ:СС або ХХ хв СС с
static func format_play_time(total_seconds: float) -> String:
	var sec_int: int = maxi(0, int(floor(total_seconds)))
	var hours: int = sec_int / 3600
	var minutes: int = (sec_int % 3600) / 60
	var seconds: int = sec_int % 60
	if hours > 0:
		return "%d:%02d:%02d" % [hours, minutes, seconds]
	return "%02d:%02d" % [minutes, seconds]

## Серіалізація для SaveManager та Steam Cloud
func to_dict() -> Dictionary:
	return {
		"stats": _stats.duplicate(),
		"unlocked": _unlocked.duplicate()
	}

## Відновлення зі збереження
func from_dict(data: Dictionary) -> void:
	_stats.clear()
	_unlocked.clear()
	_init_default_stats()

	var raw_stats: Variant = data.get("stats", {})
	if raw_stats is Dictionary:
		for k: Variant in (raw_stats as Dictionary).keys():
			var key_str: String = str(k)
			if not key_str.is_empty():
				_stats[key_str] = maxf(0.0, float((raw_stats as Dictionary)[k]))

	var raw_unlocked: Variant = data.get("unlocked", {})
	if raw_unlocked is Dictionary:
		for k: Variant in (raw_unlocked as Dictionary).keys():
			var ach_id: String = str(k)
			if not ach_id.is_empty():
				_unlocked[ach_id] = maxi(1, int((raw_unlocked as Dictionary)[k]))

	sync_all_unlocked_to_steam()
	stats_updated.emit()
