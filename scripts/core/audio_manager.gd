extends Node
class_name AudioManager

## Централізована звукова система гри (Фаза 3 Vertical Slice).
## Працює за принципом drop-in: достатньо покласти .ogg / .wav / .mp3 файл у assets/audio/music/ або assets/audio/sfx/
## із відповідним іменем — гра підхопить його автоматично без жодного рядка коду.

const MUSIC_DIR: String = "res://assets/audio/music/"
const SFX_DIR: String = "res://assets/audio/sfx/"
const SUPPORTED_EXTS: Array[String] = [".ogg", ".wav", ".mp3"]

const SFX_POOL_SIZE: int = 12
const DEFAULT_MUSIC_CROSSFADE_SEC: float = 2.2
const SILENT_DB: float = -42.0

## Реєстр параметрів SFX-подій: розкид висоти тону (pitch_jitter), мін. пауза (min_interval) та гучність (volume_db)
const SFX_PROFILES: Dictionary = {
	"ui_click":       {"pitch": 0.03, "cooldown": 0.04, "db": -3.0},
	"sword_swing":    {"pitch": 0.08, "cooldown": 0.08, "db": -2.0},
	"hit_normal":     {"pitch": 0.08, "cooldown": 0.05, "db": -1.5},
	"hit_crit":       {"pitch": 0.05, "cooldown": 0.06, "db": 0.5},
	"evade":          {"pitch": 0.06, "cooldown": 0.06, "db": -2.0},
	"footstep":       {"pitch": 0.10, "cooldown": 0.14, "db": -8.0},
	"loot_drop":      {"pitch": 0.06, "cooldown": 0.08, "db": -3.0},
	"loot_pickup":    {"pitch": 0.05, "cooldown": 0.05, "db": -1.5},
	"potion_drink":   {"pitch": 0.04, "cooldown": 0.15, "db": -1.0},
	"bag_full":       {"pitch": 0.02, "cooldown": 0.35, "db": -2.0},
	"level_up":       {"pitch": 0.00, "cooldown": 0.50, "db": 0.0},
	"enchant_ok":     {"pitch": 0.02, "cooldown": 0.20, "db": 0.0},
	"enchant_fail":   {"pitch": 0.03, "cooldown": 0.20, "db": 0.0},
	"craft_ok":       {"pitch": 0.04, "cooldown": 0.15, "db": -1.0},
	"gold_coin":      {"pitch": 0.06, "cooldown": 0.08, "db": -2.0},
	"quest_accept":      {"pitch": 0.00, "cooldown": 0.25, "db": -1.0},
	"quest_complete":    {"pitch": 0.00, "cooldown": 0.25, "db": 0.0},
	"achievement_unlock":{"pitch": 0.00, "cooldown": 0.30, "db": 0.5},
	"gather_hit":        {"pitch": 0.08, "cooldown": 0.10, "db": -2.5},
	"mount_summon":      {"pitch": 0.04, "cooldown": 0.25, "db": -1.0},
	"mount_dismount":    {"pitch": 0.04, "cooldown": 0.25, "db": -2.0},
	"hoofstep":          {"pitch": 0.10, "cooldown": 0.14, "db": -5.5}
}

static var _instance: AudioManager = null

var _music_a: AudioStreamPlayer = null
var _music_b: AudioStreamPlayer = null
var _active_deck_is_a: bool = true
var _current_music_id: String = ""
var _music_tween: Tween = null
var _in_world_mode: bool = false

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_cursor: int = 0
var _stream_cache: Dictionary = {}
var _last_played_msec: Dictionary = {}

static func get_instance() -> AudioManager:
	return _instance

## Швидкий глобальний виклик звуку SFX з будь-якого скрипта (безпечний, якщо файл ще не додано)
static func play_sfx(sfx_id: String, volume_offset_db: float = 0.0) -> void:
	if _instance != null and is_instance_valid(_instance):
		_instance.play_sfx_event(sfx_id, volume_offset_db)

## Швидкий глобальний виклик зміни музики (з плавним кросфейдом)
static func play_music(track_id: String, crossfade_sec: float = DEFAULT_MUSIC_CROSSFADE_SEC) -> void:
	if _instance != null and is_instance_valid(_instance):
		_instance.play_music_track(track_id, crossfade_sec)

func _ready() -> void:
	_instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	_build_players()
	_bind_time_and_scene_hooks()

func _exit_tree() -> void:
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		if tm.day_started.is_connected(_on_day_started):
			tm.day_started.disconnect(_on_day_started)
		if tm.night_started.is_connected(_on_night_started):
			tm.night_started.disconnect(_on_night_started)
	var tree: SceneTree = get_tree()
	if tree != null and tree.node_added.is_connected(_on_tree_node_added):
		tree.node_added.disconnect(_on_tree_node_added)

## Гарантує наявність шин "Music" та "SFX" у AudioServer і синхронізує їх зі слайдерами GameSettings
func _ensure_audio_buses() -> void:
	for bus_name: String in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var new_idx: int = AudioServer.bus_count
			AudioServer.add_bus(new_idx)
			AudioServer.set_bus_name(new_idx, bus_name)
			AudioServer.set_bus_send(new_idx, "Master")

	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		settings.apply_audio()

func _build_players() -> void:
	_music_a = AudioStreamPlayer.new()
	_music_a.name = "MusicDeckA"
	_music_a.bus = "Music"
	_music_a.volume_db = SILENT_DB
	add_child(_music_a)

	_music_b = AudioStreamPlayer.new()
	_music_b.name = "MusicDeckB"
	_music_b.bus = "Music"
	_music_b.volume_db = SILENT_DB
	add_child(_music_b)

	for i: int in range(SFX_POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "SfxChannel_%d" % (i + 1)
		player.bus = "SFX"
		add_child(player)
		_sfx_pool.append(player)

func _bind_time_and_scene_hooks() -> void:
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		if not tm.day_started.is_connected(_on_day_started):
			tm.day_started.connect(_on_day_started)
		if not tm.night_started.is_connected(_on_night_started):
			tm.night_started.connect(_on_night_started)

	var tree: SceneTree = get_tree()
	if tree != null:
		if not tree.node_added.is_connected(_on_tree_node_added):
			tree.node_added.connect(_on_tree_node_added)
		call_deferred("_scan_existing_buttons")

## Автоматичне підключення м'якого звуку кліку до всіх кнопок UI без дублювання коду по вікнах
func _on_tree_node_added(node: Node) -> void:
	if node is BaseButton:
		_attach_button_click(node as BaseButton)

func _scan_existing_buttons() -> void:
	var tree: SceneTree = get_tree()
	if tree == null or tree.root == null:
		return
	var stack: Array[Node] = [tree.root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back() as Node
		if cur is BaseButton:
			_attach_button_click(cur as BaseButton)
		for child: Node in cur.get_children():
			stack.append(child)

func _attach_button_click(btn: BaseButton) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	if btn.has_meta("_audio_click_bound"):
		return
	btn.set_meta("_audio_click_bound", true)
	btn.pressed.connect(_on_any_ui_button_pressed)

func _on_any_ui_button_pressed() -> void:
	play_sfx_event("ui_click")

## Повідомляє AudioManager про вхід у світ (автоматично запускає денну або нічну тему)
func enter_world_music() -> void:
	_in_world_mode = true
	var tm: TimeManager = TimeManager.get_instance()
	var is_night: bool = tm != null and tm.is_night()
	play_music_track("village_night" if is_night else "village_day", DEFAULT_MUSIC_CROSSFADE_SEC)

## Повідомляє AudioManager про перехід у головне меню
func enter_menu_music() -> void:
	_in_world_mode = false
	play_music_track("menu_theme", 1.4)

func _on_day_started(_day_num: int) -> void:
	if _in_world_mode:
		play_music_track("village_day", DEFAULT_MUSIC_CROSSFADE_SEC)

func _on_night_started(_day_num: int) -> void:
	if _in_world_mode:
		play_music_track("village_night", DEFAULT_MUSIC_CROSSFADE_SEC)

## Плавний кросфейд музичного треку (якщо файл ще не доданий у assets/audio/music/ — тихо ігнорує без помилок)
func play_music_track(track_id: String, crossfade_sec: float = DEFAULT_MUSIC_CROSSFADE_SEC) -> void:
	if track_id.is_empty() or track_id == _current_music_id:
		return

	var stream: AudioStream = _resolve_stream(MUSIC_DIR, track_id)
	if stream == null:
		_current_music_id = track_id
		return

	_ensure_music_loop(stream)
	_current_music_id = track_id

	var incoming: AudioStreamPlayer = _music_b if _active_deck_is_a else _music_a
	var outgoing: AudioStreamPlayer = _music_a if _active_deck_is_a else _music_b
	_active_deck_is_a = not _active_deck_is_a

	incoming.stream = stream
	incoming.volume_db = SILENT_DB
	incoming.play()

	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()

	var dur: float = maxf(0.1, crossfade_sec)
	_music_tween = create_tween()
	_music_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_music_tween.set_parallel(true)
	_music_tween.tween_property(incoming, "volume_db", 0.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if outgoing.playing:
		_music_tween.tween_property(outgoing, "volume_db", SILENT_DB, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_music_tween.chain().tween_callback(outgoing.stop)

## Відтворює SFX-подію через пул каналів з анти-спамом і легким розкидом висоти тону
func play_sfx_event(sfx_id: String, volume_offset_db: float = 0.0) -> void:
	if sfx_id.is_empty() or _sfx_pool.is_empty():
		return

	var profile: Dictionary = SFX_PROFILES.get(sfx_id, {}) as Dictionary
	var cooldown_sec: float = float(profile.get("cooldown", 0.04))
	var now_msec: int = Time.get_ticks_msec()
	var prev_msec: int = int(_last_played_msec.get(sfx_id, -100000))
	if float(now_msec - prev_msec) * 0.001 < cooldown_sec:
		return

	var stream: AudioStream = _resolve_stream(SFX_DIR, sfx_id)
	if stream == null:
		return

	_last_played_msec[sfx_id] = now_msec
	var player: AudioStreamPlayer = _pick_sfx_channel()
	var jitter: float = float(profile.get("pitch", 0.04))
	var base_db: float = float(profile.get("db", 0.0))

	player.stream = stream
	player.pitch_scale = randf_range(1.0 - jitter, 1.0 + jitter) if jitter > 0.0 else 1.0
	player.volume_db = base_db + volume_offset_db
	player.play()

## Скидає кеш знайдених аудіофайлів (зручно, якщо додав нові .ogg під час тестів)
func clear_audio_cache() -> void:
	_stream_cache.clear()

func _pick_sfx_channel() -> AudioStreamPlayer:
	for p: AudioStreamPlayer in _sfx_pool:
		if not p.playing:
			return p
	var recycled: AudioStreamPlayer = _sfx_pool[_sfx_pool_cursor % _sfx_pool.size()]
	_sfx_pool_cursor = (_sfx_pool_cursor + 1) % _sfx_pool.size()
	return recycled

func _resolve_stream(base_dir: String, audio_id: String) -> AudioStream:
	var cache_key: String = base_dir + audio_id
	if _stream_cache.has(cache_key):
		return _stream_cache[cache_key] as AudioStream

	for ext: String in SUPPORTED_EXTS:
		var path: String = base_dir + audio_id + ext
		if ResourceLoader.exists(path):
			var loaded: AudioStream = load(path) as AudioStream
			_stream_cache[cache_key] = loaded
			return loaded

	# Кешуємо відсутній файл як null, щоб не смикати диск при кожному кроці або ударі
	_stream_cache[cache_key] = null
	return null

func _ensure_music_loop(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
