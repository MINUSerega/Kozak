extends Node
class_name PromoCodeManager

## =============================================================================
## ІНСТРУКЦІЯ ДЛЯ РОЗРОБНИКА: ЯК ДОДАВАТИ ТА НАЛАШТОВУВАТИ ПРОМОКОДИ
## =============================================================================
## Усі промокоди прописуються нижче у словнику PROMO_REGISTRY.
## Ключ словника — це слово, яке вводить гравець (у ВЕРХНЬОМУ регістрі,
## регістр вводу гравця значення не має), АБО його SHA-256 хеш (для релізу,
## щоб коди не читалися відкритим текстом у бінарнику гри).
##
## Підтримуються 3 типи промокодів:
##
## 1) БЕЗСТРОКОВИЙ ПРОМОКОД (діє завжди, 1 раз на збереження):
##    Просто не вказуй поля дат (або залиш їх порожніми).
##    Приклад:
##      "WELCOME": {
##          "id": "promo_welcome",       # Унікальний ID для сейву (НЕ змінюй після релізу!)
##          "gold": 500,                 # Золоті монети (0 або не вказувати, якщо не треба)
##          "premium": 25,               # Преміум-монети
##          "items": []                  # Предмети: [{"id": "con_0001", "qty": 3}]
##      }
##
## 2) ПРОМОКОД ІЗ ТЕРМІНОМ ПРИДАТНОСТІ (діє у точні дати YYYY-MM-DD, 1 раз):
##    Додай "valid_from" та/або "valid_until" у форматі "РРРР-ММ-ДД" (включно).
##    Приклад (акція або подарунок для стрімера):
##      "XMAS2026": {
##          "id": "promo_xmas_2026",
##          "valid_from": "2026-12-20",  # Початок дії (можна пропустити)
##          "valid_until": "2027-01-10", # Останній день дії включно
##          "gold": 1000,
##          "premium": 10,
##          "items": [{"id": "con_0002", "qty": 2}]
##      }
##
## 3) ЩОРІЧНИЙ СЕЗОННИЙ ПРОМОКОД (одне й те саме слово працює щороку!):
##    Додай "repeat_yearly": true та вікно дат "MM-DD" ("season_start" / "season_end").
##    Система автоматично дописує рік сезону до ID у сейві (напр. promo_winter_2026,
##    а наступного року — promo_winter_2027), тому гравець може активувати той самий
##    код 1 раз на рік без нових патчів! Коректно підтримується перехід через Новий рік
##    (наприклад, "12-20" -> "01-10" вважається одним сезоном).
##    Приклад (Хелловін щороку з 25 жовтня по 5 листопада):
##      "HALLOWEEN": {
##          "id": "promo_halloween",
##          "repeat_yearly": true,
##          "season_start": "10-25",
##          "season_end": "11-05",
##          "gold": 400,
##          "premium": 15,
##          "items": [{"id": "con_0001", "qty": 5}]
##      }
##
## Порада для релізу (приховування тексту коду через SHA-256):
##   Можна замінити ключ "SECRETWORD" на результат "SECRETWORD".sha256_text()
##   (64 символи в нижньому регістрі) — гравець усе одно вводитиме SECRETWORD,
##   а промокод перевіриться автоматично.
## =============================================================================

## Сигнал успішної активації промокоду
signal promo_redeemed(code_id: String, reward_summary: String)

static var _instance: PromoCodeManager = null

## Список ID промокодів, уже активованих у поточному збереженні (зберігається в SaveManager)
var redeemed_codes: Array[String] = []

## Реєстр активних промокодів гри
const PROMO_REGISTRY: Dictionary = {
	# --- ПРИКЛАД ТИПУ 1: Безстроковий вітальний промокод ---
	"WELCOME": {
		"id": "promo_welcome",
		"gold": 500,
		"premium": 25,
		"items": []
	},
	"BLACKSMITH": {
		"id": "promo_blacksmith",
		"gold": 0,
		"premium": 0,
		"items": [
			{"id": "con_0002", "qty": 2},
			{"id": "con_0003", "qty": 2}
		]
	},

	# --- ПРИКЛАД ТИПУ 2: Промокод із точним терміном придатності (YYYY-MM-DD) ---
	"START2026": {
		"id": "promo_start_2026",
		"valid_from": "2026-01-01",
		"valid_until": "2026-12-31",
		"gold": 250,
		"premium": 0,
		"items": [
			{"id": "con_0001", "qty": 3}
		]
	},

	# --- ПРИКЛАД ТИПУ 3: Щорічний святковий промокод (перехід через Новий рік) ---
	"WINTER": {
		"id": "promo_winter_festival",
		"repeat_yearly": true,
		"season_start": "12-15",
		"season_end": "01-15",
		"gold": 600,
		"premium": 20,
		"items": [
			{"id": "con_0001", "qty": 5}
		]
	}
}

static func get_instance() -> PromoCodeManager:
	return _instance

func _ready() -> void:
	_instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS

## Скидання списку використаних промокодів при старті нової гри
func reset_for_new_game() -> void:
	redeemed_codes.clear()

## Активація промокоду для поточного активного гравця.
## Повертає словник: {"ok": bool, "message": String}
func redeem_code(raw_input: String) -> Dictionary:
	var normalized: String = raw_input.strip_edges().to_upper()
	if normalized.is_empty():
		return {
			"ok": false,
			"message": LocalizationManager.t("PROMO_ERR_EMPTY")
		}

	var player: Player = _find_active_player()
	if player == null:
		return {
			"ok": false,
			"message": LocalizationManager.t("PROMO_ERR_NO_GAME")
		}

	var entry: Dictionary = _lookup_promo_entry(normalized)
	if entry.is_empty():
		return {
			"ok": false,
			"message": LocalizationManager.t("PROMO_ERR_INVALID")
		}

	# Перевірка терміну придатності / сезонного вікна і формування унікального ID активації
	var validity: Dictionary = _check_validity_and_resolve_id(entry, normalized)
	if not bool(validity.get("ok", false)):
		return {
			"ok": false,
			"message": str(validity.get("message", LocalizationManager.t("PROMO_ERR_EXPIRED")))
		}

	var promo_id: String = str(validity.get("resolved_id", normalized))
	if redeemed_codes.has(promo_id):
		return {
			"ok": false,
			"message": LocalizationManager.t("PROMO_ERR_USED")
		}

	# Видача нагород гравцю: спочатку перевіряємо, що всі предмети вмістяться в сумку (промокод не гаситься і нічого не втрачається)
	var pre_item_db: ItemDB = GameDB.items
	var pre_items_val: Variant = entry.get("items", [])
	if pre_items_val is Array and pre_item_db != null:
		var reward_items: Array[ItemData] = []
		for pre_raw: Variant in (pre_items_val as Array):
			if not (pre_raw is Dictionary):
				continue
			var pre_spec: Dictionary = pre_raw as Dictionary
			var pre_id: String = str(pre_spec.get("id", ""))
			if pre_id.is_empty():
				continue
			var pre_obj: ItemData = pre_item_db.create_item(pre_id, maxi(1, int(pre_spec.get("qty", 1))))
			if pre_obj != null:
				reward_items.append(pre_obj)
		if not player.can_fit_items(reward_items):
			return {
				"ok": false,
				"message": LocalizationManager.t("INV_FULL_NOTICE")
			}

	# Видача нагород гравцю
	var reward_parts: Array[String] = []

	var gold_amount: int = maxi(0, int(entry.get("gold", 0)))
	if gold_amount > 0:
		player.add_gold(gold_amount)
		reward_parts.append(LocalizationManager.tf("PROMO_REWARD_GOLD_FMT", [gold_amount]))

	var prem_amount: int = maxi(0, int(entry.get("premium", 0)))
	if prem_amount > 0:
		player.add_premium_currency(prem_amount)
		reward_parts.append(LocalizationManager.tf("PROMO_REWARD_PREM_FMT", [prem_amount]))

	var item_db: ItemDB = GameDB.items
	var items_val: Variant = entry.get("items", [])
	if items_val is Array and item_db != null:
		for raw_item: Variant in (items_val as Array):
			if not (raw_item is Dictionary):
				continue
			var item_spec: Dictionary = raw_item as Dictionary
			var item_id: String = str(item_spec.get("id", ""))
			var qty: int = maxi(1, int(item_spec.get("qty", 1)))
			if item_id.is_empty():
				continue
			var item_obj: ItemData = item_db.create_item(item_id, qty)
			if item_obj != null:
				player.add_item(item_obj)
				var item_title: String = item_obj.get_localized_name()
				if qty > 1:
					reward_parts.append("%s ×%d" % [item_title, qty])
				else:
					reward_parts.append(item_title)

	redeemed_codes.append(promo_id)

	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave(true)

	var summary: String = ", ".join(reward_parts)
	promo_redeemed.emit(promo_id, summary)
	return {
		"ok": true,
		"message": LocalizationManager.tf("PROMO_SUCCESS_FMT", [summary])
	}

## Перевіряє термін дії (фіксовані дати YYYY-MM-DD або щорічне вікно MM-DD) та повертає ID для сейву
func _check_validity_and_resolve_id(entry: Dictionary, fallback_id: String) -> Dictionary:
	var base_id: String = str(entry.get("id", fallback_id))
	var today: Dictionary = Time.get_date_dict_from_system()
	var cur_year: int = int(today.get("year", 2026))
	var cur_month: int = int(today.get("month", 1))
	var cur_day: int = int(today.get("day", 1))
	var today_ymd: int = cur_year * 10000 + cur_month * 100 + cur_day
	var today_md: int = cur_month * 100 + cur_day

	# Тип 3: Щорічний сезонний промокод
	if bool(entry.get("repeat_yearly", false)):
		var start_md: int = _parse_md(str(entry.get("season_start", "")))
		var end_md: int = _parse_md(str(entry.get("season_end", "")))
		if start_md > 0 and end_md > 0:
			if start_md <= end_md:
				# Сезон у межах одного року (напр. 10-25 .. 11-05)
				if today_md < start_md or today_md > end_md:
					return {
						"ok": false,
						"message": LocalizationManager.t("PROMO_ERR_OUT_OF_SEASON")
					}
				return {"ok": true, "resolved_id": "%s_%d" % [base_id, cur_year]}
			else:
				# Сезон із переходом через Новий рік (напр. 12-15 .. 01-15)
				if today_md >= start_md:
					return {"ok": true, "resolved_id": "%s_%d" % [base_id, cur_year]}
				elif today_md <= end_md:
					# Січень належить до того самого сезону, що почався у грудні минулого року
					return {"ok": true, "resolved_id": "%s_%d" % [base_id, cur_year - 1]}
				else:
					return {
						"ok": false,
						"message": LocalizationManager.t("PROMO_ERR_OUT_OF_SEASON")
					}
		# Якщо repeat_yearly увімкнено без дат — просто оновлюється щороку 1 січня
		return {"ok": true, "resolved_id": "%s_%d" % [base_id, cur_year]}

	# Тип 2: Одноразовий промокод із фіксованими датами YYYY-MM-DD
	var from_ymd: int = _parse_ymd(str(entry.get("valid_from", "")))
	if from_ymd > 0 and today_ymd < from_ymd:
		return {
			"ok": false,
			"message": LocalizationManager.t("PROMO_ERR_NOT_STARTED")
		}

	var until_ymd: int = _parse_ymd(str(entry.get("valid_until", "")))
	if until_ymd > 0 and today_ymd > until_ymd:
		return {
			"ok": false,
			"message": LocalizationManager.t("PROMO_ERR_EXPIRED")
		}

	# Тип 1 (безстроковий) або чинний Тип 2
	return {"ok": true, "resolved_id": base_id}

## Парсить дату формату "YYYY-MM-DD" у число YYYYMMDD (0 якщо порожньо або невалідно)
func _parse_ymd(date_str: String) -> int:
	var cleaned: String = date_str.strip_edges()
	if cleaned.is_empty():
		return 0
	var parts: PackedStringArray = cleaned.split("-")
	if parts.size() != 3:
		push_warning("PromoCodeManager: Некоректний формат дати (очікується YYYY-MM-DD): " + cleaned)
		return 0
	var y: int = parts[0].to_int()
	var m: int = parts[1].to_int()
	var d: int = parts[2].to_int()
	if y < 2000 or m < 1 or m > 12 or d < 1 or d > 31:
		return 0
	return y * 10000 + m * 100 + d

## Парсить сезонну дату формату "MM-DD" у число MMDD (0 якщо порожньо або невалідно)
func _parse_md(md_str: String) -> int:
	var cleaned: String = md_str.strip_edges()
	if cleaned.is_empty():
		return 0
	var parts: PackedStringArray = cleaned.split("-")
	if parts.size() != 2:
		push_warning("PromoCodeManager: Некоректний формат сезонної дати (очікується MM-DD): " + cleaned)
		return 0
	var m: int = parts[0].to_int()
	var d: int = parts[1].to_int()
	if m < 1 or m > 12 or d < 1 or d > 31:
		return 0
	return m * 100 + d

## Пошук промокоду спочатку за прямим ключем, а потім за SHA-256 хешем
func _lookup_promo_entry(code_upper: String) -> Dictionary:
	if PROMO_REGISTRY.has(code_upper) and PROMO_REGISTRY[code_upper] is Dictionary:
		return PROMO_REGISTRY[code_upper] as Dictionary
	var code_hash: String = code_upper.sha256_text()
	if PROMO_REGISTRY.has(code_hash) and PROMO_REGISTRY[code_hash] is Dictionary:
		return PROMO_REGISTRY[code_hash] as Dictionary
	return {}

func _find_active_player() -> Player:
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	var found: Node = tree.get_first_node_in_group("Player")
	if found is Player and is_instance_valid(found):
		return found as Player
	return null

## Серіалізація для SaveManager та Steam Cloud
func to_dict() -> Dictionary:
	return {
		"redeemed_codes": redeemed_codes.duplicate()
	}

## Відновлення списку використаних промокодів зі збереження
func from_dict(data: Dictionary) -> void:
	redeemed_codes.clear()
	var saved_val: Variant = data.get("redeemed_codes", [])
	if saved_val is Array:
		for raw_code: Variant in (saved_val as Array):
			var code_id: String = str(raw_code).strip_edges()
			if not code_id.is_empty() and not redeemed_codes.has(code_id):
				redeemed_codes.append(code_id)
