extends PanelContainer
class_name AchievementToastBanner

## Святковий Ink-Wash банер «✦ Досягнення розблоковано!» поверх HUD із чергою сповіщень.

signal banner_started

const SUBPANEL_TEX: String = "res://ui/sprites/subpanel_ink.png"
const ACH_ICON_PATH: String = "res://ui/sprites/icons/icon_medal_gold.png"

var _header_label: Label = null
var _title_label: Label = null
var _reward_label: Label = null
var _queue: Array[AchievementData] = []
var _playing: bool = false
var _tween: Tween = null
var _has_target_cb: Callable = Callable()

func _ready() -> void:
	name = "HUDAchievementBanner"
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	anchor_left = 0.5
	anchor_right = 0.5
	offset_left = -225.0
	offset_right = 225.0
	offset_top = -96.0
	offset_bottom = -8.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	_build_visuals()

func set_target_bar_check(cb: Callable) -> void:
	_has_target_cb = cb

func enqueue(ach: AchievementData) -> void:
	if ach == null:
		return
	_queue.append(ach)
	if not _playing:
		_play_next()

func _build_visuals() -> void:
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(SUBPANEL_TEX):
		st.texture = load(SUBPANEL_TEX) as Texture2D
	st.texture_margin_left = 18.0
	st.texture_margin_right = 18.0
	st.texture_margin_top = 14.0
	st.texture_margin_bottom = 14.0
	st.content_margin_left = 16.0
	st.content_margin_right = 18.0
	st.content_margin_top = 10.0
	st.content_margin_bottom = 10.0
	st.modulate_color = Color(1.08, 1.00, 0.86, 0.96)
	add_theme_stylebox_override("panel", st)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hbox)

	var icon_box: TextureRect = TextureRect.new()
	icon_box.custom_minimum_size = Vector2(42.0, 42.0)
	icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_box.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_box.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(ACH_ICON_PATH):
		icon_box.texture = load(ACH_ICON_PATH) as Texture2D
	hbox.add_child(icon_box)

	var text_col: VBoxContainer = VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_col.add_theme_constant_override("separation", 2)
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(text_col)

	_header_label = Label.new()
	_header_label.text = LocalizationManager.t("ACH_BANNER_HEADER")
	_header_label.add_theme_font_size_override("font_size", 13)
	_header_label.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	_header_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_header_label)

	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 18)
	_title_label.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_title_label)

	_reward_label = Label.new()
	_reward_label.add_theme_font_size_override("font_size", 13)
	_reward_label.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE)
	_reward_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_reward_label)

func _play_next() -> void:
	if _queue.is_empty():
		_playing = false
		return
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.hud_hidden:
		_queue.clear()
		_playing = false
		return

	_playing = true
	var ach: AchievementData = _queue.pop_front() as AchievementData
	if _header_label != null:
		_header_label.text = LocalizationManager.t("ACH_BANNER_HEADER")
	if _title_label != null:
		_title_label.text = ach.title
	if _reward_label != null:
		var rew_str: String = ach.get_reward_summary()
		_reward_label.visible = not rew_str.is_empty()
		_reward_label.text = rew_str

	var has_target: bool = _has_target_cb.is_valid() and bool(_has_target_cb.call())
	var target_top: float = 114.0 if has_target else 22.0
	var banner_h: float = 84.0
	offset_top = target_top - 44.0
	offset_bottom = target_top - 44.0 + banner_h
	modulate.a = 0.0
	show()
	UIPalette.apply_current_text_scale(self)
	banner_started.emit()

	if _tween != null and _tween.is_valid():
		_tween.kill()

	_tween = create_tween()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.set_parallel(true)
	_tween.tween_property(self, "offset_top", target_top, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "offset_bottom", target_top + banner_h, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 1.0, 0.24)
	_tween.chain().tween_interval(3.4)
	_tween.chain().tween_property(self, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(func() -> void:
		if is_instance_valid(self):
			hide()
			_play_next()
	)
