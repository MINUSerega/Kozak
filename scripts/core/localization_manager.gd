extends Node
class_name LocalizationManager

## Сигнал миттєвої зміни мови гри (без перезавантаження сцени)
signal language_changed(locale_code: String)

## Порядок підтримуваних мов (код -> самоназва, щоб гравець завжди впізнав свою мову)
const SUPPORTED_LOCALES: Array[Dictionary] = [
	{"code": "uk", "native": "Українська"},
	{"code": "en", "native": "English"},
	{"code": "pl", "native": "Polski"},
	{"code": "ro", "native": "Română"},
	{"code": "de", "native": "Deutsch"},
	{"code": "fr", "native": "Français"}
]

const CSV_FILES: Array[String] = [
	"res://data/localization/ui_locale.csv",
	"res://data/localization/content_locale.csv"
]

const DEFAULT_LOCALE: String = "uk"

static var _instance: LocalizationManager = null

var _current_locale: String = DEFAULT_LOCALE
# Резервна таблиця українських перекладів на випадок відсутнього ключа в іншій мові
var _fallback_uk: Dictionary = {}
# Словник перекладів у пам'яті: { locale_code (String): { key (String): String } }
var _tables: Dictionary = {}

## Повертає активний екземпляр менеджера локалізації
static func get_instance() -> LocalizationManager:
	return _instance

func _ready() -> void:
	_instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	reload_translations()

## Перезавантажує всі CSV-таблиці перекладів і реєструє їх у нативному TranslationServer Godot
func reload_translations() -> void:
	_fallback_uk.clear()
	_tables.clear()

	for loc_def: Dictionary in SUPPORTED_LOCALES:
		var code: String = str(loc_def["code"])
		_tables[code] = {}

	var loaded_from_csv: bool = false
	for csv_path: String in CSV_FILES:
		if _load_csv_into_tables(csv_path):
			loaded_from_csv = true

	if loaded_from_csv:
		for loc_def: Dictionary in SUPPORTED_LOCALES:
			var code: String = str(loc_def["code"])
			var tr_res: Translation = Translation.new()
			tr_res.locale = code
			var lang_map: Dictionary = _tables.get(code, {}) as Dictionary
			for key_var: Variant in lang_map.keys():
				tr_res.add_message(StringName(str(key_var)), StringName(str(lang_map[key_var])))
			TranslationServer.add_translation(tr_res)
	else:
		# Резерв для експортованих білдів, якщо в пакеті лишилися лише скомпільовані .translation файли
		_load_compiled_translations_fallback()

	TranslationServer.set_locale(_current_locale)

func _load_csv_into_tables(csv_path: String) -> bool:
	if not FileAccess.file_exists(csv_path):
		push_warning("LocalizationManager: Файл перекладів не знайдено -> " + csv_path)
		return false

	var file: FileAccess = FileAccess.open(csv_path, FileAccess.READ)
	if file == null:
		push_error("LocalizationManager: Не вдалося відкрити файл перекладів -> " + csv_path)
		return false

	var headers: PackedStringArray = file.get_csv_line(",")
	if headers.size() < 2:
		file.close()
		return false

	# Прибираємо UTF-8 BOM із першого заголовка, якщо файл зберігався через Excel
	if headers[0].begins_with("\ufeff"):
		headers[0] = headers[0].substr(1)

	var col_to_locale: Dictionary = {}
	for col_idx: int in range(1, headers.size()):
		var col_code: String = headers[col_idx].strip_edges().to_lower()
		if _tables.has(col_code):
			col_to_locale[col_idx] = col_code

	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line(",")
		if row.size() < 2:
			continue
		var key: String = row[0].strip_edges()
		if key.is_empty() or key.begins_with("#"):
			continue

		for col_idx_var: Variant in col_to_locale.keys():
			var col_idx: int = int(col_idx_var)
			if col_idx >= row.size():
				continue
			var loc_code: String = str(col_to_locale[col_idx])
			var text_val: String = row[col_idx].replace("\\n", "\n")
			if not text_val.is_empty():
				var lang_map: Dictionary = _tables[loc_code] as Dictionary
				lang_map[key] = text_val
				if loc_code == DEFAULT_LOCALE:
					_fallback_uk[key] = text_val

	file.close()
	return true

func _load_compiled_translations_fallback() -> void:
	for csv_path: String in CSV_FILES:
		var base_path: String = csv_path.get_basename()
		for loc_def: Dictionary in SUPPORTED_LOCALES:
			var code: String = str(loc_def["code"])
			var tr_path: String = "%s.%s.translation" % [base_path, code]
			if ResourceLoader.exists(tr_path):
				var res: Resource = load(tr_path)
				if res is Translation:
					TranslationServer.add_translation(res as Translation)

## Нормалізує код мови до одного з 6 підтримуваних
static func normalize_locale(locale_code: String) -> String:
	var clean: String = locale_code.strip_edges().to_lower()
	if clean.contains("_"):
		clean = clean.split("_")[0]
	if clean.contains("-"):
		clean = clean.split("-")[0]
	if clean == "ua":
		clean = "uk"
	for loc_def: Dictionary in SUPPORTED_LOCALES:
		if str(loc_def["code"]) == clean:
			return clean
	return DEFAULT_LOCALE

## Індекс мови у SUPPORTED_LOCALES (для OptionButton у налаштуваннях)
static func get_locale_index(locale_code: String) -> int:
	var norm: String = normalize_locale(locale_code)
	for i: int in range(SUPPORTED_LOCALES.size()):
		if str(SUPPORTED_LOCALES[i]["code"]) == norm:
			return i
	return 0

## Встановлює активну мову гри миттєво без перезапуску
func set_language(locale_code: String) -> void:
	var norm: String = normalize_locale(locale_code)
	var changed: bool = (norm != _current_locale)
	_current_locale = norm
	TranslationServer.set_locale(_current_locale)
	if changed:
		language_changed.emit(_current_locale)

## Повертає код поточної мови (uk / en / pl / ro / de / fr)
func get_language() -> String:
	return _current_locale

## Основний переклад ключа із безпечним fallback (ніколи не показує сирий ключ, якщо є український переклад)
static func t(key: String, fallback: String = "") -> String:
	if key.is_empty():
		return fallback
	if _instance != null:
		var cur_map: Dictionary = _instance._tables.get(_instance._current_locale, {}) as Dictionary
		if cur_map.has(key):
			return str(cur_map[key])
		var translated: String = TranslationServer.translate(StringName(key))
		if translated != key:
			return translated
		if _instance._fallback_uk.has(key):
			return str(_instance._fallback_uk[key])
		return fallback if not fallback.is_empty() else key
	var direct: String = TranslationServer.translate(StringName(key))
	if direct != key:
		return direct
	return fallback if not fallback.is_empty() else key

## Переклад форматного рядка із підстановкою аргументів
static func tf(key: String, args: Array, fallback: String = "") -> String:
	var template: String = t(key, fallback)
	if args.is_empty():
		return template
	return template % args

# ==============================================================================
# ПОМІЧНИКИ ЛОКАЛІЗАЦІЇ КОНТЕНТУ (ПРЕДМЕТИ, ВОРОГИ, NPC, КОДЕКС, РЕЦЕПТИ)
# ==============================================================================

static func item_name(item_id: String, fallback: String = "") -> String:
	if item_id.is_empty():
		return fallback
	return t("item_%s_name" % item_id, fallback if not fallback.is_empty() else item_id)

static func item_desc(item_id: String, fallback: String = "") -> String:
	if item_id.is_empty():
		return fallback
	return t("item_%s_desc" % item_id, fallback)

static func mob_name(mob_id: String, fallback: String = "") -> String:
	if mob_id.is_empty():
		return fallback
	return t("mob_%s_name" % mob_id, fallback if not fallback.is_empty() else mob_id)

static func npc_name(npc_id: String, fallback: String = "") -> String:
	if npc_id.is_empty():
		return fallback
	return t("npc_%s_name" % npc_id, fallback if not fallback.is_empty() else npc_id)

static func npc_role(npc_id: String, fallback: String = "") -> String:
	if npc_id.is_empty():
		return fallback
	return t("npc_%s_role" % npc_id, fallback)

static func npc_greeting(npc_id: String, is_night: bool, fallback: String = "") -> String:
	if npc_id.is_empty():
		return fallback
	var suffix: String = "greeting_night" if is_night else "greeting_day"
	return t("npc_%s_%s" % [npc_id, suffix], fallback)

## Перевіряє, чи існує ключ перекладу в завантажених таблицях локалізації
static func has_key(key: String) -> bool:
	if key.is_empty() or _instance == null:
		return false
	var cur_map: Dictionary = _instance._tables.get(_instance._current_locale, {}) as Dictionary
	return cur_map.has(key) or _instance._fallback_uk.has(key)

## Повертає список ключів живих реплік NPC для заданої категорії ("day", "night", "combat")
static func npc_bark_keys(npc_id: String, category: String) -> Array[String]:
	var result: Array[String] = []
	if npc_id.is_empty() or category.is_empty():
		return result
	for idx: int in range(16):
		var key: String = "npc_%s_bark_%s_%d" % [npc_id, category, idx]
		if has_key(key):
			result.append(key)
		else:
			break
	return result

static func npc_talk_line(npc_id: String, line_idx: int, fallback: String = "") -> String:
	if npc_id.is_empty():
		return fallback
	return t("npc_%s_talk_%d" % [npc_id, line_idx], fallback)

static func codex_title(codex_id: String, fallback: String = "") -> String:
	if codex_id.is_empty():
		return fallback
	return t("codex_%s_title" % codex_id, fallback)

static func codex_bonus(codex_id: String, fallback: String = "") -> String:
	if codex_id.is_empty():
		return fallback
	return t("codex_%s_bonus" % codex_id, fallback)

static func codex_category(raw_cat: String) -> String:
	match raw_cat:
		"Мисливство":
			return t("CODEX_CAT_HUNTING", raw_cat)
		"Збір ресурсів":
			return t("CODEX_CAT_GATHERING", raw_cat)
		"Ремесло":
			return t("CODEX_CAT_CRAFTING", raw_cat)
		"Спорядження":
			return t("CODEX_CAT_EQUIPMENT", raw_cat)
		"Заточка":
			return t("CODEX_CAT_ENCHANTING", raw_cat)
		_:
			return raw_cat

static func recipe_category(raw_cat: String) -> String:
	match raw_cat:
		"Матеріали":
			return t("RECIPE_CAT_MATERIALS", raw_cat)
		"Зілля та Сувої":
			return t("RECIPE_CAT_POTIONS_SCROLLS", raw_cat)
		"Алхімія":
			return t("RECIPE_CAT_ALCHEMY", raw_cat)
		"Кулінарія":
			return t("RECIPE_CAT_COOKING", raw_cat)
		"Спорядження":
			return t("RECIPE_CAT_EQUIPMENT", raw_cat)
		_:
			return raw_cat
