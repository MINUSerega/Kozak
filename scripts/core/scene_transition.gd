extends CanvasLayer
class_name SceneTransition

## Адаптивний ААА-перехід між сценами з фоновим завантаженням (ResourceLoader.load_threaded_request).
## - Якщо сцена вантажиться швидко (< 0.35 с) — показує лише м'який кінематографічний fade-перехід без зайвих затримок.
## - Якщо сцена вантажиться довше (>= 0.35 с, 4K-локації / мобільні) — плавно проявляє Ink-Wash екран завантаження з реальним прогресом і підказкою.

const FADE_OUT_SEC: float = 0.22
const FADE_IN_SEC: float = 0.32
const LOADING_UI_DELAY_SEC: float = 0.35
const LOADING_TIP_COUNT: int = 8

enum Phase {
	IDLE,
	FADING_OUT,
	LOADING,
	SETTLING_FRAME,
	FADING_IN
}

static var _instance: SceneTransition = null

var _phase: Phase = Phase.IDLE
var _target_scene_path: String = ""
var _phase_elapsed: float = 0.0
var _total_load_elapsed: float = 0.0
var _loading_ui_shown: bool = false
var _display_progress: float = 0.0
var _threaded_started: bool = false
var _settle_frames_left: int = 0
var _last_tip_index: int = -1

var _root: Control = null
var _fade_rect: ColorRect = null
var _loading_box: Control = null
var _loading_title: Label = null
var _loading_percent: Label = null
var _loading_bar_fill: ColorRect = null
var _loading_bar_track: Panel = null
var _tip_label: Label = null
var _emblem_rect: ColorRect = null

static func get_instance() -> SceneTransition:
	return _instance

## Глобальний безпечний перехід на будь-яку сцену (із захистом від подвійного кліку)
static func transition_to(scene_path: String) -> void:
	if _instance != null and is_instance_valid(_instance):
		_instance.change_scene(scene_path)
	else:
		var tree: SceneTree = Engine.get_main_loop() as SceneTree
		if tree != null:
			tree.paused = false
			tree.change_scene_to_file(scene_path)

## Перевіряє, чи зараз триває перехід між сценами
static func is_busy() -> bool:
	return _instance != null and is_instance_valid(_instance) and _instance._phase != Phase.IDLE

func _ready() -> void:
	_instance = self
	name = "SceneTransition"
	layer = 115
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false
	set_process(false)

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "TransitionRoot"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# Глибокий теплий ink-чорний фон переходу
	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeRect"
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.032, 0.028, 0.024, 1.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_fade_rect)

	# Контейнер екрана завантаження (проявляється автоматично, лише якщо завантаження триває > 0.35 с)
	_loading_box = Control.new()
	_loading_box.name = "LoadingContent"
	_loading_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_loading_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_box.modulate.a = 0.0
	_loading_box.visible = false
	_root.add_child(_loading_box)

	# Нижня інформаційна панель із підказкою та тонкою золотою лінією прогресу
	var bottom_panel: VBoxContainer = VBoxContainer.new()
	bottom_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_panel.offset_left = 120.0
	bottom_panel.offset_right = -120.0
	bottom_panel.offset_top = -148.0
	bottom_panel.offset_bottom = -42.0
	bottom_panel.alignment = BoxContainer.ALIGNMENT_END
	bottom_panel.add_theme_constant_override("separation", 10)
	bottom_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_box.add_child(bottom_panel)

	_tip_label = Label.new()
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_label.add_theme_font_size_override("font_size", 16)
	_tip_label.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	_tip_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.02, 0.95))
	_tip_label.add_theme_constant_override("outline_size", 3)
	_tip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_panel.add_child(_tip_label)

	var header_row: HBoxContainer = HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 10)
	header_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_panel.add_child(header_row)

	_loading_title = Label.new()
	_loading_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bold_f: Font = UIPalette.get_bold_font()
	if bold_f != null:
		_loading_title.add_theme_font_override("font", bold_f)
	_loading_title.add_theme_font_size_override("font_size", 15)
	_loading_title.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	_loading_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(_loading_title)

	_loading_percent = Label.new()
	_loading_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if bold_f != null:
		_loading_percent.add_theme_font_override("font", bold_f)
	_loading_percent.add_theme_font_size_override("font_size", 15)
	_loading_percent.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	_loading_percent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(_loading_percent)

	# Тонка елегантна ААА-шкала завантаження (6 px, темна бронза + золоте заповнення)
	_loading_bar_track = Panel.new()
	_loading_bar_track.custom_minimum_size = Vector2(0.0, 6.0)
	_loading_bar_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track_st: StyleBoxFlat = StyleBoxFlat.new()
	track_st.bg_color = Color(0.14, 0.12, 0.10, 0.92)
	track_st.border_color = Color(0.45, 0.36, 0.22, 0.65)
	track_st.set_border_width_all(1)
	track_st.set_corner_radius_all(3)
	_loading_bar_track.add_theme_stylebox_override("panel", track_st)
	bottom_panel.add_child(_loading_bar_track)

	_loading_bar_fill = ColorRect.new()
	_loading_bar_fill.color = UIPalette.GOLD_BRIGHT
	_loading_bar_fill.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_loading_bar_fill.offset_left = 1.0
	_loading_bar_fill.offset_top = 1.0
	_loading_bar_fill.offset_bottom = -1.0
	_loading_bar_fill.offset_right = 1.0
	_loading_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_bar_track.add_child(_loading_bar_fill)

	# Мінімалістичний обертовий золотий ромб-індикатор у правому нижньому куті
	_emblem_rect = ColorRect.new()
	_emblem_rect.color = UIPalette.GOLD_BRIGHT
	_emblem_rect.custom_minimum_size = Vector2(14.0, 14.0)
	_emblem_rect.size = Vector2(14.0, 14.0)
	_emblem_rect.pivot_offset = Vector2(7.0, 7.0)
	_emblem_rect.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_emblem_rect.offset_left = -56.0
	_emblem_rect.offset_right = -42.0
	_emblem_rect.offset_top = -56.0
	_emblem_rect.offset_bottom = -42.0
	_emblem_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_box.add_child(_emblem_rect)

## М'яке розкриття екрана при найпершому вході в Головне меню
func play_initial_fade_in(duration: float = 0.38) -> void:
	if _phase != Phase.IDLE:
		return
	visible = true
	_root.modulate.a = 1.0
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_box.visible = false
	_phase = Phase.FADING_IN
	_phase_elapsed = 0.0
	# Підлаштовуємо тривалість через зміщення _phase_elapsed, якщо відрізняється від FADE_IN_SEC
	if duration > 0.05 and not is_equal_approx(duration, FADE_IN_SEC):
		_phase_elapsed = maxf(0.0, FADE_IN_SEC - duration)
	set_process(true)

## Запускає плавний асинхронний перехід на іншу сцену
func change_scene(scene_path: String) -> void:
	if scene_path.is_empty():
		return
	if _phase != Phase.IDLE:
		return

	_target_scene_path = scene_path
	_phase = Phase.FADING_OUT
	_phase_elapsed = 0.0
	_total_load_elapsed = 0.0
	_loading_ui_shown = false
	_display_progress = 0.0
	_threaded_started = false
	_settle_frames_left = 0

	_prepare_loading_texts()
	_loading_box.visible = false
	_loading_box.modulate.a = 0.0
	_root.modulate.a = 0.0
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	visible = true
	set_process(true)

	# Одразу запускаємо фонове завантаження сцени паралельно з fade-to-black
	var err: Error = ResourceLoader.load_threaded_request(_target_scene_path, "PackedScene")
	_threaded_started = (err == OK)

func _prepare_loading_texts() -> void:
	if _loading_title != null:
		_loading_title.text = LocalizationManager.t("LOAD_TITLE", "ЗАВАНТАЖЕННЯ...").to_upper()
	if _loading_percent != null:
		_loading_percent.text = "0%"
	if _tip_label != null:
		var idx: int = randi() % LOADING_TIP_COUNT
		if idx == _last_tip_index:
			idx = (idx + 1) % LOADING_TIP_COUNT
		_last_tip_index = idx
		_tip_label.text = LocalizationManager.t("LOAD_TIP_%d" % idx, "")

func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)

	match _phase:
		Phase.FADING_OUT:
			_phase_elapsed += dt
			_total_load_elapsed += dt
			var t: float = clampf(_phase_elapsed / FADE_OUT_SEC, 0.0, 1.0)
			_root.modulate.a = t * t * (3.0 - 2.0 * t)
			if t >= 1.0:
				_root.modulate.a = 1.0
				_phase = Phase.LOADING
				_phase_elapsed = 0.0
				_poll_threaded_load(dt)

		Phase.LOADING:
			_total_load_elapsed += dt
			if not _loading_ui_shown and _total_load_elapsed >= LOADING_UI_DELAY_SEC:
				_loading_ui_shown = true
				_loading_box.visible = true
				_loading_box.modulate.a = 0.0
			if _loading_ui_shown:
				_loading_box.modulate.a = minf(1.0, _loading_box.modulate.a + dt * 4.2)
				if _emblem_rect != null:
					_emblem_rect.rotation += dt * 2.6
			_poll_threaded_load(dt)

		Phase.SETTLING_FRAME:
			# Чекаємо 1 кадр після зміни сцени, щоб WorldManager і Camera2D повністю вирівнялися до розкриття
			_settle_frames_left -= 1
			if _settle_frames_left <= 0:
				_loading_box.visible = false
				_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_phase = Phase.FADING_IN
				_phase_elapsed = 0.0

		Phase.FADING_IN:
			_phase_elapsed += dt
			var t2: float = clampf(_phase_elapsed / FADE_IN_SEC, 0.0, 1.0)
			_root.modulate.a = 1.0 - (t2 * t2 * (3.0 - 2.0 * t2))
			if t2 >= 1.0:
				_root.modulate.a = 0.0
				visible = false
				_phase = Phase.IDLE
				set_process(false)

		_:
			set_process(false)

func _poll_threaded_load(dt: float) -> void:
	if not _threaded_started:
		_commit_fallback_scene_change()
		return

	var progress_arr: Array = []
	var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(_target_scene_path, progress_arr)
	var target_prog: float = float(progress_arr[0]) if not progress_arr.is_empty() else 0.0

	match status:
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_display_progress = lerpf(_display_progress, clampf(target_prog, 0.0, 0.98), minf(1.0, dt * 8.0))
			_update_progress_visuals(_display_progress)

		ResourceLoader.THREAD_LOAD_LOADED:
			_update_progress_visuals(1.0)
			var packed: PackedScene = ResourceLoader.load_threaded_get(_target_scene_path) as PackedScene
			if packed != null:
				var tree: SceneTree = get_tree()
				if tree != null:
					tree.paused = false
					var err: Error = tree.change_scene_to_packed(packed)
					if err != OK:
						tree.change_scene_to_file(_target_scene_path)
				_phase = Phase.SETTLING_FRAME
				_settle_frames_left = 2
			else:
				_commit_fallback_scene_change()

		_:
			_commit_fallback_scene_change()

func _commit_fallback_scene_change() -> void:
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.paused = false
		tree.change_scene_to_file(_target_scene_path)
	_phase = Phase.SETTLING_FRAME
	_settle_frames_left = 2

func _update_progress_visuals(ratio: float) -> void:
	var clamped: float = clampf(ratio, 0.0, 1.0)
	if _loading_percent != null:
		_loading_percent.text = "%d%%" % int(roundf(clamped * 100.0))
	if _loading_bar_track != null and _loading_bar_fill != null:
		var max_w: float = maxf(0.0, _loading_bar_track.size.x - 2.0)
		_loading_bar_fill.offset_right = 1.0 + max_w * clamped
