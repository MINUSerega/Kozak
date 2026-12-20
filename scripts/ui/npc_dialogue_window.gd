extends Control
class_name NpcDialogueWindow

## Сигнали взаємодії у вікні діалогу
signal trade_requested(npc: NpcBase)
signal workshop_requested(npc: NpcBase)
signal closed

const SCENE_PATH: String = "res://ui/npc_dialogue_window.tscn"
const TEX_SUBPANEL: String = "res://ui/sprites/subpanel_ink.png"

var _current_npc: NpcBase = null
var _talk_index: int = 0

var _name_label: Label = null
var _speech_label: Label = null
var _btn_trade: Button = null
var _btn_workshop: Button = null
var _btn_talk: Button = null
var _btn_bye: Button = null
var _btn_corner_close: Button = null

## Створює екземпляр вікна зі сцени .tscn (із резервом на програмне створення)
static func instantiate_scene() -> NpcDialogueWindow:
	if ResourceLoader.exists(SCENE_PATH):
		var packed: PackedScene = load(SCENE_PATH) as PackedScene
		if packed != null:
			return packed.instantiate() as NpcDialogueWindow
	return NpcDialogueWindow.new()

func _ready() -> void:
	name = "NpcDialogueWindow"
	if not _bind_scene_nodes():
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_build_ui()
	apply_localization()
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)
	hide()

func _bind_scene_nodes() -> bool:
	_name_label = get_node_or_null("%NameLabel") as Label
	_speech_label = get_node_or_null("%SpeechLabel") as Label
	_btn_trade = get_node_or_null("%BtnTrade") as Button
	_btn_workshop = get_node_or_null("%BtnWorkshop") as Button
	_btn_talk = get_node_or_null("%BtnTalk") as Button
	_btn_bye = get_node_or_null("%BtnBye") as Button
	_btn_corner_close = get_node_or_null("%BtnCornerClose") as Button
	if _name_label == null or _speech_label == null or _btn_trade == null or _btn_bye == null:
		return false
	if not _btn_trade.pressed.is_connected(_on_trade_pressed):
		_btn_trade.pressed.connect(_on_trade_pressed)
	if _btn_workshop != null and not _btn_workshop.pressed.is_connected(_on_workshop_pressed):
		_btn_workshop.pressed.connect(_on_workshop_pressed)
	if _btn_talk != null and not _btn_talk.pressed.is_connected(_on_talk_pressed):
		_btn_talk.pressed.connect(_on_talk_pressed)
	if not _btn_bye.pressed.is_connected(close_dialogue):
		_btn_bye.pressed.connect(close_dialogue)
	if _btn_corner_close != null and not _btn_corner_close.pressed.is_connected(close_dialogue):
		_btn_corner_close.pressed.connect(close_dialogue)
	return true

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _on_language_changed(_locale: String) -> void:
	apply_localization()
	if visible and _current_npc != null and is_instance_valid(_current_npc):
		_refresh_npc_header_and_speech()

func apply_localization() -> void:
	if _btn_trade != null:
		_btn_trade.text = LocalizationManager.t("NPC_BTN_TRADE")
	if _btn_workshop != null:
		_btn_workshop.text = LocalizationManager.t("NPC_BTN_WORKSHOP")
	if _btn_talk != null:
		_btn_talk.text = LocalizationManager.t("NPC_BTN_TALK")
	if _btn_bye != null:
		_btn_bye.text = LocalizationManager.t("NPC_BTN_BYE")
	if _btn_corner_close != null:
		_btn_corner_close.tooltip_text = LocalizationManager.t("UI_CLOSE")

func _build_ui() -> void:
	var margin_holder: MarginContainer = MarginContainer.new()
	margin_holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	margin_holder.anchor_left = 0.0
	margin_holder.anchor_right = 1.0
	margin_holder.anchor_top = 1.0
	margin_holder.anchor_bottom = 1.0
	margin_holder.offset_top = -320.0
	margin_holder.offset_bottom = -36.0
	margin_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin_holder)

	var center_box: CenterContainer = CenterContainer.new()
	center_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin_holder.add_child(center_box)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(760.0, 260.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center_box.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	# Заголовок з ім'ям та роллю NPC + безрамковий хрестик-клинки
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)

	_name_label = Label.new()
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIPalette.style_window_title(_name_label)
	header.add_child(_name_label)

	var header_close_pad: Control = Control.new()
	header_close_pad.custom_minimum_size = Vector2(24.0, 0.0)
	header_close_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(header_close_pad)

	vbox.add_child(HSeparator.new())

	# Репліка NPC у м'якій тушевій підкладці
	var speech_box: PanelContainer = PanelContainer.new()
	speech_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sp_st: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(TEX_SUBPANEL):
		sp_st.texture = load(TEX_SUBPANEL) as Texture2D
	sp_st.texture_margin_left = 16.0
	sp_st.texture_margin_right = 16.0
	sp_st.texture_margin_top = 12.0
	sp_st.texture_margin_bottom = 12.0
	sp_st.content_margin_left = 14.0
	sp_st.content_margin_right = 14.0
	sp_st.content_margin_top = 12.0
	sp_st.content_margin_bottom = 12.0
	sp_st.modulate_color = Color(0.92, 0.90, 0.86, 0.72)
	speech_box.add_theme_stylebox_override("panel", sp_st)
	vbox.add_child(speech_box)

	_speech_label = Label.new()
	_speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_speech_label.add_theme_font_size_override("font_size", 17)
	_speech_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	speech_box.add_child(_speech_label)

	# Кнопки дій (touch-friendly)
	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	_btn_trade = Button.new()
	_btn_trade.text = "Торгувати"
	_btn_trade.custom_minimum_size = Vector2(150.0, 46.0)
	_btn_trade.focus_mode = Control.FOCUS_NONE
	_btn_trade.pressed.connect(_on_trade_pressed)
	btn_row.add_child(_btn_trade)

	_btn_workshop = Button.new()
	_btn_workshop.text = "Кузня (Крафт / Заточка)"
	_btn_workshop.custom_minimum_size = Vector2(220.0, 46.0)
	_btn_workshop.focus_mode = Control.FOCUS_NONE
	_btn_workshop.pressed.connect(_on_workshop_pressed)
	btn_row.add_child(_btn_workshop)

	_btn_talk = Button.new()
	_btn_talk.text = "Розпитати"
	_btn_talk.custom_minimum_size = Vector2(140.0, 46.0)
	_btn_talk.focus_mode = Control.FOCUS_NONE
	_btn_talk.pressed.connect(_on_talk_pressed)
	btn_row.add_child(_btn_talk)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(spacer)

	_btn_bye = Button.new()
	_btn_bye.text = LocalizationManager.t("NPC_BTN_BYE")
	_btn_bye.custom_minimum_size = Vector2(160.0, 46.0)
	_btn_bye.focus_mode = Control.FOCUS_NONE
	_btn_bye.pressed.connect(close_dialogue)
	btn_row.add_child(_btn_bye)

	_btn_corner_close = UIPalette.attach_corner_close_button(panel, close_dialogue, 24.0, 10.0, 10.0, LocalizationManager.t("UI_CLOSE"))

## Відкриття діалогу з конкретним NPC
func open_dialogue(npc: NpcBase) -> void:
	if npc == null or not is_instance_valid(npc):
		return
	_current_npc = npc
	_talk_index = 0
	apply_localization()
	_refresh_npc_header_and_speech()
	_btn_trade.visible = npc.is_merchant()
	_btn_workshop.visible = npc.is_blacksmith()
	_btn_talk.visible = not npc.talk_lines.is_empty()
	show()

func _refresh_npc_header_and_speech() -> void:
	if _current_npc == null or not is_instance_valid(_current_npc):
		return
	var loc_name: String = _current_npc.get_localized_name()
	var loc_role: String = _current_npc.get_localized_role()
	_name_label.text = loc_name if loc_role.is_empty() else ("%s — %s" % [loc_name, loc_role])
	_speech_label.text = _current_npc.get_current_greeting()

## Закриття діалогу
func close_dialogue() -> void:
	hide()
	_current_npc = null
	closed.emit()

func _on_trade_pressed() -> void:
	if _current_npc != null and is_instance_valid(_current_npc):
		var target_npc: NpcBase = _current_npc
		hide()
		trade_requested.emit(target_npc)

func _on_workshop_pressed() -> void:
	if _current_npc != null and is_instance_valid(_current_npc):
		var target_npc: NpcBase = _current_npc
		hide()
		workshop_requested.emit(target_npc)

func _on_talk_pressed() -> void:
	if _current_npc == null or _current_npc.talk_lines.is_empty():
		return
	var idx: int = _talk_index % _current_npc.talk_lines.size()
	_speech_label.text = _current_npc.get_localized_talk_line(idx)
	_talk_index = (_talk_index + 1) % _current_npc.talk_lines.size()
