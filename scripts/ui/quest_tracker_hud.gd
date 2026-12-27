extends Control
class_name QuestTrackerHUD

## Сигнал кліку по квесту для відкриття повного Журналу квестів [J]
signal open_journal_requested

const MAX_VISIBLE_QUESTS: int = 5
const LIST_WIDTH: float = 296.0
const SCROLL_GAP: float = 10.0
const SCROLL_BTN_SIZE: float = 46.0
const TOTAL_WIDTH: float = LIST_WIDTH + SCROLL_GAP + SCROLL_BTN_SIZE
const RIGHT_MARGIN: float = 16.0
const TOP_OFFSET: float = 82.0
const ENTRY_HEIGHT: float = 56.0
const MORE_ROW_HEIGHT: float = 22.0
const NPC_NEAR_THRESHOLD_PX: float = 190.0

const SCROLL_FRAME_PATHS: Array[String] = [
	"res://ui/sprites/icons/icon_quest_scroll_1.png",
	"res://ui/sprites/icons/icon_quest_scroll_2.png",
	"res://ui/sprites/icons/icon_quest_scroll_3.png",
	"res://ui/sprites/icons/icon_quest_scroll_4.png"
]
const ICON_QUEST_FALLBACK: String = "res://ui/sprites/icons/icon_quest_gold.png"
const FONT_BOLD_PATH: String = "res://ui/fonts/main_bold.ttf"
const FONT_REGULAR_PATH: String = "res://ui/fonts/main_regular.ttf"

var _player: Player = null
var _is_collapsed: bool = false
var _is_suppressed: bool = false

var _list_container: Control = null
var _more_btn: Button = null
var _scroll_btn: Button = null
var _scroll_icon_rect: TextureRect = null
var _scroll_ready_dot: Panel = null

var _last_progress_map: Dictionary = {}
var _last_state_map: Dictionary = {}
var _last_rendered_signature: String = ""
var _has_initial_snapshot: bool = false
var _has_any_ready_quest: bool = false
var _ready_entry_refs: Array[Dictionary] = []
var _npc_cache: Dictionary = {}
var _dir_refresh_timer: float = 0.0
var _ready_pulse_phase: float = 0.0
var _collapse_tween: Tween = null
var _scroll_anim_tween: Tween = null

static var _font_bold: Font = null
static var _font_regular: Font = null
static var _scroll_frames: Array[Texture2D] = []
static var _tex_featured_fill: GradientTexture2D = null
static var _tex_ready_fill: GradientTexture2D = null
static var _tex_gold_hline: GradientTexture2D = null

func _ready() -> void:
	name = "HUDQuestTracker"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 0.0
	offset_left = -TOTAL_WIDTH - RIGHT_MARGIN
	offset_right = -RIGHT_MARGIN
	offset_top = TOP_OFFSET
	offset_bottom = TOP_OFFSET + ENTRY_HEIGHT
	set_process(false)

	_load_assets()
	_build_layout()
	apply_localization()
	hide()

func bind_player(player: Player) -> void:
	if _player != player:
		_last_progress_map.clear()
		_last_state_map.clear()
		_last_rendered_signature = ""
		_has_initial_snapshot = false
		_npc_cache.clear()
	_player = player
	refresh_tracker(false)

## Ховає або повертає трекер, коли відкрито вікна UI (Інвентар, Діалог, Меню, Журнал тощо)
func set_suppressed(suppressed: bool) -> void:
	if _is_suppressed == suppressed:
		return
	_is_suppressed = suppressed
	_update_visibility_and_processing()

func apply_localization() -> void:
	_last_rendered_signature = ""
	refresh_tracker(false)

func _build_layout() -> void:
	# 1. Ліва область — чистий список до 5 активних квестів
	_list_container = Control.new()
	_list_container.name = "QuestListContainer"
	_list_container.position = Vector2.ZERO
	_list_container.size = Vector2(LIST_WIDTH, ENTRY_HEIGHT)
	_list_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_list_container)

	# 2. Іконка-кнопка сувою праворуч (закритий сувій = квести сховані, розкритий = показані)
	var scroll_x: float = LIST_WIDTH + SCROLL_GAP
	_scroll_btn = Button.new()
	_scroll_btn.name = "BtnQuestScroll"
	_scroll_btn.flat = true
	_scroll_btn.focus_mode = Control.FOCUS_NONE
	_scroll_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_style_transparent_button(_scroll_btn, Color(0.0, 0.0, 0.0, 0.0))
	_scroll_btn.position = Vector2(scroll_x, (ENTRY_HEIGHT - SCROLL_BTN_SIZE) * 0.5)
	_scroll_btn.custom_minimum_size = Vector2(SCROLL_BTN_SIZE, SCROLL_BTN_SIZE)
	_scroll_btn.size = Vector2(SCROLL_BTN_SIZE, SCROLL_BTN_SIZE)
	_scroll_btn.pressed.connect(_on_toggle_collapse_pressed)
	add_child(_scroll_btn)

	_scroll_icon_rect = TextureRect.new()
	_scroll_icon_rect.name = "ScrollIcon"
	_scroll_icon_rect.position = Vector2.ZERO
	_scroll_icon_rect.size = Vector2(SCROLL_BTN_SIZE, SCROLL_BTN_SIZE)
	_scroll_icon_rect.pivot_offset = Vector2(SCROLL_BTN_SIZE * 0.5, SCROLL_BTN_SIZE * 0.5)
	_scroll_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scroll_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_scroll_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_icon_rect.modulate = Color(0.98, 0.95, 0.88, 0.98)
	_scroll_btn.add_child(_scroll_icon_rect)
	_set_scroll_frame_instant(0 if _is_collapsed else 3)

	_scroll_btn.mouse_entered.connect(func() -> void:
		if _scroll_icon_rect != null:
			_scroll_icon_rect.modulate = Color(1.18, 1.12, 0.98, 1.0)
			if _scroll_anim_tween == null or not _scroll_anim_tween.is_valid():
				_scroll_icon_rect.scale = Vector2(1.06, 1.06)
	)
	_scroll_btn.mouse_exited.connect(func() -> void:
		if _scroll_icon_rect != null:
			_scroll_icon_rect.modulate = Color(0.98, 0.95, 0.88, 0.98)
			if _scroll_anim_tween == null or not _scroll_anim_tween.is_valid():
				_scroll_icon_rect.scale = Vector2.ONE
	)

	_scroll_ready_dot = UIPalette.attach_notification_dot(_scroll_btn, "ReadyQuestDot", UIPalette.GOLD_BRIGHT)
	if _scroll_ready_dot != null:
		_scroll_ready_dot.offset_left = -10.0
		_scroll_ready_dot.offset_right = -1.0
		_scroll_ready_dot.offset_top = 3.0
		_scroll_ready_dot.offset_bottom = 12.0

	# 3. Делікатний рядок "+ ще N у журналі [J]" (лише якщо активних квестів > 5)
	_more_btn = Button.new()
	_more_btn.name = "MoreQuestsBtn"
	_more_btn.flat = true
	_more_btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_more_btn.focus_mode = Control.FOCUS_NONE
	_more_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if _font_regular != null:
		_more_btn.add_theme_font_override("font", _font_regular)
	_more_btn.add_theme_font_size_override("font_size", 12)
	_more_btn.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	_more_btn.add_theme_color_override("font_hover_color", UIPalette.GOLD_BRIGHT)
	_more_btn.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
	_more_btn.add_theme_constant_override("outline_size", 3)
	_more_btn.set_meta("ignore_text_scale", true)
	_style_transparent_button(_more_btn, Color(0.85, 0.74, 0.52, 0.14))
	_more_btn.size = Vector2(LIST_WIDTH - 8.0, MORE_ROW_HEIGHT)
	_more_btn.pressed.connect(func() -> void: open_journal_requested.emit())
	_more_btn.hide()
	add_child(_more_btn)

func _set_scroll_frame_instant(frame_idx: int) -> void:
	if _scroll_icon_rect == null or _scroll_frames.is_empty():
		return
	var clamped: int = clampi(frame_idx, 0, _scroll_frames.size() - 1)
	_scroll_icon_rect.texture = _scroll_frames[clamped]

## Плавна 4-кадрова анімація розгортання (1→2→3→4) або згортання (4→3→2→1) сувою
func _play_scroll_animation(opening: bool) -> void:
	if _scroll_icon_rect == null or _scroll_frames.size() < 2:
		return
	if _scroll_anim_tween != null and _scroll_anim_tween.is_valid():
		_scroll_anim_tween.kill()

	var order: Array[int] = [0, 1, 2, 3]
	if not opening:
		order = [3, 2, 1, 0]
	var step_sec: float = 0.045
	_scroll_anim_tween = create_tween()
	for i: int in range(order.size()):
		var f_idx: int = order[i]
		if i > 0:
			_scroll_anim_tween.tween_interval(step_sec)
		_scroll_anim_tween.tween_callback(_set_scroll_frame_instant.bind(f_idx))

	# Легкий тактильний пружний поштовх іконки під час натискання
	var pop_tw: Tween = _scroll_icon_rect.create_tween()
	pop_tw.tween_property(_scroll_icon_rect, "scale", Vector2(1.10, 1.10), 0.07).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	pop_tw.tween_property(_scroll_icon_rect, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _on_toggle_collapse_pressed() -> void:
	_is_collapsed = not _is_collapsed
	if _collapse_tween != null and _collapse_tween.is_valid():
		_collapse_tween.kill()

	_play_scroll_animation(not _is_collapsed)

	if _is_collapsed:
		if _more_btn != null:
			_more_btn.hide()
		_collapse_tween = create_tween()
		_collapse_tween.set_parallel(true)
		_collapse_tween.tween_property(_list_container, "modulate:a", 0.0, 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_collapse_tween.tween_property(_list_container, "position:x", 24.0, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_collapse_tween.chain().tween_callback(func() -> void:
			if is_instance_valid(_list_container):
				_list_container.visible = false
				_list_container.position.x = 0.0
			_update_visibility_and_processing()
		)
	else:
		_last_rendered_signature = ""
		refresh_tracker(false)
		_list_container.visible = true
		_list_container.position.x = 20.0
		_list_container.modulate.a = 0.0
		_collapse_tween = create_tween()
		_collapse_tween.set_parallel(true)
		_collapse_tween.tween_property(_list_container, "modulate:a", 1.0, 0.17).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_collapse_tween.tween_property(_list_container, "position:x", 0.0, 0.17).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

## Миттєве оновлення трекера з актуальних квестів гравця
func refresh_tracker(animate_changes: bool = true) -> void:
	if _list_container == null:
		return

	if _player == null or not is_instance_valid(_player) or _player.quests == null:
		_clear_children(_list_container)
		_ready_entry_refs.clear()
		_has_any_ready_quest = false
		_last_rendered_signature = ""
		_update_visibility_and_processing()
		return

	var db: QuestDB = GameDB.quests
	if db == null:
		_update_visibility_and_processing()
		return

	var active_ids: Array[String] = _player.quests.get_active_ids()
	if active_ids.is_empty():
		_clear_children(_list_container)
		_ready_entry_refs.clear()
		_has_any_ready_quest = false
		_last_progress_map.clear()
		_last_state_map.clear()
		_last_rendered_signature = ""
		_has_initial_snapshot = true
		_update_visibility_and_processing()
		return

	# Сортування: спочатку готові до здачі (READY), потім активні в процесі (IN_PROGRESS)
	var ready_list: Array[QuestData] = []
	var progress_list: Array[QuestData] = []
	for qid: String in active_ids:
		var q: QuestData = db.get_quest(qid)
		if q == null:
			continue
		if _player.quests.get_quest_state(qid, _player) == QuestComponent.QuestState.READY:
			ready_list.append(q)
		else:
			progress_list.append(q)

	var ordered: Array[QuestData] = []
	ordered.append_array(ready_list)
	ordered.append_array(progress_list)
	_has_any_ready_quest = not ready_list.is_empty()

	if _scroll_ready_dot != null:
		_scroll_ready_dot.visible = _has_any_ready_quest and _is_collapsed

	# Кеш підпису — не перестворюємо вузли при зміні золота/XP
	var lm: LocalizationManager = LocalizationManager.get_instance()
	var loc_code: String = lm.get_language() if lm != null else "uk"
	var sig_parts: PackedStringArray = PackedStringArray([loc_code, "1" if _is_collapsed else "0"])
	for q_sig: QuestData in ordered:
		var q_st: int = int(_player.quests.get_quest_state(q_sig.id, _player))
		var q_pr: int = _player.quests.get_progress(q_sig.id, _player)
		sig_parts.append("%s:%d:%d" % [q_sig.id, q_st, q_pr])
	var next_signature: String = "|".join(sig_parts)
	if next_signature == _last_rendered_signature:
		_update_visibility_and_processing()
		return
	_last_rendered_signature = next_signature

	_clear_children(_list_container)
	_ready_entry_refs.clear()

	var new_progress_map: Dictionary = {}
	var new_state_map: Dictionary = {}

	var show_count: int = mini(MAX_VISIBLE_QUESTS, ordered.size())
	var list_h: float = ENTRY_HEIGHT

	if not _is_collapsed:
		for i: int in range(show_count):
			var q: QuestData = ordered[i]
			var st: QuestComponent.QuestState = _player.quests.get_quest_state(q.id, _player)
			var cur_qty: int = _player.quests.get_progress(q.id, _player)
			new_progress_map[q.id] = cur_qty
			new_state_map[q.id] = int(st)

			var prev_progress: int = int(_last_progress_map.get(q.id, -1))
			var prev_state: int = int(_last_state_map.get(q.id, -1))
			var is_new_quest: bool = animate_changes and _has_initial_snapshot and prev_state == -1
			var progressed: bool = animate_changes and _has_initial_snapshot and prev_progress >= 0 and cur_qty > prev_progress
			var became_ready: bool = animate_changes and _has_initial_snapshot and prev_state != int(QuestComponent.QuestState.READY) and st == QuestComponent.QuestState.READY

			var entry_ctrl: Control = _build_quest_row(
				q, st, cur_qty, (i == 0),
				is_new_quest, progressed, became_ready
			)
			entry_ctrl.position = Vector2(0.0, float(i) * ENTRY_HEIGHT)
			_list_container.add_child(entry_ctrl)
		list_h = maxf(ENTRY_HEIGHT, float(show_count) * ENTRY_HEIGHT)
	else:
		for i: int in range(show_count):
			var q_c: QuestData = ordered[i]
			new_progress_map[q_c.id] = _player.quests.get_progress(q_c.id, _player)
			new_state_map[q_c.id] = int(_player.quests.get_quest_state(q_c.id, _player))

	for i: int in range(show_count, ordered.size()):
		var q_rest: QuestData = ordered[i]
		new_progress_map[q_rest.id] = _player.quests.get_progress(q_rest.id, _player)
		new_state_map[q_rest.id] = int(_player.quests.get_quest_state(q_rest.id, _player))

	_last_progress_map = new_progress_map
	_last_state_map = new_state_map
	_has_initial_snapshot = true

	var hidden_extra: int = ordered.size() - show_count
	var total_h: float = list_h
	if not _is_collapsed:
		_list_container.visible = true
		_list_container.modulate.a = 1.0
		_list_container.size = Vector2(LIST_WIDTH, list_h)
		if hidden_extra > 0 and _more_btn != null:
			_more_btn.text = LocalizationManager.tf("QST_TRACKER_MORE_FMT", [hidden_extra], "+ ще %d у журналі [J]")
			_more_btn.position = Vector2(0.0, list_h + 2.0)
			_more_btn.show()
			total_h = list_h + 2.0 + MORE_ROW_HEIGHT
		elif _more_btn != null:
			_more_btn.hide()
	else:
		_list_container.visible = false
		if _more_btn != null:
			_more_btn.hide()
		total_h = ENTRY_HEIGHT

	offset_left = -TOTAL_WIDTH - RIGHT_MARGIN
	offset_right = -RIGHT_MARGIN
	offset_top = TOP_OFFSET
	offset_bottom = TOP_OFFSET + total_h
	size = Vector2(TOTAL_WIDTH, total_h)

	if _scroll_anim_tween == null or not _scroll_anim_tween.is_valid():
		_set_scroll_frame_instant(0 if _is_collapsed else 3)
	_update_visibility_and_processing()

func _build_quest_row(
	q: QuestData,
	st: QuestComponent.QuestState,
	cur_qty: int,
	is_first: bool,
	is_new_quest: bool,
	progressed: bool,
	became_ready: bool
) -> Control:
	var is_ready: bool = (st == QuestComponent.QuestState.READY)

	var btn: Button = Button.new()
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.tooltip_text = ""
	_style_transparent_button(btn, Color(0.0, 0.0, 0.0, 0.0))
	btn.custom_minimum_size = Vector2(LIST_WIDTH, ENTRY_HEIGHT)
	btn.size = Vector2(LIST_WIDTH, ENTRY_HEIGHT)
	btn.pressed.connect(func() -> void: open_journal_requested.emit())

	# 1. Делікатна градієнтна підкладка (розчиняється ліворуч) — однаково для всіх карток
	var bg_rect: TextureRect = TextureRect.new()
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_SCALE
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_rect.texture = _get_ready_fill_tex() if is_ready else _get_featured_fill_tex()
	btn.add_child(bg_rect)

	# 2. Ювелірна 1px антично-золота рамка, що плавно тане вліво — на кожному квесті
	var frame_layer: Control = Control.new()
	frame_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(frame_layer)

	var line_tint: Color = Color(1.12, 1.04, 0.84, 1.0) if is_ready else Color(1.0, 0.96, 0.88, 0.92)
	var top_line: TextureRect = TextureRect.new()
	top_line.position = Vector2(0.0, 0.0)
	top_line.size = Vector2(LIST_WIDTH, 1.0)
	top_line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top_line.stretch_mode = TextureRect.STRETCH_SCALE
	top_line.texture = _get_gold_hline_tex()
	top_line.modulate = line_tint
	top_line.visible = is_first
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame_layer.add_child(top_line)

	var bot_line: TextureRect = TextureRect.new()
	bot_line.position = Vector2(0.0, ENTRY_HEIGHT - 1.0)
	bot_line.size = Vector2(LIST_WIDTH, 1.0)
	bot_line.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bot_line.stretch_mode = TextureRect.STRETCH_SCALE
	bot_line.texture = _get_gold_hline_tex()
	bot_line.modulate = line_tint
	bot_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame_layer.add_child(bot_line)

	var right_line: ColorRect = ColorRect.new()
	right_line.position = Vector2(LIST_WIDTH - (2.0 if is_ready else 1.0), 0.0)
	right_line.size = Vector2(2.0 if is_ready else 1.0, ENTRY_HEIGHT)
	right_line.color = Color(0.95, 0.84, 0.56, 0.96) if is_ready else Color(0.79, 0.70, 0.52, 0.88)
	right_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame_layer.add_child(right_line)

	# М'яка підсвітка рамки та фону при наведенні курсора
	btn.mouse_entered.connect(func() -> void:
		bg_rect.modulate = Color(1.20, 1.15, 1.06, 1.0)
		frame_layer.modulate = Color(1.22, 1.16, 1.04, 1.0)
		top_line.visible = true
	)
	btn.mouse_exited.connect(func() -> void:
		bg_rect.modulate = Color.WHITE
		frame_layer.modulate = Color.WHITE
		top_line.visible = is_first
	)

	# 3. Заголовок квесту (Alegreya Bold 17 px)
	var title_lbl: Label = Label.new()
	title_lbl.text = q.title
	title_lbl.position = Vector2(14.0, 6.0)
	title_lbl.size = Vector2(LIST_WIDTH - 24.0, 24.0)
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.clip_text = true
	title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font_bold != null:
		title_lbl.add_theme_font_override("font", _font_bold)
	title_lbl.add_theme_font_size_override("font_size", 17)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.68, 1.0) if is_ready else Color(0.96, 0.94, 0.89, 1.0))
	title_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.035, 0.03, 0.95))
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.80))
	title_lbl.add_theme_constant_override("outline_size", 3)
	title_lbl.add_theme_constant_override("shadow_offset_x", 1)
	title_lbl.add_theme_constant_override("shadow_offset_y", 2)
	title_lbl.set_meta("ignore_text_scale", true)
	btn.add_child(title_lbl)

	# 4. Нижній рядок: для READY — збільшений блискучий ромбик ✦ + золотий текст здачі + стрілка; для ACTIVE — ціль + лічильник
	var obj_lbl: Label = Label.new()
	obj_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	obj_lbl.clip_text = true
	obj_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	obj_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font_regular != null:
		obj_lbl.add_theme_font_override("font", _font_regular)
	obj_lbl.add_theme_font_size_override("font_size", 14)
	obj_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.035, 0.03, 0.94))
	obj_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.78))
	obj_lbl.add_theme_constant_override("outline_size", 3)
	obj_lbl.add_theme_constant_override("shadow_offset_x", 1)
	obj_lbl.add_theme_constant_override("shadow_offset_y", 1)
	obj_lbl.set_meta("ignore_text_scale", true)
	btn.add_child(obj_lbl)

	var right_lbl: Label = Label.new()
	right_lbl.position = Vector2(LIST_WIDTH - 70.0, 31.0)
	right_lbl.size = Vector2(58.0, 20.0)
	right_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	right_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font_bold != null:
		right_lbl.add_theme_font_override("font", _font_bold)
	right_lbl.add_theme_font_size_override("font_size", 14)
	right_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.72, 1.0))
	right_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.035, 0.03, 0.95))
	right_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.78))
	right_lbl.add_theme_constant_override("outline_size", 3)
	right_lbl.add_theme_constant_override("shadow_offset_x", 1)
	right_lbl.add_theme_constant_override("shadow_offset_y", 1)
	right_lbl.set_meta("ignore_text_scale", true)
	btn.add_child(right_lbl)

	if is_ready:
		# Збільшений ювелірний ромбик ✦ із м'якою анімацією золотого блиску
		var diamond_lbl: Label = Label.new()
		diamond_lbl.text = "✦"
		diamond_lbl.position = Vector2(12.0, 29.0)
		diamond_lbl.size = Vector2(22.0, 24.0)
		diamond_lbl.pivot_offset = Vector2(11.0, 12.0)
		diamond_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		diamond_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		diamond_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		diamond_lbl.add_theme_font_size_override("font_size", 19)
		diamond_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.58, 1.0))
		diamond_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.02, 0.96))
		diamond_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.80))
		diamond_lbl.add_theme_constant_override("outline_size", 3)
		diamond_lbl.add_theme_constant_override("shadow_offset_y", 1)
		diamond_lbl.set_meta("ignore_text_scale", true)
		btn.add_child(diamond_lbl)

		var ready_parts: Dictionary = _format_ready_turnin_parts(q.turnin_npc_id)
		obj_lbl.position = Vector2(35.0, 31.0)
		obj_lbl.size = Vector2(LIST_WIDTH - 96.0, 20.0)
		obj_lbl.text = str(ready_parts["text"])
		obj_lbl.add_theme_color_override("font_color", Color(0.88, 0.78, 0.58, 0.98))
		right_lbl.text = str(ready_parts["arrow"])
		right_lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.66, 1.0))
		right_lbl.add_theme_font_size_override("font_size", 16)
		_ready_entry_refs.append({
			"npc_id": q.turnin_npc_id,
			"label": obj_lbl,
			"arrow": right_lbl,
			"edge": right_line,
			"diamond": diamond_lbl,
			"phase_offset": float(_ready_entry_refs.size()) * 1.1
		})
	else:
		obj_lbl.position = Vector2(14.0, 31.0)
		obj_lbl.size = Vector2(LIST_WIDTH - 88.0, 20.0)
		var full_obj: String = QuestComponent.format_objective_text(q, cur_qty)
		var colon_pos: int = full_obj.rfind(":")
		if q.objective_type != QuestData.ObjectiveType.TALK and colon_pos > 0:
			obj_lbl.text = full_obj.substr(0, colon_pos).strip_edges()
			right_lbl.text = "%d / %d" % [mini(cur_qty, q.target_qty), q.target_qty]
		else:
			obj_lbl.size.x = LIST_WIDTH - 24.0
			obj_lbl.text = full_obj
			right_lbl.text = ""
		obj_lbl.add_theme_color_override("font_color", Color(0.89, 0.85, 0.77, 0.96))

	# Миттєва поява + короткий благородний відблиск при новому квесті або прогресі
	if is_new_quest or became_ready or progressed:
		btn.modulate = Color(1.28, 1.20, 0.96, 1.0)
		var pulse_tw: Tween = btn.create_tween()
		pulse_tw.tween_property(btn, "modulate", Color.WHITE, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	return btn

## Формує текст здачі готового квесту (без ромбика — ромбик рендериться окремо з блиском) та стрілку ← / → / ●
func _format_ready_turnin_parts(npc_id: String) -> Dictionary:
	var npc_display: String = npc_id
	if GameDB.npcs != null:
		var nd: NpcData = GameDB.npcs.get_npc(npc_id)
		if nd != null:
			npc_display = LocalizationManager.npc_name(nd.id, nd.npc_name)

	var base_turnin: String = LocalizationManager.tf("QST_TURNIN_TO_FMT", [npc_display], "Здати: %s")
	var npc_node: NpcBase = _find_npc_by_id(npc_id)
	if npc_node == null or _player == null or not is_instance_valid(_player):
		return {"text": base_turnin, "arrow": "✦"}

	var dx: float = npc_node.global_position.x - _player.global_position.x
	if absf(dx) <= NPC_NEAR_THRESHOLD_PX:
		return {
			"text": LocalizationManager.tf("QST_TRACKER_NEAR_FMT", [npc_display], "Поруч: %s"),
			"arrow": "●"
		}
	if dx < 0.0:
		return {"text": base_turnin, "arrow": "←"}
	return {"text": base_turnin, "arrow": "→"}

func _find_npc_by_id(npc_id: String) -> NpcBase:
	if npc_id.is_empty():
		return null
	if _npc_cache.has(npc_id):
		var cached: Variant = _npc_cache[npc_id]
		if cached is NpcBase and is_instance_valid(cached as NpcBase):
			return cached as NpcBase
		_npc_cache.erase(npc_id)
	if get_tree() == null:
		return null
	for node: Node in get_tree().get_nodes_in_group("NPC"):
		if node is NpcBase and is_instance_valid(node):
			var n: NpcBase = node as NpcBase
			if n.npc_id == npc_id:
				_npc_cache[npc_id] = n
				return n
	return null

func _process(delta: float) -> void:
	if not visible or _is_collapsed or _ready_entry_refs.is_empty():
		set_process(false)
		return

	# Ювелірна анімація золотого блиску на ромбику ✦ + м'яке дихання правого ребра та компаса
	_ready_pulse_phase += delta * 2.6
	for ref_d: Dictionary in _ready_entry_refs:
		var phase: float = _ready_pulse_phase + float(ref_d.get("phase_offset", 0.0))
		var wave: float = 0.5 + 0.5 * sin(phase)
		# Гостріший пік блиску (pow(wave, 2.2)) — імітує живий відблиск на золотій грані
		var glint: float = pow(wave, 2.2)

		var d_lbl: Label = ref_d.get("diamond", null) as Label
		if d_lbl != null and is_instance_valid(d_lbl):
			var sc: float = lerpf(0.95, 1.13, glint)
			d_lbl.scale = Vector2(sc, sc)
			d_lbl.modulate = Color(
				lerpf(0.92, 1.48, glint),
				lerpf(0.86, 1.38, glint),
				lerpf(0.74, 1.08, glint),
				lerpf(0.86, 1.0, wave)
			)

		var a_lbl: Label = ref_d.get("arrow", null) as Label
		if a_lbl != null and is_instance_valid(a_lbl):
			a_lbl.modulate.a = lerpf(0.76, 1.0, wave)

		var edge_rect: ColorRect = ref_d.get("edge", null) as ColorRect
		if edge_rect != null and is_instance_valid(edge_rect):
			edge_rect.color.a = lerpf(0.68, 1.0, wave)

	_dir_refresh_timer += delta
	if _dir_refresh_timer >= 0.08:
		_dir_refresh_timer = 0.0
		for ref_d: Dictionary in _ready_entry_refs:
			var o_lbl: Label = ref_d.get("label", null) as Label
			var a_lbl: Label = ref_d.get("arrow", null) as Label
			if o_lbl != null and is_instance_valid(o_lbl) and a_lbl != null and is_instance_valid(a_lbl):
				var parts: Dictionary = _format_ready_turnin_parts(str(ref_d.get("npc_id", "")))
				o_lbl.text = str(parts["text"])
				a_lbl.text = str(parts["arrow"])

func _update_visibility_and_processing() -> void:
	var has_active: bool = (
		_player != null
		and is_instance_valid(_player)
		and _player.quests != null
		and not _player.quests.get_active_ids().is_empty()
	)
	var settings: GameSettings = GameSettings.get_instance()
	var hide_all: bool = settings != null and settings.hud_hidden
	var should_show: bool = has_active and not _is_suppressed and not hide_all
	visible = should_show
	if _scroll_ready_dot != null:
		_scroll_ready_dot.visible = should_show and _is_collapsed and _has_any_ready_quest
	set_process(should_show and not _is_collapsed and not _ready_entry_refs.is_empty())

func _clear_children(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()

static func _load_assets() -> void:
	if _font_bold == null and ResourceLoader.exists(FONT_BOLD_PATH):
		_font_bold = load(FONT_BOLD_PATH) as Font
	if _font_regular == null and ResourceLoader.exists(FONT_REGULAR_PATH):
		_font_regular = load(FONT_REGULAR_PATH) as Font
	if _scroll_frames.is_empty():
		for p: String in SCROLL_FRAME_PATHS:
			if ResourceLoader.exists(p):
				var tex: Texture2D = load(p) as Texture2D
				if tex != null:
					_scroll_frames.append(tex)
		if _scroll_frames.is_empty() and ResourceLoader.exists(ICON_QUEST_FALLBACK):
			var fb: Texture2D = load(ICON_QUEST_FALLBACK) as Texture2D
			if fb != null:
				_scroll_frames.append(fb)

static func _style_transparent_button(btn: Button, hover_bg: Color) -> void:
	btn.flat = true
	var empty_st: StyleBoxEmpty = StyleBoxEmpty.new()
	empty_st.set_content_margin_all(0.0)
	btn.add_theme_stylebox_override("normal", empty_st)
	btn.add_theme_stylebox_override("focus", empty_st)
	btn.add_theme_stylebox_override("disabled", empty_st)
	if hover_bg.a > 0.001:
		var hov_st: StyleBoxFlat = StyleBoxFlat.new()
		hov_st.bg_color = hover_bg
		hov_st.set_corner_radius_all(4)
		hov_st.set_content_margin_all(0.0)
		btn.add_theme_stylebox_override("hover", hov_st)
		var press_st: StyleBoxFlat = StyleBoxFlat.new()
		press_st.bg_color = Color(hover_bg.r, hover_bg.g, hover_bg.b, minf(1.0, hover_bg.a * 1.5))
		press_st.set_corner_radius_all(4)
		press_st.set_content_margin_all(0.0)
		btn.add_theme_stylebox_override("pressed", press_st)
		btn.add_theme_stylebox_override("hover_pressed", press_st)
	else:
		btn.add_theme_stylebox_override("hover", empty_st)
		btn.add_theme_stylebox_override("pressed", empty_st)
		btn.add_theme_stylebox_override("hover_pressed", empty_st)

## Градієнт підкладки верхнього (виділеного) квесту — тепла оливково-тушева вуаль, що тане вліво
static func _get_featured_fill_tex() -> GradientTexture2D:
	if _tex_featured_fill != null:
		return _tex_featured_fill
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.14, 0.55, 1.0])
	grad.colors = PackedColorArray([
		Color(0.16, 0.14, 0.10, 0.0),
		Color(0.16, 0.14, 0.10, 0.34),
		Color(0.18, 0.16, 0.11, 0.52),
		Color(0.20, 0.17, 0.12, 0.62)
	])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.0, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 4
	_tex_featured_fill = tex
	return _tex_featured_fill

## Градієнт підкладки готового до здачі квесту — теплий бронзово-золотий відлив
static func _get_ready_fill_tex() -> GradientTexture2D:
	if _tex_ready_fill != null:
		return _tex_ready_fill
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.14, 0.55, 1.0])
	grad.colors = PackedColorArray([
		Color(0.22, 0.18, 0.10, 0.0),
		Color(0.22, 0.18, 0.10, 0.36),
		Color(0.26, 0.21, 0.11, 0.54),
		Color(0.30, 0.24, 0.12, 0.66)
	])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.0, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 4
	_tex_ready_fill = tex
	return _tex_ready_fill

## 1px тонка антично-золота лінія, що плавно тане зліва направо (рамка карток)
static func _get_gold_hline_tex() -> GradientTexture2D:
	if _tex_gold_hline != null:
		return _tex_gold_hline
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.14, 0.60, 1.0])
	grad.colors = PackedColorArray([
		Color(0.84, 0.74, 0.54, 0.0),
		Color(0.84, 0.74, 0.54, 0.45),
		Color(0.84, 0.74, 0.54, 0.80),
		Color(0.88, 0.78, 0.58, 0.94)
	])
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.0, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 2
	_tex_gold_hline = tex
	return _tex_gold_hline
