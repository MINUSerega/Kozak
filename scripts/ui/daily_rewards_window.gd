extends Control
class_name DailyRewardsWindow

signal closed

const SCENE_PATH: String = "res://ui/daily_rewards_window.tscn"
const ICON_GOLD: String = "res://ui/sprites/icons/icon_coin_gold.png"
const ICON_PREMIUM: String = "res://ui/sprites/icons/icon_gem_gold.png"
const ICON_LOCK: String = "res://ui/sprites/icons/icon_lock.svg"
const DAY_COLUMN_WIDTH: float = 112.0

var _player: Player = null
var _cycle_caption_label: Label = null
var _cycle_number_label: Label = null
var _title_label: Label = null
var _progress_text_label: Label = null
var _countdown_label: Label = null
var _cycle_progress_bar: ProgressBar = null
var _clock_warn_label: Label = null
var _track_scroll: ScrollContainer = null
var _track_row: HBoxContainer = null
var _btn_scroll_left: Button = null
var _btn_scroll_right: Button = null
var _final_banner_vbox: VBoxContainer = null
var _note_line_1: Label = null
var _note_line_2: Label = null
var _note_line_3: Label = null
var _btn_claim_all: Button = null
var _btn_corner_close: Button = null

var _icon_gold_tex: Texture2D = null
var _icon_prem_tex: Texture2D = null
var _icon_lock_tex: Texture2D = null
var _countdown_timer: float = 0.0

static func instantiate_scene() -> DailyRewardsWindow:
	if ResourceLoader.exists(SCENE_PATH):
		var packed: PackedScene = load(SCENE_PATH) as PackedScene
		if packed != null:
			return packed.instantiate() as DailyRewardsWindow
	return DailyRewardsWindow.new()

func _ready() -> void:
	name = "DailyRewardsWindow"
	if ResourceLoader.exists(ICON_GOLD):
		_icon_gold_tex = load(ICON_GOLD) as Texture2D
	if ResourceLoader.exists(ICON_PREMIUM):
		_icon_prem_tex = load(ICON_PREMIUM) as Texture2D
	if ResourceLoader.exists(ICON_LOCK):
		_icon_lock_tex = load(ICON_LOCK) as Texture2D

	_bind_scene_nodes()
	apply_localization()
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)
	hide()

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _process(delta: float) -> void:
	if not visible or _player == null or not is_instance_valid(_player) or _player.daily_rewards == null:
		return
	_countdown_timer += delta
	if _countdown_timer >= 1.0:
		_countdown_timer = 0.0
		_update_countdown_label()

func _bind_scene_nodes() -> void:
	_cycle_caption_label = get_node_or_null("%CycleCaptionLabel") as Label
	_cycle_number_label = get_node_or_null("%CycleNumberLabel") as Label
	_title_label = get_node_or_null("%TitleLabel") as Label
	_progress_text_label = get_node_or_null("%ProgressTextLabel") as Label
	_countdown_label = get_node_or_null("%CountdownLabel") as Label
	_cycle_progress_bar = get_node_or_null("%CycleProgressBar") as ProgressBar
	_clock_warn_label = get_node_or_null("%ClockWarnLabel") as Label
	_track_scroll = get_node_or_null("%TrackScroll") as ScrollContainer
	_track_row = get_node_or_null("%TrackRow") as HBoxContainer
	_btn_scroll_left = get_node_or_null("%BtnScrollLeft") as Button
	_btn_scroll_right = get_node_or_null("%BtnScrollRight") as Button
	_final_banner_vbox = get_node_or_null("%FinalBannerVBox") as VBoxContainer
	_note_line_1 = get_node_or_null("%NoteLine1") as Label
	_note_line_2 = get_node_or_null("%NoteLine2") as Label
	_note_line_3 = get_node_or_null("%NoteLine3") as Label
	_btn_claim_all = get_node_or_null("%BtnClaimAll") as Button
	_btn_corner_close = get_node_or_null("%BtnCornerClose") as Button

	if _btn_corner_close != null and not _btn_corner_close.pressed.is_connected(close_daily):
		_btn_corner_close.pressed.connect(close_daily)
	if _btn_claim_all != null and not _btn_claim_all.pressed.is_connected(_on_claim_all_pressed):
		_btn_claim_all.pressed.connect(_on_claim_all_pressed)
	if _btn_scroll_left != null and not _btn_scroll_left.pressed.is_connected(_on_scroll_left):
		_btn_scroll_left.pressed.connect(_on_scroll_left)
	if _btn_scroll_right != null and not _btn_scroll_right.pressed.is_connected(_on_scroll_right):
		_btn_scroll_right.pressed.connect(_on_scroll_right)
	if _track_scroll != null and not _track_scroll.gui_input.is_connected(_on_track_gui_input):
		_track_scroll.gui_input.connect(_on_track_gui_input)

func _on_language_changed(_locale: String) -> void:
	apply_localization()
	if visible:
		refresh_all()

func apply_localization() -> void:
	if _cycle_caption_label != null:
		_cycle_caption_label.text = LocalizationManager.t("DAILY_CYCLE_CAPTION")
	if _title_label != null:
		_title_label.text = LocalizationManager.t("DAILY_WINDOW_TITLE")
	if _note_line_1 != null:
		_note_line_1.text = LocalizationManager.t("DAILY_NOTE_1")
	if _note_line_2 != null:
		_note_line_2.text = LocalizationManager.t("DAILY_NOTE_2")
	if _note_line_3 != null:
		_note_line_3.text = LocalizationManager.t("DAILY_NOTE_3")
	if _btn_corner_close != null:
		_btn_corner_close.tooltip_text = LocalizationManager.t("UI_CLOSE")

func open_daily(player: Player) -> void:
	if player == null or not is_instance_valid(player):
		return
	_player = player
	if _player.daily_rewards != null:
		_player.daily_rewards.check_daily_unlock()
	apply_localization()
	refresh_all()
	show()
	UIPalette.animate_window_open(self)
	call_deferred("_scroll_to_active_day")

func close_daily() -> void:
	hide()
	closed.emit()

func refresh_all() -> void:
	if _player == null or not is_instance_valid(_player) or _player.daily_rewards == null:
		return
	var dr: DailyRewardComponent = _player.daily_rewards
	var db: DailyRewardDB = GameDB.daily_rewards
	if db == null:
		return

	if _cycle_number_label != null:
		_cycle_number_label.text = str(dr.cycle_number)
	if _progress_text_label != null:
		_progress_text_label.text = LocalizationManager.tf("DAILY_PROGRESS_FMT", [
			dr.unlocked_days, DailyRewardComponent.CYCLE_LENGTH,
			dr.claimed_days.size(), DailyRewardComponent.CYCLE_LENGTH
		])
	if _cycle_progress_bar != null:
		_cycle_progress_bar.max_value = float(DailyRewardComponent.CYCLE_LENGTH)
		_cycle_progress_bar.value = float(dr.unlocked_days)

	_update_countdown_label()

	if _clock_warn_label != null:
		if dr.clock_tamper_detected:
			_clock_warn_label.visible = true
			if dr.clock_tamper_reason == "drift":
				_clock_warn_label.text = LocalizationManager.t("DAILY_CLOCK_WARN_DRIFT")
			else:
				_clock_warn_label.text = LocalizationManager.t("DAILY_CLOCK_WARN_ROLLBACK")
		else:
			_clock_warn_label.visible = false

	# Будуємо горизонтальну стрічку днів 1..29
	_clear_children(_track_row)
	for day_num: int in range(1, DailyRewardComponent.CYCLE_LENGTH):
		var rew: DailyRewardData = db.get_reward(day_num)
		if rew != null:
			_track_row.add_child(_build_day_column(rew, dr))

	# Будуємо закріплену праву фінальну картку Дня 30
	_build_final_day_banner(db.get_reward(DailyRewardComponent.CYCLE_LENGTH), dr)

	# Оновлюємо кнопку «Забрати все»
	var unclaimed: int = dr.get_unclaimed_count()
	if _btn_claim_all != null:
		_btn_claim_all.disabled = unclaimed <= 0
		if unclaimed > 0:
			_btn_claim_all.text = LocalizationManager.tf("DAILY_BTN_CLAIM_ALL_FMT", [unclaimed])
			_btn_claim_all.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
		else:
			_btn_claim_all.text = LocalizationManager.t("DAILY_BTN_ALL_CLAIMED")
			_btn_claim_all.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)

	UIPalette.apply_current_text_scale(self)

func _update_countdown_label() -> void:
	if _countdown_label == null or _player == null or not is_instance_valid(_player) or _player.daily_rewards == null:
		return
	var dr: DailyRewardComponent = _player.daily_rewards
	if dr.unlocked_days >= DailyRewardComponent.CYCLE_LENGTH:
		_countdown_label.text = LocalizationManager.t("DAILY_ALL_DAYS_UNLOCKED")
	else:
		var rem_sec: int = dr.get_seconds_until_next_day()
		_countdown_label.text = LocalizationManager.tf("DAILY_NEXT_IN_FMT", [DailyRewardComponent.format_countdown(rem_sec)])

## Створює вертикальну колонку одного дня (Слот-іконка → Назва → Золота лінія з ромбом номера дня)
func _build_day_column(rew: DailyRewardData, dr: DailyRewardComponent) -> Control:
	var day_num: int = rew.day
	var state: DailyRewardComponent.DayState = dr.get_day_state(day_num)
	var is_unlocked_line: bool = day_num <= dr.unlocked_days
	var next_unlocked_line: bool = (day_num + 1) <= dr.unlocked_days

	var col: VBoxContainer = VBoxContainer.new()
	col.custom_minimum_size = Vector2(DAY_COLUMN_WIDTH, 214.0)
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)

	# 1. Верхній індикатор статусу / віхи (День 7 / 14 / 21 / 28)
	var tag_lbl: Label = Label.new()
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.add_theme_font_size_override("font_size", 12)
	if state == DailyRewardComponent.DayState.CLAIMABLE:
		tag_lbl.text = "✦ " + LocalizationManager.t("DAILY_TAG_READY")
		tag_lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	elif state == DailyRewardComponent.DayState.CLAIMED:
		tag_lbl.text = "✓ " + LocalizationManager.t("DAILY_TAG_CLAIMED")
		tag_lbl.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE)
	elif rew.is_milestone:
		tag_lbl.text = "★ " + LocalizationManager.t("DAILY_TAG_BONUS")
		tag_lbl.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	else:
		tag_lbl.text = " "
	col.add_child(tag_lbl)

	# 2. Кнопка-слот нагороди (82x82)
	var slot_center: CenterContainer = CenterContainer.new()
	col.add_child(slot_center)
	slot_center.add_child(_build_reward_slot_button(rew, state, Vector2(82.0, 82.0)))

	# 3. Коротка назва нагороди під слотом
	var name_lbl: Label = Label.new()
	name_lbl.text = rew.get_display_name()
	name_lbl.custom_minimum_size = Vector2(DAY_COLUMN_WIDTH - 8.0, 32.0)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.max_lines_visible = 2
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY if state != DailyRewardComponent.DayState.LOCKED else UIPalette.TEXT_MUTED)
	col.add_child(name_lbl)

	# 4. Горизонтальна лінія прогресу + ромб із номером дня (як на референсі!)
	var timeline_holder: Control = Control.new()
	timeline_holder.custom_minimum_size = Vector2(DAY_COLUMN_WIDTH, 34.0)
	timeline_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(timeline_holder)

	var line_left: ColorRect = ColorRect.new()
	line_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line_left.position = Vector2(0.0, 16.0)
	line_left.size = Vector2(DAY_COLUMN_WIDTH * 0.5, 2.0)
	line_left.visible = day_num > 1
	line_left.color = UIPalette.GOLD_BRIGHT if is_unlocked_line else Color(0.36, 0.31, 0.24, 0.72)
	timeline_holder.add_child(line_left)

	var line_right: ColorRect = ColorRect.new()
	line_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line_right.position = Vector2(DAY_COLUMN_WIDTH * 0.5, 16.0)
	line_right.size = Vector2(DAY_COLUMN_WIDTH * 0.5, 2.0)
	line_right.visible = day_num < (DailyRewardComponent.CYCLE_LENGTH - 1)
	line_right.color = UIPalette.GOLD_BRIGHT if next_unlocked_line else Color(0.36, 0.31, 0.24, 0.72)
	timeline_holder.add_child(line_right)

	# Ромб дня по центру лінії
	var diamond: Panel = Panel.new()
	diamond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diamond.size = Vector2(22.0, 22.0)
	diamond.position = Vector2(DAY_COLUMN_WIDTH * 0.5 - 11.0, 6.0)
	diamond.pivot_offset = Vector2(11.0, 11.0)
	diamond.rotation = PI * 0.25

	var d_style: StyleBoxFlat = StyleBoxFlat.new()
	if state == DailyRewardComponent.DayState.CLAIMABLE:
		d_style.bg_color = Color(0.42, 0.32, 0.14, 1.0)
		d_style.border_color = UIPalette.GOLD_BRIGHT
		d_style.border_width_left = 2
		d_style.border_width_top = 2
		d_style.border_width_right = 2
		d_style.border_width_bottom = 2
	elif state == DailyRewardComponent.DayState.CLAIMED:
		d_style.bg_color = Color(0.18, 0.24, 0.17, 1.0)
		d_style.border_color = UIPalette.GOLD_ANTIQUE
		d_style.border_width_left = 1
		d_style.border_width_top = 1
		d_style.border_width_right = 1
		d_style.border_width_bottom = 1
	else:
		d_style.bg_color = Color(0.10, 0.095, 0.088, 1.0)
		d_style.border_color = Color(0.40, 0.35, 0.27, 0.85)
		d_style.border_width_left = 1
		d_style.border_width_top = 1
		d_style.border_width_right = 1
		d_style.border_width_bottom = 1
	diamond.add_theme_stylebox_override("panel", d_style)
	timeline_holder.add_child(diamond)

	var num_lbl: Label = Label.new()
	num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_lbl.text = str(day_num)
	num_lbl.position = Vector2(DAY_COLUMN_WIDTH * 0.5 - 18.0, 5.0)
	num_lbl.size = Vector2(36.0, 24.0)
	num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num_lbl.set_meta("ignore_text_scale", true)
	num_lbl.add_theme_font_size_override("font_size", 12)
	num_lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT if is_unlocked_line else UIPalette.TEXT_MUTED)
	timeline_holder.add_child(num_lbl)

	return col

## Створює закріплену праву банерну картку «ФІНАЛЬНА НАГОРОДА» (День 30)
func _build_final_day_banner(rew: DailyRewardData, dr: DailyRewardComponent) -> void:
	_clear_children(_final_banner_vbox)
	if rew == null:
		return
	var state: DailyRewardComponent.DayState = dr.get_day_state(rew.day)

	var header_lbl: Label = Label.new()
	header_lbl.text = LocalizationManager.t("DAILY_FINAL_TITLE")
	header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_lbl.add_theme_font_size_override("font_size", 14)
	header_lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	_final_banner_vbox.add_child(header_lbl)

	var day_lbl: Label = Label.new()
	day_lbl.text = LocalizationManager.tf("DAILY_DAY_NUM_FMT", [rew.day])
	day_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	day_lbl.add_theme_font_size_override("font_size", 12)
	day_lbl.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	_final_banner_vbox.add_child(day_lbl)

	var slot_center: CenterContainer = CenterContainer.new()
	_final_banner_vbox.add_child(slot_center)
	slot_center.add_child(_build_reward_slot_button(rew, state, Vector2(96.0, 96.0)))

	var name_lbl: Label = Label.new()
	name_lbl.text = rew.get_display_name()
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", _get_reward_color(rew))
	_final_banner_vbox.add_child(name_lbl)

	var state_lbl: Label = Label.new()
	state_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state_lbl.add_theme_font_size_override("font_size", 13)
	if state == DailyRewardComponent.DayState.CLAIMABLE:
		state_lbl.text = "✦ " + LocalizationManager.t("DAILY_TAG_READY")
		state_lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	elif state == DailyRewardComponent.DayState.CLAIMED:
		state_lbl.text = "✓ " + LocalizationManager.t("DAILY_TAG_CLAIMED")
		state_lbl.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE)
	else:
		state_lbl.text = "%d / %d" % [dr.unlocked_days, DailyRewardComponent.CYCLE_LENGTH]
		state_lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	_final_banner_vbox.add_child(state_lbl)

## Будує інтерактивну клітинку-слот нагороди з іконкою, кількістю, підсвіткою та станом
func _build_reward_slot_button(rew: DailyRewardData, state: DailyRewardComponent.DayState, slot_size: Vector2) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = slot_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if state == DailyRewardComponent.DayState.CLAIMABLE else Control.CURSOR_ARROW

	var item_tmpl: ItemData = null
	if rew.reward_type == DailyRewardData.RewardType.ITEM and GameDB.items != null:
		item_tmpl = GameDB.items.get_template(rew.item_id)

	# Тултіп із повною інформацією про нагороду
	var tip_qty: String = (" ×%s" % InventoryWindow.format_number(rew.quantity)) if rew.quantity > 1 else ""
	var tip_lines: PackedStringArray = [
		"%s — %s%s" % [LocalizationManager.tf("DAILY_DAY_NUM_FMT", [rew.day]), rew.get_display_name(), tip_qty]
	]
	if item_tmpl != null and not item_tmpl.description.is_empty():
		tip_lines.append(item_tmpl.get_localized_description())
	btn.tooltip_text = "\n".join(tip_lines)

	# Стиль рамки слота
	var st_norm: StyleBoxFlat = StyleBoxFlat.new()
	st_norm.bg_color = Color(0.11, 0.10, 0.088, 0.92)
	if state == DailyRewardComponent.DayState.CLAIMABLE:
		st_norm.border_color = UIPalette.GOLD_BRIGHT
		st_norm.border_width_left = 2
		st_norm.border_width_top = 2
		st_norm.border_width_right = 2
		st_norm.border_width_bottom = 2
		st_norm.shadow_color = Color(0.95, 0.80, 0.36, 0.35)
		st_norm.shadow_size = 6
	elif state == DailyRewardComponent.DayState.CLAIMED:
		st_norm.border_color = Color(UIPalette.STAT_POSITIVE, 0.55)
		st_norm.border_width_left = 1
		st_norm.border_width_top = 1
		st_norm.border_width_right = 1
		st_norm.border_width_bottom = 1
	else:
		st_norm.border_color = Color(UIPalette.GOLD_ANTIQUE, 0.65) if rew.is_milestone else Color(0.38, 0.34, 0.28, 0.65)
		st_norm.border_width_left = 2 if rew.is_milestone else 1
		st_norm.border_width_top = 2 if rew.is_milestone else 1
		st_norm.border_width_right = 2 if rew.is_milestone else 1
		st_norm.border_width_bottom = 2 if rew.is_milestone else 1
	st_norm.corner_radius_top_left = 5
	st_norm.corner_radius_top_right = 5
	st_norm.corner_radius_bottom_right = 5
	st_norm.corner_radius_bottom_left = 5

	var st_hover: StyleBoxFlat = st_norm.duplicate() as StyleBoxFlat
	if state == DailyRewardComponent.DayState.CLAIMABLE:
		st_hover.bg_color = Color(0.18, 0.15, 0.10, 0.96)
		st_hover.border_color = Color(1.0, 0.94, 0.72, 1.0)
	btn.add_theme_stylebox_override("normal", st_norm)
	btn.add_theme_stylebox_override("hover", st_hover)
	btn.add_theme_stylebox_override("pressed", st_norm)
	btn.add_theme_stylebox_override("disabled", st_norm)
	btn.add_theme_stylebox_override("focus", st_hover)

	# Фон рідкісності всередині клітинки (для предметів)
	if item_tmpl != null:
		var rarity_bg: TextureRect = TextureRect.new()
		rarity_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
		rarity_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rarity_bg.stretch_mode = TextureRect.STRETCH_SCALE
		rarity_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rarity_bg.texture = ItemData.get_rarity_slot_texture(item_tmpl.rarity)
		rarity_bg.modulate.a = 0.85 if state != DailyRewardComponent.DayState.LOCKED else 0.45
		btn.add_child(rarity_bg)

	# Іконка нагороди
	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match rew.reward_type:
		DailyRewardData.RewardType.GOLD:
			icon_rect.texture = _icon_gold_tex
		DailyRewardData.RewardType.PREMIUM:
			icon_rect.texture = _icon_prem_tex
		_:
			if item_tmpl != null:
				icon_rect.texture = item_tmpl.get_icon()

	if state == DailyRewardComponent.DayState.CLAIMED:
		icon_rect.modulate = Color(0.55, 0.55, 0.52, 0.72)
	elif state == DailyRewardComponent.DayState.LOCKED:
		icon_rect.modulate = Color(0.70, 0.68, 0.65, 0.62)
	btn.add_child(icon_rect)

	# Кількість у правому нижньому куті
	if rew.quantity > 1 or rew.reward_type != DailyRewardData.RewardType.ITEM:
		var qty_lbl: Label = Label.new()
		qty_lbl.text = InventoryWindow.format_number(rew.quantity)
		qty_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		qty_lbl.offset_left = -64.0
		qty_lbl.offset_right = -6.0
		qty_lbl.offset_top = -22.0
		qty_lbl.offset_bottom = -3.0
		qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		qty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		qty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		qty_lbl.set_meta("ignore_text_scale", true)
		qty_lbl.add_theme_font_size_override("font_size", 14)
		qty_lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
		qty_lbl.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
		qty_lbl.add_theme_constant_override("outline_size", 4)
		btn.add_child(qty_lbl)

	# Бейдж стану (✓ Отримано / замочок)
	if state == DailyRewardComponent.DayState.CLAIMED:
		var check_lbl: Label = Label.new()
		check_lbl.text = "✓"
		check_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		check_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		check_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		check_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		check_lbl.set_meta("ignore_text_scale", true)
		check_lbl.add_theme_font_size_override("font_size", 32)
		check_lbl.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE)
		check_lbl.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
		check_lbl.add_theme_constant_override("outline_size", 5)
		btn.add_child(check_lbl)
	elif state == DailyRewardComponent.DayState.LOCKED and _icon_lock_tex != null:
		var lock_rect: TextureRect = TextureRect.new()
		lock_rect.texture = _icon_lock_tex
		lock_rect.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		lock_rect.offset_left = -22.0
		lock_rect.offset_right = -5.0
		lock_rect.offset_top = 5.0
		lock_rect.offset_bottom = 22.0
		lock_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_rect.modulate = Color(0.84, 0.78, 0.66, 0.72)
		lock_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(lock_rect)

	if state == DailyRewardComponent.DayState.CLAIMABLE:
		btn.pressed.connect(_on_day_slot_pressed.bind(rew.day))

	return btn

func _get_reward_color(rew: DailyRewardData) -> Color:
	match rew.reward_type:
		DailyRewardData.RewardType.GOLD:
			return UIPalette.CURRENCY_GOLD
		DailyRewardData.RewardType.PREMIUM:
			return UIPalette.CURRENCY_PREM
		_:
			if GameDB.items != null:
				var tmpl: ItemData = GameDB.items.get_template(rew.item_id)
				if tmpl != null:
					return ItemData.get_rarity_text_color(tmpl.rarity)
			return UIPalette.TEXT_PRIMARY

func _on_day_slot_pressed(day_num: int) -> void:
	if _player == null or not is_instance_valid(_player) or _player.daily_rewards == null:
		return
	var res: Dictionary = _player.daily_rewards.claim_day(day_num, _player)
	if bool(res.get("ok", false)):
		var rew: DailyRewardData = res.get("reward", null) as DailyRewardData
		if rew != null:
			_show_claim_feedback(rew)
		if bool(res.get("cycle_reset", false)):
			_notify_feed(LocalizationManager.tf("DAILY_CYCLE_RESET_MSG", [_player.daily_rewards.cycle_number]), UIPalette.GOLD_BRIGHT)
		refresh_all()

func _on_claim_all_pressed() -> void:
	if _player == null or not is_instance_valid(_player) or _player.daily_rewards == null:
		return
	var res: Dictionary = _player.daily_rewards.claim_all(_player)
	var cnt: int = int(res.get("claimed_count", 0))
	if cnt > 0:
		_notify_feed(LocalizationManager.tf("DAILY_CLAIMED_MANY_MSG", [cnt]), UIPalette.GOLD_BRIGHT)
	if bool(res.get("cycle_reset", false)):
		_notify_feed(LocalizationManager.tf("DAILY_CYCLE_RESET_MSG", [_player.daily_rewards.cycle_number]), UIPalette.GOLD_BRIGHT)
	refresh_all()

func _show_claim_feedback(rew: DailyRewardData) -> void:
	var msg: String = LocalizationManager.tf("DAILY_CLAIMED_ONE_MSG", [rew.get_display_name(), InventoryWindow.format_number(rew.quantity)])
	_notify_feed(msg, UIPalette.GOLD_BRIGHT)

func _notify_feed(text_msg: String, text_color: Color) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var ui_node: Node = tree.get_first_node_in_group("GameUI")
	if ui_node != null and ui_node.has_method("show_feed_notice"):
		ui_node.call("show_feed_notice", text_msg, text_color)

func _on_scroll_left() -> void:
	if _track_scroll != null:
		_track_scroll.scroll_horizontal = maxi(0, _track_scroll.scroll_horizontal - int(DAY_COLUMN_WIDTH * 3.0))

func _on_scroll_right() -> void:
	if _track_scroll != null:
		_track_scroll.scroll_horizontal += int(DAY_COLUMN_WIDTH * 3.0)

## Колесо миші над стрічкою нагород плавно гортає дні по горизонталі
func _on_track_gui_input(event: InputEvent) -> void:
	if _track_scroll == null or not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not mb.pressed:
		return
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
		_track_scroll.scroll_horizontal = maxi(0, _track_scroll.scroll_horizontal - int(DAY_COLUMN_WIDTH))
		_track_scroll.accept_event()
	elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_track_scroll.scroll_horizontal += int(DAY_COLUMN_WIDTH)
		_track_scroll.accept_event()

## Прокручує стрічку так, щоб перший доступний (або поточний) день був одразу в центрі поля зору
func _scroll_to_active_day() -> void:
	if _track_scroll == null or _player == null or not is_instance_valid(_player) or _player.daily_rewards == null:
		return
	var dr: DailyRewardComponent = _player.daily_rewards
	var claimable: Array[int] = dr.get_claimable_days()
	var focus_day: int = claimable[0] if not claimable.is_empty() else clampi(dr.unlocked_days, 1, DailyRewardComponent.CYCLE_LENGTH - 1)
	focus_day = clampi(focus_day, 1, DailyRewardComponent.CYCLE_LENGTH - 1)
	var target_x: float = maxf(0.0, (float(focus_day - 1) * DAY_COLUMN_WIDTH) - (_track_scroll.size.x * 0.42))
	_track_scroll.scroll_horizontal = int(target_x)

func _clear_children(container: Node) -> void:
	if container == null:
		return
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()
