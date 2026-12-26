extends Node
class_name SaveManager

## Сигнали завершення збереження та завантаження прогресу
signal game_saved(slot: int, success: bool)
signal game_loaded(slot: int, success: bool)

const SAVE_VERSION: int = 1
const SAVE_PATH_TEMPLATE: String = "user://save_slot_%d.json"
const BACKUP_SUFFIX: String = ".bak"
## Затримка об'єднання частих подій (debounce), щоб не перевантажувати диск/флеш телефона
const AUTOSAVE_DEBOUNCE_SECONDS: float = 2.0
## Періодичне фонове автозбереження позиції та часу доби (у секундах)
const PERIODIC_AUTOSAVE_SECONDS: float = 60.0

static var _instance: SaveManager = null

# Активний слот персонажа (у майбутньому легко розширити до 3 слотів героїв)
var active_slot: int = 1
# Якщо > 0, після завантаження world.tscn автоматично застосується цей слот збереження
var pending_load_slot: int = -1
# Прапорець паузи автозбереження (зручно вимикати під час тестів через F1 Адмін-панель)
var autosave_enabled: bool = true

var _autosave_dirty: bool = false
var _debounce_timer: float = 0.0
var _periodic_timer: float = 0.0
var _is_loading: bool = false

var _bound_player: Player = null
var _bound_world: Node = null

## Повертає активний екземпляр менеджера збережень
static func get_instance() -> SaveManager:
	return _instance

func _ready() -> void:
	_instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	if _is_loading or not autosave_enabled:
		return

	if _bound_player == null or not is_instance_valid(_bound_player):
		_autosave_dirty = false
		_debounce_timer = 0.0
		_periodic_timer = 0.0
		return

	# 1. Дебаунс-збереження після важливих ігрових подій (лут, екіп, золото, рівень, чанк)
	if _autosave_dirty:
		_debounce_timer -= delta
		if _debounce_timer <= 0.0:
			_autosave_dirty = false
			save_game(active_slot)
			_periodic_timer = 0.0
			return

	# 2. Періодичне фонове збереження під час активної гри (позиція та ігровий час)
	if not get_tree().paused:
		_periodic_timer += delta
		if _periodic_timer >= PERIODIC_AUTOSAVE_SECONDS:
			_periodic_timer = 0.0
			save_game(active_slot)

## Автоматичне миттєве збереження при закритті вікна ПК або згортанні гри на Android / iOS
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST:
			if autosave_enabled and not _is_loading and _find_player() != null:
				_autosave_dirty = false
				save_game(active_slot)

## Повний шлях до файлу збереження (сумісний зі Steam Cloud, Android та iOS)
func get_save_path(slot: int = 1) -> String:
	return SAVE_PATH_TEMPLATE % clampi(slot, 1, 10)

## Перевірка наявності збереження (основного або резервної копії .bak)
func has_save(slot: int = 1) -> bool:
	var main_path: String = get_save_path(slot)
	return FileAccess.file_exists(main_path) or FileAccess.file_exists(main_path + BACKUP_SUFFIX)

## Повертає короткий опис збереження для кнопки «Продовжити» в головному меню
func get_save_summary(slot: int = 1) -> String:
	var raw_dict: Dictionary = _read_save_dict(slot)
	if raw_dict.is_empty():
		return ""

	var meta_val: Variant = raw_dict.get("meta", {})
	if meta_val is Dictionary:
		var meta: Dictionary = meta_val as Dictionary
		var lvl: int = int(meta.get("level", 1))
		var time_str: String = str(meta.get("time_formatted", ""))
		if time_str.is_empty():
			time_str = LocalizationManager.tf("TIME_DAY_FMT", [int(meta.get("day", 1)), 8, 0], "День %d • %02d:%02d")
		return LocalizationManager.tf("SAVE_SUMMARY_FMT", [lvl, time_str], "Рівень %d • %s")
	return LocalizationManager.tf("SAVE_SLOT_FALLBACK_FMT", [slot], "Збереження #%d")

## Запуск нової гри зі скиданням часу доби
func start_new_game(slot: int = 1) -> void:
	if SceneTransition.is_busy():
		return
	active_slot = clampi(slot, 1, 10)
	pending_load_slot = -1
	_autosave_dirty = false
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		tm.reset_to_new_game()
	var promo_mgr: PromoCodeManager = PromoCodeManager.get_instance()
	if promo_mgr != null:
		promo_mgr.reset_for_new_game()
	SceneTransition.transition_to("res://scenes/world/world.tscn")

## Продовження збереженої гри з головного меню
func continue_saved_game(slot: int = 1) -> bool:
	if SceneTransition.is_busy():
		return true
	if not has_save(slot):
		return false
	active_slot = clampi(slot, 1, 10)
	pending_load_slot = active_slot
	_autosave_dirty = false
	SceneTransition.transition_to("res://scenes/world/world.tscn")
	return true

## Викликається сценою світу після завантаження, щоб застосувати очікуване збереження
func consume_pending_load() -> void:
	if pending_load_slot <= 0:
		return
	var slot_to_load: int = pending_load_slot
	pending_load_slot = -1
	load_game(slot_to_load)

## Підписка на події активного гравця та світу для MMO-автозбереження
func bind_active_world(player: Player, world_node: Node) -> void:
	_unbind_previous()
	_bound_player = player
	_bound_world = world_node

	if _bound_player != null and is_instance_valid(_bound_player):
		_bound_player.inventory_updated.connect(_on_event_autosave)
		_bound_player.equipment_changed.connect(_on_event_autosave)
		_bound_player.gold_changed.connect(_on_int_event_autosave)
		_bound_player.level_changed.connect(_on_int_event_autosave)
		_bound_player.player_died.connect(_on_immediate_autosave)
		if _bound_player.experience != null:
			_bound_player.experience.stat_points_changed.connect(_on_int_event_autosave)
		if _bound_player.quests != null:
			_bound_player.quests.quests_updated.connect(_on_event_autosave)
		if _bound_player.skills != null:
			_bound_player.skills.skills_updated.connect(_on_event_autosave)

	if _bound_world != null and is_instance_valid(_bound_world) and _bound_world.has_signal("chunk_and_biome_changed"):
		_bound_world.connect("chunk_and_biome_changed", _on_chunk_changed_autosave)

## Запит автозбереження (immediate = true для миттєвого запису при виході чи заточці)
func request_autosave(immediate: bool = false) -> void:
	if not autosave_enabled or _is_loading or _find_player() == null:
		return
	if immediate:
		_autosave_dirty = false
		_debounce_timer = 0.0
		_periodic_timer = 0.0
		save_game(active_slot)
	else:
		_autosave_dirty = true
		_debounce_timer = AUTOSAVE_DEBOUNCE_SECONDS

## Збереження поточного стану гравця та світу у JSON із захисною резервною копією (.bak)
func save_game(slot: int = 1) -> bool:
	var player: Player = _find_player()
	if player == null:
		push_warning("SaveManager: Неможливо зберегти гру — гравця не знайдено у поточній сцені.")
		game_saved.emit(slot, false)
		return false

	var tm: TimeManager = TimeManager.get_instance()
	var lvl: int = player.experience.current_level if player.experience != null else 1
	var day_num: int = tm.current_day if tm != null else 1
	var time_text: String = tm.get_formatted_time() if tm != null else "День 1 • 08:00"

	var player_dict: Dictionary = player.to_dict()
	# Якщо гравець загинув — зберігаємо безпечну точку відродження на хуторі, щоб уникнути циклу смерті під босом
	if player.is_dead:
		player_dict["position_x"] = player.spawn_point.x
		player_dict["position_y"] = player.spawn_point.y

	var payload: Dictionary = {
		"version": SAVE_VERSION,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
		"meta": {
			"level": lvl,
			"day": day_num,
			"time_formatted": time_text,
			"gold": player.gold
		},
		"player": player_dict,
		"time": tm.to_dict() if tm != null else {},
		"promo": PromoCodeManager.get_instance().to_dict() if PromoCodeManager.get_instance() != null else {}
	}

	var json_text: String = JSON.stringify(payload, "\t")
	var path: String = get_save_path(slot)
	var tmp_path: String = path + ".tmp"
	_create_backup_if_exists(path)

	# Атомарний запис через тимчасовий файл (.tmp -> rename) захищає сейв при раптовому збої живлення
	var tmp_file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if tmp_file == null:
		push_error("SaveManager: Помилка відкриття тимчасового файлу для запису -> " + tmp_path)
		game_saved.emit(slot, false)
		return false
	tmp_file.store_string(json_text)
	tmp_file.flush()
	tmp_file.close()

	var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
	var abs_dst: String = ProjectSettings.globalize_path(path)
	var rename_err: Error = DirAccess.rename_absolute(abs_tmp, abs_dst)
	if rename_err != OK:
		# Fallback для платформ, де rename не перезаписує існуючий файл
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(abs_dst)
		rename_err = DirAccess.rename_absolute(abs_tmp, abs_dst)
	if rename_err != OK:
		var direct_file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if direct_file == null:
			push_error("SaveManager: Помилка запису файлу збереження -> " + path)
			game_saved.emit(slot, false)
			return false
		direct_file.store_string(json_text)
		direct_file.close()
		if FileAccess.file_exists(tmp_path):
			DirAccess.remove_absolute(abs_tmp)

	game_saved.emit(slot, true)
	return true

## Завантаження стану гравця та світу (з автоматичним відновленням із .bak при пошкодженні)
func load_game(slot: int = 1) -> bool:
	var payload: Dictionary = _read_save_dict(slot)
	if payload.is_empty():
		game_loaded.emit(slot, false)
		return false

	var player: Player = _find_player()
	if player == null:
		push_warning("SaveManager: Неможливо завантажити — гравця не знайдено у поточній сцені.")
		game_loaded.emit(slot, false)
		return false

	_is_loading = true
	_autosave_dirty = false

	var tm: TimeManager = TimeManager.get_instance()
	var time_data: Variant = payload.get("time", {})
	if tm != null and time_data is Dictionary:
		tm.from_dict(time_data as Dictionary)

	var promo_mgr: PromoCodeManager = PromoCodeManager.get_instance()
	if promo_mgr != null:
		var promo_data: Variant = payload.get("promo", {})
		if promo_data is Dictionary:
			promo_mgr.from_dict(promo_data as Dictionary)
		else:
			promo_mgr.reset_for_new_game()

	var player_data_dict: Variant = payload.get("player", {})
	if player_data_dict is Dictionary:
		player.from_dict(player_data_dict as Dictionary)
		if player.is_dead:
			player.is_dead = false
			player.set_collision_layer_value(Player.PLAYER_LAYER, true)
			player.set_collision_mask_value(Player.WORLD_LAYER, true)
			if player.visuals != null:
				player.visuals.modulate.a = 1.0
		if player.health != null:
			player.health.initialize_health()

	_is_loading = false
	game_loaded.emit(slot, true)
	return true

## Повне скидання прогресу активного слота і миттєвий старт з чистого листа (для тестів)
func wipe_and_restart(slot: int = 1) -> void:
	_autosave_dirty = false
	delete_save(slot)
	start_new_game(slot)

## Видалення файлу збереження та його резервної копії
func delete_save(slot: int = 1) -> bool:
	var path: String = get_save_path(slot)
	var bak_path: String = path + BACKUP_SUFFIX
	var removed: bool = false
	if FileAccess.file_exists(path):
		removed = DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK
	if FileAccess.file_exists(bak_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(bak_path))
	return removed

func _create_backup_if_exists(main_path: String) -> void:
	if not FileAccess.file_exists(main_path):
		return
	var src: FileAccess = FileAccess.open(main_path, FileAccess.READ)
	if src == null:
		return
	var old_text: String = src.get_as_text()
	src.close()
	if old_text.is_empty():
		return
	var bak: FileAccess = FileAccess.open(main_path + BACKUP_SUFFIX, FileAccess.WRITE)
	if bak != null:
		bak.store_string(old_text)
		bak.close()

func _read_save_dict(slot: int) -> Dictionary:
	var main_path: String = get_save_path(slot)
	var parsed_main: Dictionary = _parse_json_file(main_path)
	if not parsed_main.is_empty():
		return parsed_main

	# Якщо основний файл пошкоджений або відсутній — відновлюємося з резервної копії .bak
	var bak_path: String = main_path + BACKUP_SUFFIX
	var parsed_bak: Dictionary = _parse_json_file(bak_path)
	if not parsed_bak.is_empty():
		push_warning("SaveManager: Основний сейв недоступний, відновлено з резервної копії -> " + bak_path)
		return parsed_bak

	return {}

func _parse_json_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var content: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(content)
	if parsed is Dictionary:
		return parsed as Dictionary
	push_warning("SaveManager: Пошкоджений JSON у файлі -> " + path)
	return {}

func _unbind_previous() -> void:
	if _bound_player != null and is_instance_valid(_bound_player):
		if _bound_player.inventory_updated.is_connected(_on_event_autosave):
			_bound_player.inventory_updated.disconnect(_on_event_autosave)
		if _bound_player.equipment_changed.is_connected(_on_event_autosave):
			_bound_player.equipment_changed.disconnect(_on_event_autosave)
		if _bound_player.gold_changed.is_connected(_on_int_event_autosave):
			_bound_player.gold_changed.disconnect(_on_int_event_autosave)
		if _bound_player.level_changed.is_connected(_on_int_event_autosave):
			_bound_player.level_changed.disconnect(_on_int_event_autosave)
		if _bound_player.player_died.is_connected(_on_immediate_autosave):
			_bound_player.player_died.disconnect(_on_immediate_autosave)
		if _bound_player.experience != null and _bound_player.experience.stat_points_changed.is_connected(_on_int_event_autosave):
			_bound_player.experience.stat_points_changed.disconnect(_on_int_event_autosave)
		if _bound_player.quests != null and _bound_player.quests.quests_updated.is_connected(_on_event_autosave):
			_bound_player.quests.quests_updated.disconnect(_on_event_autosave)
		if _bound_player.skills != null and _bound_player.skills.skills_updated.is_connected(_on_event_autosave):
			_bound_player.skills.skills_updated.disconnect(_on_event_autosave)

	if _bound_world != null and is_instance_valid(_bound_world) and _bound_world.has_signal("chunk_and_biome_changed"):
		if _bound_world.is_connected("chunk_and_biome_changed", _on_chunk_changed_autosave):
			_bound_world.disconnect("chunk_and_biome_changed", _on_chunk_changed_autosave)

	_bound_player = null
	_bound_world = null

func _on_event_autosave() -> void:
	request_autosave(false)

func _on_int_event_autosave(_val: int) -> void:
	request_autosave(false)

func _on_chunk_changed_autosave(_chunk_idx: int, _biome_idx: int) -> void:
	request_autosave(false)

func _on_immediate_autosave() -> void:
	request_autosave(true)

func _find_player() -> Player:
	if _bound_player != null and is_instance_valid(_bound_player):
		return _bound_player
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	var found: Node = tree.get_first_node_in_group("Player")
	if found is Player and is_instance_valid(found):
		return found as Player
	return null
