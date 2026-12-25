extends Node
class_name DailyRewardComponent

## Сигнал будь-якої зміни стану щоденних нагород (оновлює вікно й червону крапку на HUD)
signal daily_state_changed
## Сигнал успішного отримання нагороди за день
signal reward_claimed(day_num: int, reward: DailyRewardData)
## Сигнал завершення повного 30-денного циклу й переходу на новий
signal cycle_completed(new_cycle_number: int)

enum DayState {
	LOCKED = 0,
	CLAIMABLE = 1,
	CLAIMED = 2
}

const CYCLE_LENGTH: int = 30
const GUARD_FILE_PATH: String = "user://daily_clock_guard.dat"
const GUARD_SALT: String = "kzk_daily_clock_guard_v1_9f4a2c7e"
## Допустимий відкат системного годинника (літній час / NTP-корекція — 5 хв)
const ROLLBACK_TOLERANCE_SEC: int = 300
## Допустиме розходження між локальним годинником і сервером (2 години)
const SERVER_DRIFT_TOLERANCE_SEC: int = 7200
const ONLINE_TIME_URL: String = "https://www.google.com/generate_204"
const MONTHS_MAP: Dictionary = {
	"jan": 1, "feb": 2, "mar": 3, "apr": 4, "may": 5, "jun": 6,
	"jul": 7, "aug": 8, "sep": 9, "oct": 10, "nov": 11, "dec": 12
}

## Поточний номер 30-денного циклу (після 30 днів починається Цикл 2, 3...)
var cycle_number: int = 1
## Скільки днів відкрито в поточному циклі (0..30)
var unlocked_days: int = 0
## Номери днів (1..30), нагороди за які вже забрано в цьому циклі
var claimed_days: Array[int] = []

## Дані анти-перемотки годинника
var last_unlock_utc_day: int = 0
var last_unlock_unix: int = 0
var max_seen_unix: int = 0
var clock_tamper_detected: bool = false
var clock_tamper_reason: String = ""

## Довірений серверний час (Steamworks або HTTP Date header), якщо доступний онлайн
var _has_verified_server_time: bool = false
var _server_unix_anchor: int = 0
var _server_ticks_anchor_msec: int = 0
var _http_time_req: HTTPRequest = null
var _online_check_started: bool = false
var _midnight_poll_timer: float = 0.0

func _ready() -> void:
	_load_clock_guard()
	_try_read_steam_time()
	_start_silent_online_time_check()
	# Відкладена первинна перевірка, щоб SaveManager встиг викликати from_dict() при завантаженні сейву
	call_deferred("_deferred_initial_check")

func _deferred_initial_check() -> void:
	check_daily_unlock()

func _process(delta: float) -> void:
	# Раз на 30 секунд перевіряємо, чи не настала нова календарна доба під час довгої ігрової сесії
	_midnight_poll_timer += delta
	if _midnight_poll_timer >= 30.0:
		_midnight_poll_timer = 0.0
		check_daily_unlock()

## Повертає довірений поточний UTC unix-час (Steam -> HTTP Date -> локальний годинник)
func get_trusted_unix_time() -> int:
	if _try_read_steam_time():
		return _server_unix_anchor
	if _has_verified_server_time:
		var elapsed_sec: int = maxi(0, (Time.get_ticks_msec() - _server_ticks_anchor_msec) / 1000)
		return _server_unix_anchor + elapsed_sec
	return int(Time.get_unix_time_from_system())

## Перевіряє, чи відкривається сьогодні новий день входу (з повним захистом від перемотки)
func check_daily_unlock() -> bool:
	var now_unix: int = get_trusted_unix_time()
	var local_unix: int = int(Time.get_unix_time_from_system())

	# 1. Якщо є підтверджений серверний час — перевіряємо розходження з системним годинником
	if _has_verified_server_time:
		if abs(local_unix - now_unix) > SERVER_DRIFT_TOLERANCE_SEC:
			clock_tamper_detected = true
			clock_tamper_reason = "drift"
		else:
			if clock_tamper_reason == "drift" or (clock_tamper_reason == "rollback" and now_unix >= max_seen_unix - ROLLBACK_TOLERANCE_SEC):
				clock_tamper_detected = false
				clock_tamper_reason = ""
	else:
		# 2. Офлайн-захист: перевірка відкату годинника назад відносно зафіксованого максимуму
		if max_seen_unix > 0 and now_unix < max_seen_unix - ROLLBACK_TOLERANCE_SEC:
			clock_tamper_detected = true
			clock_tamper_reason = "rollback"
			daily_state_changed.emit()
			return false
		elif clock_tamper_reason == "rollback" and now_unix >= max_seen_unix - ROLLBACK_TOLERANCE_SEC:
			clock_tamper_detected = false
			clock_tamper_reason = ""

	# Якщо системний файл-вартовий був вручну зіпсований і немає серверного часу — блокуємо нові розблокування
	if clock_tamper_reason == "guard_tampered" and not _has_verified_server_time:
		daily_state_changed.emit()
		return false

	# Оновлюємо монотонний максимум часу (він ніколи не зменшується)
	if now_unix > max_seen_unix:
		max_seen_unix = now_unix

	var today_utc_day: int = int(floor(float(now_unix) / 86400.0))
	var unlocked_new: bool = false

	# За одну реальну календарну добу відкривається рівно +1 день (перемотка на +30 днів не відкриє весь місяць)
	if unlocked_days < CYCLE_LENGTH and (last_unlock_utc_day <= 0 or today_utc_day > last_unlock_utc_day):
		unlocked_days = clampi(unlocked_days + 1, 1, CYCLE_LENGTH)
		last_unlock_utc_day = today_utc_day
		last_unlock_unix = now_unix
		unlocked_new = true

	_save_clock_guard()
	if unlocked_new:
		daily_state_changed.emit()
		var save_mgr: SaveManager = SaveManager.get_instance()
		if save_mgr != null:
			save_mgr.request_autosave()
	return unlocked_new

## Повертає стан конкретного дня (1..30) у поточному циклі
func get_day_state(day_num: int) -> DayState:
	if day_num < 1 or day_num > CYCLE_LENGTH:
		return DayState.LOCKED
	if claimed_days.has(day_num):
		return DayState.CLAIMED
	if day_num <= unlocked_days:
		return DayState.CLAIMABLE
	return DayState.LOCKED

## Повертає список усіх відкритих, але ще не забраних днів (включно з забутими попередніми)
func get_claimable_days() -> Array[int]:
	var result: Array[int] = []
	for d: int in range(1, mini(unlocked_days, CYCLE_LENGTH) + 1):
		if not claimed_days.has(d):
			result.append(d)
	return result

func get_unclaimed_count() -> int:
	return get_claimable_days().size()

func has_unclaimed_rewards() -> bool:
	return get_unclaimed_count() > 0

## Скільки секунд залишилося до наступної календарної доби (UTC 00:00)
func get_seconds_until_next_day() -> int:
	var now_unix: int = get_trusted_unix_time()
	var today_utc_day: int = int(floor(float(now_unix) / 86400.0))
	var next_midnight_unix: int = (today_utc_day + 1) * 86400
	return maxi(0, next_midnight_unix - now_unix)

## Форматує залишок часу як ГГ:ХХ:СС
static func format_countdown(total_seconds: int) -> String:
	var s: int = maxi(0, total_seconds)
	var hrs: int = s / 3600
	var mins: int = (s % 3600) / 60
	var secs: int = s % 60
	return "%02d:%02d:%02d" % [hrs, mins, secs]

## Забирає нагороду за конкретний відкритий день (із перевіркою ліміту 32 слотів сумки)
func claim_day(day_num: int, player: Player) -> Dictionary:
	if player == null or not is_instance_valid(player):
		return {"ok": false, "bag_full": false, "cycle_reset": false}
	if get_day_state(day_num) != DayState.CLAIMABLE:
		return {"ok": false, "bag_full": false, "cycle_reset": false}

	var db: DailyRewardDB = GameDB.daily_rewards
	if db == null:
		return {"ok": false, "bag_full": false, "cycle_reset": false}
	var rew: DailyRewardData = db.get_reward(day_num)
	if rew == null:
		return {"ok": false, "bag_full": false, "cycle_reset": false}

	# Перевіряємо вільне місце в сумці ДО видачі предметної нагороди
	var item_obj: ItemData = null
	if rew.reward_type == DailyRewardData.RewardType.ITEM:
		var item_db: ItemDB = GameDB.items
		if item_db == null:
			return {"ok": false, "bag_full": false, "cycle_reset": false}
		item_obj = item_db.create_item(rew.item_id, maxi(1, rew.quantity))
		if item_obj == null:
			push_warning("DailyRewardComponent: Не знайдено предмет нагороди '%s'." % rew.item_id)
			return {"ok": false, "bag_full": false, "cycle_reset": false}
		var check_list: Array[ItemData] = [item_obj]
		if not player.can_fit_items(check_list):
			player.notify_inventory_full()
			return {"ok": false, "bag_full": true, "cycle_reset": false}

	# Видаємо нагороду
	match rew.reward_type:
		DailyRewardData.RewardType.GOLD:
			player.add_gold(rew.quantity)
			AudioManager.play_sfx("gold_coin")
		DailyRewardData.RewardType.PREMIUM:
			player.add_premium_currency(rew.quantity)
			AudioManager.play_sfx("quest_complete")
		DailyRewardData.RewardType.ITEM:
			player.add_item(item_obj)
			AudioManager.play_sfx("loot_pickup")

	claimed_days.append(day_num)
	claimed_days.sort()
	reward_claimed.emit(day_num, rew)

	var did_cycle_reset: bool = _check_cycle_completion()
	_save_clock_guard()
	daily_state_changed.emit()

	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave(true)

	return {"ok": true, "bag_full": false, "cycle_reset": did_cycle_reset, "reward": rew}

## Забирає всі відкриті незабрані нагороди по черзі (зупиняється, якщо переповнилась сумка)
func claim_all(player: Player) -> Dictionary:
	var to_claim: Array[int] = get_claimable_days()
	var claimed_count: int = 0
	var hit_bag_full: bool = false
	var any_cycle_reset: bool = false

	for d: int in to_claim:
		var res: Dictionary = claim_day(d, player)
		if bool(res.get("ok", false)):
			claimed_count += 1
			if bool(res.get("cycle_reset", false)):
				any_cycle_reset = true
		elif bool(res.get("bag_full", false)):
			hit_bag_full = true
			break

	return {
		"claimed_count": claimed_count,
		"bag_full": hit_bag_full,
		"cycle_reset": any_cycle_reset
	}

## Якщо всі 30 нагород забрано — починаємо новий 30-денний цикл спочатку
func _check_cycle_completion() -> bool:
	if claimed_days.size() < CYCLE_LENGTH:
		return false
	for d: int in range(1, CYCLE_LENGTH + 1):
		if not claimed_days.has(d):
			return false

	cycle_number += 1
	unlocked_days = 0
	claimed_days.clear()
	cycle_completed.emit(cycle_number)
	# Якщо день 30 відкрився ще вчора, а забрали його сьогодні — 1-й день нового циклу відкриється одразу
	check_daily_unlock()
	return true

## Тестова функція для розробника (імітує настання наступного дня без зміни годинника Windows)
func debug_advance_one_day() -> void:
	if unlocked_days < CYCLE_LENGTH:
		unlocked_days += 1
		daily_state_changed.emit()
		var save_mgr: SaveManager = SaveManager.get_instance()
		if save_mgr != null:
			save_mgr.request_autosave()

# ==============================================================================
# ЗАХИСТ ВІД ПЕРЕМОТКИ ГОДИННИКА (STEAM -> HTTP DATE -> ПІДПИСАНИЙ GUARD-ФАЙЛ)
# ==============================================================================
func _try_read_steam_time() -> bool:
	if not Engine.has_singleton("Steam"):
		return false
	var steam: Object = Engine.get_singleton("Steam")
	if steam == null or not steam.has_method("getServerRealTime"):
		return false
	var server_t: int = int(steam.call("getServerRealTime"))
	if server_t > 1700000000:
		_has_verified_server_time = true
		_server_unix_anchor = server_t
		_server_ticks_anchor_msec = Time.get_ticks_msec()
		return true
	return false

func _start_silent_online_time_check() -> void:
	if _online_check_started or _has_verified_server_time:
		return
	_online_check_started = true
	_http_time_req = HTTPRequest.new()
	_http_time_req.name = "OnlineTimeProbe"
	_http_time_req.timeout = 4.0
	add_child(_http_time_req)
	_http_time_req.request_completed.connect(_on_online_time_completed)
	var err: Error = _http_time_req.request(ONLINE_TIME_URL, PackedStringArray(), HTTPClient.METHOD_HEAD)
	if err != OK:
		_cleanup_http_probe()

func _on_online_time_completed(result: int, _response_code: int, headers: PackedStringArray, _body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS:
		var parsed_unix: int = _parse_http_date_header(headers)
		if parsed_unix > 1700000000:
			_has_verified_server_time = true
			_server_unix_anchor = parsed_unix
			_server_ticks_anchor_msec = Time.get_ticks_msec()
			if clock_tamper_reason == "guard_tampered":
				clock_tamper_detected = false
				clock_tamper_reason = ""
			check_daily_unlock()
	_cleanup_http_probe()

func _cleanup_http_probe() -> void:
	if _http_time_req != null and is_instance_valid(_http_time_req):
		_http_time_req.queue_free()
	_http_time_req = null

## Парсить стандартний заголовок HTTP "Date: Fri, 25 Dec 2026 01:55:21 GMT" у UTC unix-час
static func _parse_http_date_header(headers: PackedStringArray) -> int:
	for h: String in headers:
		var lower_h: String = h.to_lower()
		if not lower_h.begins_with("date:"):
			continue
		var val: String = h.substr(5).strip_edges()
		var comma_idx: int = val.find(",")
		if comma_idx >= 0:
			val = val.substr(comma_idx + 1).strip_edges()
		var parts: PackedStringArray = val.split(" ", false)
		if parts.size() < 4:
			continue
		var day_i: int = parts[0].to_int()
		var mon_i: int = int(MONTHS_MAP.get(parts[1].to_lower(), 0))
		var year_i: int = parts[2].to_int()
		var time_parts: PackedStringArray = parts[3].split(":")
		if mon_i <= 0 or year_i < 2024 or time_parts.size() < 3:
			continue
		var dt_dict: Dictionary = {
			"year": year_i,
			"month": mon_i,
			"day": day_i,
			"hour": time_parts[0].to_int(),
			"minute": time_parts[1].to_int(),
			"second": time_parts[2].to_int()
		}
		return int(Time.get_unix_time_from_datetime_dict(dt_dict))
	return 0

func _compute_guard_signature(c_num: int, u_days: int, last_day: int, last_unix: int, max_unix: int) -> String:
	var raw: String = "%d|%d|%d|%d|%d|%s" % [c_num, u_days, last_day, last_unix, max_unix, GUARD_SALT]
	return raw.sha256_text()

func _load_clock_guard() -> void:
	if not FileAccess.file_exists(GUARD_FILE_PATH):
		return
	var file: FileAccess = FileAccess.open(GUARD_FILE_PATH, FileAccess.READ)
	if file == null:
		return
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		clock_tamper_detected = true
		clock_tamper_reason = "guard_tampered"
		return

	var d: Dictionary = parsed as Dictionary
	var g_cycle: int = maxi(1, int(d.get("cycle", 1)))
	var g_unlocked: int = clampi(int(d.get("unlocked", 0)), 0, CYCLE_LENGTH)
	var g_last_day: int = maxi(0, int(d.get("last_day", 0)))
	var g_last_unix: int = maxi(0, int(d.get("last_unix", 0)))
	var g_max_unix: int = maxi(0, int(d.get("max_unix", 0)))
	var g_sig: String = str(d.get("sig", ""))
	var expected_sig: String = _compute_guard_signature(g_cycle, g_unlocked, g_last_day, g_last_unix, g_max_unix)

	if g_sig != expected_sig:
		clock_tamper_detected = true
		clock_tamper_reason = "guard_tampered"
		return

	max_seen_unix = maxi(max_seen_unix, g_max_unix)
	last_unlock_utc_day = maxi(last_unlock_utc_day, g_last_day)
	last_unlock_unix = maxi(last_unlock_unix, g_last_unix)

func _save_clock_guard() -> void:
	var payload: Dictionary = {
		"cycle": cycle_number,
		"unlocked": unlocked_days,
		"last_day": last_unlock_utc_day,
		"last_unix": last_unlock_unix,
		"max_unix": max_seen_unix,
		"sig": _compute_guard_signature(cycle_number, unlocked_days, last_unlock_utc_day, last_unlock_unix, max_seen_unix)
	}
	var file: FileAccess = FileAccess.open(GUARD_FILE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(payload))
		file.close()

# ==============================================================================
# СЕРІАЛІЗАЦІЯ (SAVE-READY ДЛЯ SAVEMANAGER ТА STEAM CLOUD)
# ==============================================================================
func to_dict() -> Dictionary:
	return {
		"cycle_number": cycle_number,
		"unlocked_days": unlocked_days,
		"claimed_days": claimed_days.duplicate(),
		"last_unlock_utc_day": last_unlock_utc_day,
		"last_unlock_unix": last_unlock_unix,
		"max_seen_unix": max_seen_unix,
		"sig": _compute_guard_signature(cycle_number, unlocked_days, last_unlock_utc_day, last_unlock_unix, max_seen_unix)
	}

func from_dict(data: Dictionary) -> void:
	cycle_number = maxi(1, int(data.get("cycle_number", 1)))
	unlocked_days = clampi(int(data.get("unlocked_days", 0)), 0, CYCLE_LENGTH)
	claimed_days.clear()
	var raw_claimed: Variant = data.get("claimed_days", [])
	if raw_claimed is Array:
		for v: Variant in raw_claimed as Array:
			var d_num: int = int(v)
			if d_num >= 1 and d_num <= CYCLE_LENGTH and not claimed_days.has(d_num):
				claimed_days.append(d_num)
	claimed_days.sort()

	var s_last_day: int = maxi(0, int(data.get("last_unlock_utc_day", 0)))
	var s_last_unix: int = maxi(0, int(data.get("last_unlock_unix", 0)))
	var s_max_unix: int = maxi(0, int(data.get("max_seen_unix", 0)))

	# Злиття з підписаним файлом-вартовим, щоб підміна сейву не обнуляла захист від перемотки
	last_unlock_utc_day = maxi(last_unlock_utc_day, s_last_day)
	last_unlock_unix = maxi(last_unlock_unix, s_last_unix)
	max_seen_unix = maxi(max_seen_unix, s_max_unix)

	check_daily_unlock()
	daily_state_changed.emit()
