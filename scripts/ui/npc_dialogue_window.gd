extends Control
class_name NpcDialogueWindow

## Сигнали взаємодії у вікні діалогу
signal trade_requested(npc: NpcBase)
signal workshop_requested(npc: NpcBase)
signal quests_changed
signal closed

const SCENE_PATH: String = "res://ui/npc_dialogue_window.tscn"
const TEX_SUBPANEL: String = "res://ui/sprites/subpanel_ink.png"

var _current_npc: NpcBase = null
var _current_player: Player = null
var _selected_quest: QuestData = null
var _selected_quest_mode: String = "" # "offer" | "turnin" | "progress"
var _talk_index: int = 0

var _name_label: Label = null
var _speech_label: Label = null
var _quest_list_box: VBoxContainer = null
var _btn_row: HBoxContainer = null
var _btn_trade: Button = null
var _btn_workshop: Button = null
var _btn_talk: Button = null
var _btn_bye: Button = null
var _btn_quest_accept: Button = null
var _btn_quest_complete: Button = null
var _btn_quest_back: Button = null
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
	_btn_row = _btn_bye.get_parent() as HBoxContainer
	_ensure_quest_controls()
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
	if _btn_quest_accept != null:
		_btn_quest_accept.text = LocalizationManager.t("QST_BTN_ACCEPT")
	if _btn_quest_complete != null:
		_btn_quest_complete.text = LocalizationManager.t("QST_BTN_COMPLETE")
	if _btn_quest_back != null:
		_btn_quest_back.text = LocalizationManager.t("QST_BTN_BACK")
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
	_btn_row = btn_row
	_ensure_quest_controls()

func _ensure_quest_controls() -> void:
	if _btn_row == null:
		return
	var main_vbox: VBoxContainer = _btn_row.get_parent() as VBoxContainer
	if _quest_list_box == null and main_vbox != null:
		_quest_list_box = VBoxContainer.new()
		_quest_list_box.name = "QuestOptionsBox"
		_quest_list_box.add_theme_constant_override("separation", 6)
		_quest_list_box.hide()
		main_vbox.add_child(_quest_list_box)
		main_vbox.move_child(_quest_list_box, _btn_row.get_index())

	if _btn_quest_accept == null:
		_btn_quest_accept = Button.new()
		_btn_quest_accept.custom_minimum_size = Vector2(190.0, 46.0)
		_btn_quest_accept.focus_mode = Control.FOCUS_NONE
		_btn_quest_accept.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
		_btn_quest_accept.pressed.connect(_on_quest_accept_pressed)
		_btn_quest_accept.hide()
		_btn_row.add_child(_btn_quest_accept)
		_btn_row.move_child(_btn_quest_accept, 0)

	if _btn_quest_complete == null:
		_btn_quest_complete = Button.new()
		_btn_quest_complete.custom_minimum_size = Vector2(210.0, 46.0)
		_btn_quest_complete.focus_mode = Control.FOCUS_NONE
		_btn_quest_complete.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE)
		_btn_quest_complete.pressed.connect(_on_quest_complete_pressed)
		_btn_quest_complete.hide()
		_btn_row.add_child(_btn_quest_complete)
		_btn_row.move_child(_btn_quest_complete, 0)

	if _btn_quest_back == null:
		_btn_quest_back = Button.new()
		_btn_quest_back.custom_minimum_size = Vector2(130.0, 46.0)
		_btn_quest_back.focus_mode = Control.FOCUS_NONE
		_btn_quest_back.pressed.connect(_on_quest_back_pressed)
		_btn_quest_back.hide()
		_btn_row.add_child(_btn_quest_back)
		_btn_row.move_child(_btn_quest_back, 2)

## Відкриття діалогу з конкретним NPC
func open_dialogue(npc: NpcBase, player: Player = null) -> void:
	if npc == null or not is_instance_valid(npc):
		return
	_current_npc = npc
	_current_player = player
	_selected_quest = null
	_selected_quest_mode = ""
	_talk_index = 0
	apply_localization()
	_show_main_dialogue_mode()
	show()
	UIPalette.animate_window_open(self)

func _show_main_dialogue_mode() -> void:
	_selected_quest = null
	_selected_quest_mode = ""
	_refresh_npc_header_and_speech()
	if _current_npc != null and is_instance_valid(_current_npc):
		_btn_trade.visible = _current_npc.is_merchant()
		_btn_workshop.visible = _current_npc.has_workshop()
		if _current_npc.is_alchemist():
			_btn_workshop.text = LocalizationManager.t("NPC_BTN_ALCHEMY")
		elif _current_npc.is_cook():
			_btn_workshop.text = LocalizationManager.t("NPC_BTN_COOKING")
		else:
			_btn_workshop.text = LocalizationManager.t("NPC_BTN_WORKSHOP")
		_btn_talk.visible = not _current_npc.talk_lines.is_empty()
	if _btn_quest_accept != null:
		_btn_quest_accept.hide()
	if _btn_quest_complete != null:
		_btn_quest_complete.hide()
	if _btn_quest_back != null:
		_btn_quest_back.hide()
	_rebuild_quest_options()

func _rebuild_quest_options() -> void:
	if _quest_list_box == null:
		return
	for child: Node in _quest_list_box.get_children():
		_quest_list_box.remove_child(child)
		child.queue_free()

	if _current_npc == null or not is_instance_valid(_current_npc) or _current_player == null or _current_player.quests == null:
		_quest_list_box.hide()
		return

	var grouped: Dictionary = _current_player.quests.get_quests_for_npc(_current_npc.npc_id, _current_player)
	var turnin_list: Array[QuestData] = grouped["turnin"] as Array[QuestData]
	var available_list: Array[QuestData] = grouped["available"] as Array[QuestData]
	var progress_list: Array[QuestData] = grouped["in_progress"] as Array[QuestData]

	if turnin_list.is_empty() and available_list.is_empty() and progress_list.is_empty():
		_quest_list_box.hide()
		return

	for q: QuestData in turnin_list:
		var btn: Button = _create_quest_choice_button("?  %s (%s)" % [q.title, LocalizationManager.t("QST_STATUS_READY")], UIPalette.GOLD_BRIGHT)
		btn.pressed.connect(_open_quest_detail.bind(q, "turnin"))
		_quest_list_box.add_child(btn)

	for q: QuestData in available_list:
		var btn: Button = _create_quest_choice_button("!  %s" % q.title, UIPalette.GOLD_ANTIQUE)
		btn.pressed.connect(_open_quest_detail.bind(q, "offer"))
		_quest_list_box.add_child(btn)

	for q: QuestData in progress_list:
		var cur_qty: int = _current_player.quests.get_progress(q.id, _current_player)
		var btn: Button = _create_quest_choice_button("?  %s (%d/%d)" % [q.title, cur_qty, q.target_qty], UIPalette.TEXT_SECONDARY)
		btn.pressed.connect(_open_quest_detail.bind(q, "progress"))
		_quest_list_box.add_child(btn)

	_quest_list_box.show()

func _create_quest_choice_button(caption: String, text_col: Color) -> Button:
	var btn: Button = Button.new()
	btn.text = caption
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(0.0, 40.0)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_color_override("font_color", text_col)
	return btn

func _open_quest_detail(q: QuestData, mode: String) -> void:
	if q == null or _current_player == null or _current_player.quests == null:
		return
	_selected_quest = q
	_selected_quest_mode = mode
	if _quest_list_box != null:
		_quest_list_box.hide()

	_btn_trade.hide()
	_btn_workshop.hide()
	_btn_talk.hide()

	var cur_qty: int = _current_player.quests.get_progress(q.id, _current_player)
	var obj_line: String = QuestComponent.format_objective_text(q, cur_qty)
	var rew_line: String = _format_rewards_line(q)

	var body_text: String = ""
	match mode:
		"offer":
			body_text = "%s\n\n%s: %s\n%s: %s" % [
				q.offer_dialogue,
				LocalizationManager.t("QST_LABEL_OBJECTIVE"), obj_line,
				LocalizationManager.t("QST_LABEL_REWARD"), rew_line
			]
		"turnin":
			body_text = "%s\n\n%s: %s" % [
				q.complete_dialogue,
				LocalizationManager.t("QST_LABEL_REWARD"), rew_line
			]
		_:
			var prog_say: String = q.progress_dialogue if not q.progress_dialogue.is_empty() else q.description
			body_text = "%s\n\n%s: %s" % [
				prog_say,
				LocalizationManager.t("QST_LABEL_OBJECTIVE"), obj_line
			]

	_speech_label.text = body_text
	if _btn_quest_accept != null:
		_btn_quest_accept.visible = (mode == "offer")
	if _btn_quest_complete != null:
		_btn_quest_complete.visible = (mode == "turnin")
	if _btn_quest_back != null:
		_btn_quest_back.show()

func _format_rewards_line(q: QuestData) -> String:
	var parts: Array[String] = []
	if q.reward_gold > 0:
		parts.append(LocalizationManager.tf("QST_REW_GOLD_FMT", [q.reward_gold]))
	if q.reward_xp > 0:
		parts.append(LocalizationManager.tf("QST_REW_XP_FMT", [q.reward_xp]))
	var item_db: ItemDB = GameDB.items
	for rew: ItemQuantity in q.reward_items:
		var title: String = rew.item_id
		if item_db != null:
			var it: ItemData = item_db.create_item(rew.item_id, 1)
			if it != null:
				title = it.get_localized_name()
		parts.append("%s ×%d" % [title, rew.quantity])
	return ", ".join(parts)

func _on_quest_accept_pressed() -> void:
	if _selected_quest == null or _current_player == null or _current_player.quests == null:
		return
	var q_title: String = _selected_quest.title
	if _current_player.quests.accept_quest(_selected_quest.id, _current_player):
		quests_changed.emit()
		_show_main_dialogue_mode()
		_speech_label.text = LocalizationManager.tf("QST_ACCEPTED_MSG", [q_title])

func _on_quest_complete_pressed() -> void:
	if _selected_quest == null or _current_player == null or _current_player.quests == null:
		return
	var q_title: String = _selected_quest.title
	var q_done_say: String = _selected_quest.complete_dialogue
	var res: Dictionary = _current_player.quests.turn_in_quest(_selected_quest.id, _current_player)
	if bool(res.get("ok", false)):
		quests_changed.emit()
		_show_main_dialogue_mode()
		_speech_label.text = "%s\n\n✦ %s" % [q_done_say, LocalizationManager.tf("QST_COMPLETED_MSG", [q_title])]
	else:
		var err_msg: String = str(res.get("error", ""))
		if not err_msg.is_empty():
			_speech_label.text = err_msg

func _on_quest_back_pressed() -> void:
	_show_main_dialogue_mode()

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
