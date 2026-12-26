extends Control
class_name QuestWindow

signal closed

const SCENE_PATH: String = "res://ui/quest_window.tscn"
const TEX_SUBPANEL: String = "res://ui/sprites/subpanel_ink.png"

var _player: Player = null
var _title_label: Label = null
var _progress_label: Label = null
var _tabs: TabContainer = null
var _active_list: VBoxContainer = null
var _completed_list: VBoxContainer = null
var _btn_corner_close: Button = null

static func instantiate_scene() -> QuestWindow:
	if ResourceLoader.exists(SCENE_PATH):
		var packed: PackedScene = load(SCENE_PATH) as PackedScene
		if packed != null:
			return packed.instantiate() as QuestWindow
	return QuestWindow.new()

func _ready() -> void:
	name = "QuestWindow"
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

func _bind_scene_nodes() -> void:
	_title_label = get_node_or_null("%TitleLabel") as Label
	_progress_label = get_node_or_null("%ProgressLabel") as Label
	_tabs = get_node_or_null("%Tabs") as TabContainer
	_active_list = get_node_or_null("%ActiveList") as VBoxContainer
	_completed_list = get_node_or_null("%CompletedList") as VBoxContainer
	_btn_corner_close = get_node_or_null("%BtnCornerClose") as Button
	if _btn_corner_close != null and not _btn_corner_close.pressed.is_connected(close_quests):
		_btn_corner_close.pressed.connect(close_quests)

func _on_language_changed(_locale: String) -> void:
	apply_localization()
	if visible:
		refresh_quests()

func apply_localization() -> void:
	if _title_label != null:
		_title_label.text = LocalizationManager.t("QST_JOURNAL_TITLE")
	if _tabs != null and _tabs.get_tab_count() >= 2:
		_tabs.set_tab_title(0, LocalizationManager.t("QST_TAB_ACTIVE"))
		_tabs.set_tab_title(1, LocalizationManager.t("QST_TAB_COMPLETED"))
	if _btn_corner_close != null:
		_btn_corner_close.tooltip_text = LocalizationManager.t("UI_CLOSE")

func open_quests(player: Player) -> void:
	if player == null or not is_instance_valid(player):
		return
	_player = player
	apply_localization()
	refresh_quests()
	show()
	UIPalette.animate_window_open(self)

func close_quests() -> void:
	hide()
	closed.emit()

func refresh_quests() -> void:
	if _player == null or not is_instance_valid(_player) or _player.quests == null:
		return
	var db: QuestDB = GameDB.quests
	if db == null:
		return

	_clear_children(_active_list)
	_clear_children(_completed_list)

	var active_ids: Array[String] = _player.quests.get_active_ids()
	var completed_ids: Array[String] = _player.quests.get_completed_ids()

	if _progress_label != null:
		_progress_label.text = LocalizationManager.tf("QST_JOURNAL_COUNTER", [active_ids.size(), completed_ids.size()])

	# 1. Активні квести (готові до здачі піднімаємо вгору)
	var ready_quests: Array[QuestData] = []
	var progress_quests: Array[QuestData] = []
	for qid: String in active_ids:
		var q: QuestData = db.get_quest(qid)
		if q == null:
			continue
		if _player.quests.get_quest_state(qid, _player) == QuestComponent.QuestState.READY:
			ready_quests.append(q)
		else:
			progress_quests.append(q)

	for q: QuestData in ready_quests:
		_active_list.add_child(_build_quest_card(q, QuestComponent.QuestState.READY))
	for q: QuestData in progress_quests:
		_active_list.add_child(_build_quest_card(q, QuestComponent.QuestState.IN_PROGRESS))

	if ready_quests.is_empty() and progress_quests.is_empty():
		_active_list.add_child(_build_empty_hint(LocalizationManager.t("QST_EMPTY_ACTIVE")))

	# 2. Завершені квести
	var shown_completed: int = 0
	for qid: String in completed_ids:
		var q: QuestData = db.get_quest(qid)
		if q != null:
			_completed_list.add_child(_build_quest_card(q, QuestComponent.QuestState.COMPLETED))
			shown_completed += 1
	if shown_completed == 0:
		_completed_list.add_child(_build_empty_hint(LocalizationManager.t("QST_EMPTY_COMPLETED")))

	UIPalette.apply_current_text_scale(self)

func _build_quest_card(q: QuestData, state: QuestComponent.QuestState) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(TEX_SUBPANEL):
		st.texture = load(TEX_SUBPANEL) as Texture2D
	st.texture_margin_left = 14.0
	st.texture_margin_right = 14.0
	st.texture_margin_top = 10.0
	st.texture_margin_bottom = 10.0
	st.content_margin_left = 16.0
	st.content_margin_right = 16.0
	st.content_margin_top = 12.0
	st.content_margin_bottom = 12.0
	if state == QuestComponent.QuestState.READY:
		st.modulate_color = Color(1.06, 0.98, 0.84, 0.90)
	elif state == QuestComponent.QuestState.COMPLETED:
		st.modulate_color = Color(0.86, 0.96, 0.88, 0.78)
	else:
		st.modulate_color = Color(0.95, 0.92, 0.88, 0.84)
	card.add_theme_stylebox_override("panel", st)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	# Шапка картки: Назва квесту + Бейдж статусу
	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	vbox.add_child(top_row)

	var title_lbl: Label = Label.new()
	title_lbl.text = q.title
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT if state == QuestComponent.QuestState.READY else UIPalette.TEXT_PRIMARY)
	top_row.add_child(title_lbl)

	var badge_lbl: Label = Label.new()
	badge_lbl.add_theme_font_size_override("font_size", 14)
	match state:
		QuestComponent.QuestState.READY:
			badge_lbl.text = "✦ " + LocalizationManager.t("QST_STATUS_READY")
			badge_lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
		QuestComponent.QuestState.COMPLETED:
			badge_lbl.text = "✓ " + LocalizationManager.t("QST_STATUS_DONE")
			badge_lbl.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE)
		_:
			badge_lbl.text = LocalizationManager.t("QST_STATUS_ACTIVE")
			badge_lbl.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	top_row.add_child(badge_lbl)

	# Опис + підказка кому здавати
	if not q.description.is_empty():
		var desc_lbl: Label = Label.new()
		desc_lbl.text = q.description
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 14)
		desc_lbl.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
		vbox.add_child(desc_lbl)

	# Ціль і прогрес
	var cur_qty: int = _player.quests.get_progress(q.id, _player)
	var obj_lbl: Label = Label.new()
	var turnin_name: String = _get_npc_display_name(q.turnin_npc_id)
	var obj_str: String = QuestComponent.format_objective_text(q, cur_qty)
	if state == QuestComponent.QuestState.READY:
		obj_lbl.text = "%s  —  %s" % [obj_str, LocalizationManager.tf("QST_TURNIN_TO_FMT", [turnin_name])]
		obj_lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	else:
		obj_lbl.text = obj_str
		obj_lbl.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE if state == QuestComponent.QuestState.COMPLETED else UIPalette.TEXT_PRIMARY)
	obj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	obj_lbl.add_theme_font_size_override("font_size", 15)
	vbox.add_child(obj_lbl)

	# Нагороди
	var rew_row: HBoxContainer = HBoxContainer.new()
	rew_row.add_theme_constant_override("separation", 10)
	vbox.add_child(rew_row)

	var rew_title: Label = Label.new()
	rew_title.text = LocalizationManager.t("QST_LABEL_REWARD") + ":"
	rew_title.add_theme_font_size_override("font_size", 14)
	rew_title.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	rew_row.add_child(rew_title)

	if q.reward_gold > 0:
		var gold_lbl: Label = Label.new()
		gold_lbl.text = LocalizationManager.tf("QST_REW_GOLD_FMT", [q.reward_gold])
		gold_lbl.add_theme_font_size_override("font_size", 14)
		gold_lbl.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
		rew_row.add_child(gold_lbl)

	if q.reward_xp > 0:
		var xp_lbl: Label = Label.new()
		xp_lbl.text = LocalizationManager.tf("QST_REW_XP_FMT", [q.reward_xp])
		xp_lbl.add_theme_font_size_override("font_size", 14)
		xp_lbl.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE)
		rew_row.add_child(xp_lbl)

	var item_db: ItemDB = GameDB.items
	if item_db != null:
		for rew: ItemQuantity in q.reward_items:
			var it: ItemData = item_db.create_item(rew.item_id, rew.quantity)
			if it == null:
				continue
			var item_chip: HBoxContainer = HBoxContainer.new()
			item_chip.add_theme_constant_override("separation", 5)
			rew_row.add_child(item_chip)

			var icon_bg: TextureRect = TextureRect.new()
			icon_bg.custom_minimum_size = Vector2(24.0, 24.0)
			icon_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_bg.stretch_mode = TextureRect.STRETCH_SCALE
			icon_bg.texture = ItemData.get_rarity_slot_texture(it.rarity)
			item_chip.add_child(icon_bg)

			var icon_img: TextureRect = TextureRect.new()
			icon_img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
			icon_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_img.texture = it.get_icon()
			icon_bg.add_child(icon_img)

			var it_lbl: Label = Label.new()
			it_lbl.text = "%s ×%d" % [it.get_localized_name(), rew.quantity]
			it_lbl.add_theme_font_size_override("font_size", 14)
			it_lbl.add_theme_color_override("font_color", ItemData.get_rarity_text_color(it.rarity))
			item_chip.add_child(it_lbl)

	return card

func _build_empty_hint(text_str: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text_str
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(0.0, 64.0)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	return lbl

func _get_npc_display_name(npc_id: String) -> String:
	if GameDB.npcs != null:
		var n: NpcData = GameDB.npcs.get_npc(npc_id)
		if n != null:
			return LocalizationManager.npc_name(n.id, n.npc_name)
	return npc_id

func _clear_children(container: Node) -> void:
	if container == null:
		return
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()
