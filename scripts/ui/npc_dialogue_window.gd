extends Control
class_name NpcDialogueWindow

## Сигнали взаємодії у вікні діалогу
signal trade_requested(npc: NpcBase)
signal workshop_requested(npc: NpcBase)
signal closed

var _current_npc: NpcBase = null
var _talk_index: int = 0

var _name_label: Label = null
var _speech_label: Label = null
var _btn_trade: Button = null
var _btn_workshop: Button = null
var _btn_talk: Button = null

func _ready() -> void:
	name = "NpcDialogueWindow"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	hide()

func _build_ui() -> void:
	var margin_holder: MarginContainer = MarginContainer.new()
	margin_holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	margin_holder.anchor_left = 0.0
	margin_holder.anchor_right = 1.0
	margin_holder.anchor_top = 1.0
	margin_holder.anchor_bottom = 1.0
	margin_holder.offset_top = -310.0
	margin_holder.offset_bottom = -36.0
	margin_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin_holder)

	var center_box: CenterContainer = CenterContainer.new()
	center_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin_holder.add_child(center_box)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(740.0, 250.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.11, 0.95)
	style.border_color = Color(0.82, 0.65, 0.28, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	center_box.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	# Заголовок з ім'ям та роллю NPC
	var header: HBoxContainer = HBoxContainer.new()
	vbox.add_child(header)

	_name_label = Label.new()
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_label.add_theme_font_size_override("font_size", 20)
	_name_label.add_theme_color_override("font_color", Color(0.96, 0.82, 0.38))
	header.add_child(_name_label)

	var close_x: Button = Button.new()
	close_x.text = "X"
	close_x.custom_minimum_size = Vector2(38.0, 38.0)
	close_x.pressed.connect(close_dialogue)
	header.add_child(close_x)

	vbox.add_child(HSeparator.new())

	# Репліка NPC
	_speech_label = Label.new()
	_speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_speech_label.add_theme_font_size_override("font_size", 17)
	_speech_label.add_theme_color_override("font_color", Color(0.93, 0.91, 0.87))
	vbox.add_child(_speech_label)

	# Кнопки дій (touch-friendly)
	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_row)

	_btn_trade = Button.new()
	_btn_trade.text = "Торгувати"
	_btn_trade.custom_minimum_size = Vector2(150.0, 46.0)
	_btn_trade.pressed.connect(_on_trade_pressed)
	btn_row.add_child(_btn_trade)

	_btn_workshop = Button.new()
	_btn_workshop.text = "Кузня (Крафт / Заточка)"
	_btn_workshop.custom_minimum_size = Vector2(215.0, 46.0)
	_btn_workshop.pressed.connect(_on_workshop_pressed)
	btn_row.add_child(_btn_workshop)

	_btn_talk = Button.new()
	_btn_talk.text = "Розпитати"
	_btn_talk.custom_minimum_size = Vector2(140.0, 46.0)
	_btn_talk.pressed.connect(_on_talk_pressed)
	btn_row.add_child(_btn_talk)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(spacer)

	var btn_bye: Button = Button.new()
	btn_bye.text = "До зустрічі"
	btn_bye.custom_minimum_size = Vector2(160.0, 46.0)
	btn_bye.pressed.connect(close_dialogue)
	btn_row.add_child(btn_bye)

## Відкриття діалогу з конкретним NPC
func open_dialogue(npc: NpcBase) -> void:
	if npc == null or not is_instance_valid(npc):
		return
	_current_npc = npc
	_talk_index = 0

	_name_label.text = npc.display_name if npc.role_title.is_empty() else ("%s — %s" % [npc.display_name, npc.role_title])
	_speech_label.text = npc.get_current_greeting()
	_btn_trade.visible = npc.is_merchant()
	_btn_workshop.visible = npc.is_blacksmith()
	_btn_talk.visible = not npc.talk_lines.is_empty()
	show()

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
	_speech_label.text = _current_npc.talk_lines[_talk_index % _current_npc.talk_lines.size()]
	_talk_index = (_talk_index + 1) % _current_npc.talk_lines.size()
