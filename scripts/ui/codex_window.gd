extends Control
class_name CodexWindow

## Сигнал закриття вікна Кодексу
signal closed

const SCENE_PATH: String = "res://ui/codex_window.tscn"
const ALL_CATEGORY_KEY: String = "__all__"
const TEX_SUBPANEL: String = "res://ui/sprites/subpanel_ink.png"
const TEX_SLOT_FRAME: String = "res://ui/sprites/slot_ink.png"
const TEX_TAB_ACTIVE: String = "res://ui/sprites/tab_ink_active.png"
const TEX_TAB_INACTIVE: String = "res://ui/sprites/tab_ink_inactive.png"

var _player: Player = null
var _selected_category: String = ALL_CATEGORY_KEY

var _title_label: Label = null
var _progress_label: Label = null
var _bonuses_label: Label = null
var _status_label: Label = null
var _filter_bar: HBoxContainer = null
var _entries_list: VBoxContainer = null
var _btn_close: Button = null
var _btn_corner_close: Button = null
var _confirm_dialog: ConfirmDialog = null

## Створює екземпляр вікна зі сцени .tscn (із резервом на програмне створення)
static func instantiate_scene() -> CodexWindow:
	if ResourceLoader.exists(SCENE_PATH):
		var packed: PackedScene = load(SCENE_PATH) as PackedScene
		if packed != null:
			return packed.instantiate() as CodexWindow
	return CodexWindow.new()

func _ready() -> void:
	name = "CodexWindow"
	if not _bind_scene_nodes():
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		_build_ui()
	apply_localization()
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)
	hide()

func _bind_scene_nodes() -> bool:
	_title_label = get_node_or_null("%TitleLabel") as Label
	_progress_label = get_node_or_null("%ProgressLabel") as Label
	_bonuses_label = get_node_or_null("%BonusesLabel") as Label
	_status_label = get_node_or_null("%StatusLabel") as Label
	_filter_bar = get_node_or_null("%FilterBar") as HBoxContainer
	_entries_list = get_node_or_null("%EntriesList") as VBoxContainer
	_btn_close = get_node_or_null("%BtnClose") as Button
	_btn_corner_close = get_node_or_null("%BtnCornerClose") as Button
	_confirm_dialog = get_node_or_null("%ConfirmDialog") as ConfirmDialog
	if _title_label == null or _filter_bar == null or _entries_list == null:
		return false
	if _btn_close != null and not _btn_close.pressed.is_connected(close_codex):
		_btn_close.pressed.connect(close_codex)
	if _btn_corner_close != null and not _btn_corner_close.pressed.is_connected(close_codex):
		_btn_corner_close.pressed.connect(close_codex)
	if _confirm_dialog == null:
		_confirm_dialog = ConfirmDialog.instantiate_scene()
		add_child(_confirm_dialog)
	return true

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _on_language_changed(_locale: String) -> void:
	apply_localization()
	if visible:
		_rebuild_filters()
		refresh_codex()

func apply_localization() -> void:
	if _title_label != null:
		_title_label.text = LocalizationManager.t("CODEX_TITLE")
	if _btn_close != null:
		_btn_close.text = LocalizationManager.t("CODEX_CLOSE_BTN")
	if _btn_corner_close != null:
		_btn_corner_close.tooltip_text = LocalizationManager.t("CODEX_CLOSE_BTN")
	if _status_label != null:
		_status_label.text = LocalizationManager.t("CODEX_DEFAULT_STATUS")

func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(UIPalette.INK_DEEP, 0.70)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center_box: CenterContainer = CenterContainer.new()
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center_box)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(920.0, 660.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center_box.add_child(panel)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	panel.add_child(root_vbox)

	# Заголовок Кодексу + лічильник завершених колекцій + хрестик-клинки
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vbox.add_child(header)

	_title_label = Label.new()
	_title_label.text = LocalizationManager.t("CODEX_TITLE")
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIPalette.style_window_title(_title_label)
	header.add_child(_title_label)

	_progress_label = Label.new()
	_progress_label.text = "Завершено: 0 / 0"
	_progress_label.add_theme_font_size_override("font_size", 15)
	_progress_label.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	header.add_child(_progress_label)

	var header_close_pad: Control = Control.new()
	header_close_pad.custom_minimum_size = Vector2(24.0, 0.0)
	header_close_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(header_close_pad)

	root_vbox.add_child(HSeparator.new())

	# Блок активних перманентних бонусів у рваній підкладці
	var bonus_banner: PanelContainer = PanelContainer.new()
	bonus_banner.add_theme_stylebox_override("panel", _make_subpanel_style(Color(0.95, 1.05, 0.92, 0.72), 14.0, 10.0, 12.0, 8.0))
	root_vbox.add_child(bonus_banner)

	var banner_vbox: VBoxContainer = VBoxContainer.new()
	banner_vbox.add_theme_constant_override("separation", 4)
	bonus_banner.add_child(banner_vbox)

	_bonuses_label = Label.new()
	_bonuses_label.text = "Активні перманентні бонуси: поки що немає (здавай предмети нижче!)"
	_bonuses_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bonuses_label.add_theme_font_size_override("font_size", 14)
	_bonuses_label.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE)
	banner_vbox.add_child(_bonuses_label)

	_status_label = Label.new()
	_status_label.text = "Реєструй знайдені предмети й дублікати назавжди, щоб підсилити характеристики персонажа."
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 15)
	_status_label.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	banner_vbox.add_child(_status_label)

	# Панель фільтрів за категоріями (Ink-Wash вкладки)
	var filter_scroll: ScrollContainer = ScrollContainer.new()
	filter_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	filter_scroll.custom_minimum_size = Vector2(0.0, 44.0)
	root_vbox.add_child(filter_scroll)

	_filter_bar = HBoxContainer.new()
	_filter_bar.add_theme_constant_override("separation", 6)
	filter_scroll.add_child(_filter_bar)

	# Прокручуваний список карток колекцій
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(scroll)

	var list_margin: MarginContainer = MarginContainer.new()
	list_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_margin.add_theme_constant_override("margin_right", 8)
	scroll.add_child(list_margin)

	_entries_list = VBoxContainer.new()
	_entries_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entries_list.add_theme_constant_override("separation", 10)
	list_margin.add_child(_entries_list)

	# Нижня кнопка закриття
	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	root_vbox.add_child(footer)

	_btn_close = Button.new()
	_btn_close.text = LocalizationManager.t("CODEX_CLOSE_BTN")
	_btn_close.custom_minimum_size = Vector2(210.0, 44.0)
	_btn_close.focus_mode = Control.FOCUS_NONE
	_btn_close.pressed.connect(close_codex)
	footer.add_child(_btn_close)

	_btn_corner_close = UIPalette.attach_corner_close_button(panel, close_codex, 26.0, 10.0, 10.0, LocalizationManager.t("CODEX_CLOSE_BTN"))

	_confirm_dialog = ConfirmDialog.new()
	add_child(_confirm_dialog)

## Відкриття вікна Кодексу для активного гравця
func open_codex(player: Player) -> void:
	if player == null or not is_instance_valid(player):
		return
	_player = player
	_selected_category = ALL_CATEGORY_KEY
	apply_localization()
	_rebuild_filters()
	refresh_codex()
	show()

func handle_cancel_input() -> bool:
	if _confirm_dialog != null and _confirm_dialog.visible:
		_confirm_dialog.close_dialog()
		return true
	return false

func close_codex() -> void:
	if _confirm_dialog != null:
		_confirm_dialog.close_dialog()
	hide()
	closed.emit()

func _rebuild_filters() -> void:
	_clear_children(_filter_bar)
	var db: CodexDB = CodexDB.get_instance()
	var categories: Array[String] = [ALL_CATEGORY_KEY]
	if db != null:
		for cat: String in db.get_categories():
			categories.append(cat)

	for cat_raw: String in categories:
		var is_active: bool = (cat_raw == _selected_category)
		var btn: Button = Button.new()
		btn.text = LocalizationManager.t("UI_ALL") if cat_raw == ALL_CATEGORY_KEY else LocalizationManager.codex_category(cat_raw)
		btn.custom_minimum_size = Vector2(118.0, 38.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 15)

		var st_norm: StyleBoxTexture = _make_tab_style(TEX_TAB_ACTIVE if is_active else TEX_TAB_INACTIVE, Color.WHITE)
		var st_hov: StyleBoxTexture = _make_tab_style(TEX_TAB_ACTIVE, Color.WHITE if is_active else Color(0.92, 0.88, 0.82, 0.82))
		btn.add_theme_stylebox_override("normal", st_norm)
		btn.add_theme_stylebox_override("hover", st_hov)
		btn.add_theme_stylebox_override("pressed", st_norm)
		btn.add_theme_stylebox_override("focus", st_hov)
		btn.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT if is_active else UIPalette.TEXT_SECONDARY)

		btn.pressed.connect(_on_category_selected.bind(cat_raw))
		_filter_bar.add_child(btn)

func _on_category_selected(category_name: String) -> void:
	_selected_category = category_name
	_rebuild_filters()
	refresh_codex()

## Повне оновлення всіх карток Кодексу та активних бонусів
func refresh_codex() -> void:
	if _player == null or not is_instance_valid(_player) or _player.codex == null:
		return

	var db: CodexDB = CodexDB.get_instance()
	var item_db: Node = get_node_or_null("/root/ItemDB")
	if db == null:
		return

	var all_entries: Array[Dictionary] = db.get_all_entries()
	var completed_cnt: int = _player.codex.get_completed_count()
	_progress_label.text = LocalizationManager.tf("CODEX_PROGRESS_FMT", [completed_cnt, all_entries.size()])

	var active_bonuses: Array[String] = _player.codex.get_active_bonus_labels()
	if active_bonuses.is_empty():
		_bonuses_label.text = LocalizationManager.t("CODEX_ACTIVE_NONE")
	else:
		_bonuses_label.text = LocalizationManager.tf("CODEX_ACTIVE_FMT", ["  •  ".join(active_bonuses)])

	_clear_children(_entries_list)

	for entry: Dictionary in all_entries:
		var cat: String = str(entry.get("category", ""))
		if _selected_category != ALL_CATEGORY_KEY and cat != _selected_category:
			continue
		_build_collection_card(entry, item_db)

func _build_collection_card(entry: Dictionary, item_db: Node) -> void:
	var cid: String = str(entry.get("id", ""))
	var title: String = LocalizationManager.codex_title(cid, str(entry.get("title", "")))
	var category: String = LocalizationManager.codex_category(str(entry.get("category", "")))
	var bonus_label: String = LocalizationManager.codex_bonus(cid, str(entry.get("bonus_label", "")))
	var is_done: bool = _player.codex.is_collection_completed(cid)

	var card: PanelContainer = PanelContainer.new()
	var card_tint: Color = Color(0.68, 1.05, 0.74, 0.92) if is_done else Color(0.95, 0.92, 0.88, 0.88)
	card.add_theme_stylebox_override("panel", _make_subpanel_style(card_tint, 16.0, 12.0, 14.0, 12.0))
	_entries_list.add_child(card)

	var card_vbox: VBoxContainer = VBoxContainer.new()
	card_vbox.add_theme_constant_override("separation", 8)
	card.add_child(card_vbox)

	# Заголовок картки + Нагорода
	var top_row: HBoxContainer = HBoxContainer.new()
	card_vbox.add_child(top_row)

	var title_lbl: Label = Label.new()
	title_lbl.text = "[%s] %s" % [category, title]
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 17)
	title_lbl.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE if is_done else UIPalette.TEXT_PRIMARY)
	top_row.add_child(title_lbl)

	var bonus_lbl: Label = Label.new()
	bonus_lbl.text = LocalizationManager.tf("CODEX_BONUS_ACTIVE", [bonus_label]) if is_done else LocalizationManager.tf("CODEX_BONUS_LOCKED", [bonus_label])
	bonus_lbl.add_theme_font_size_override("font_size", 15)
	bonus_lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT if is_done else UIPalette.GOLD_ANTIQUE)
	top_row.add_child(bonus_lbl)

	card_vbox.add_child(HSeparator.new())

	# Рядки потрібних предметів
	var req_items: Array = entry.get("required_items", []) as Array
	for req_var: Variant in req_items:
		if not (req_var is Dictionary):
			continue
		var req: Dictionary = req_var as Dictionary
		var item_id: String = str(req.get("item_id", ""))
		var target_qty: int = int(req.get("qty", 1))
		var reg_qty: int = _player.codex.get_registered_qty(cid, item_id)
		var slot_done: bool = reg_qty >= target_qty
		var in_bag: int = _player.count_item_by_id(item_id)

		var item_preview: ItemData = null
		if item_db != null and item_db.has_method("create_item"):
			var created: Variant = item_db.call("create_item", item_id, 1)
			if created is ItemData:
				item_preview = created as ItemData

		var item_row: HBoxContainer = HBoxContainer.new()
		item_row.add_theme_constant_override("separation", 10)
		card_vbox.add_child(item_row)

		var icon_frame: PanelContainer = _create_item_icon_frame(item_preview)
		item_row.add_child(icon_frame)

		var item_name: String = item_preview.get_localized_name() if item_preview != null else LocalizationManager.item_name(item_id, item_id)
		var item_lbl: Label = Label.new()
		item_lbl.text = LocalizationManager.tf("CODEX_ITEM_ROW_FMT", [item_name, reg_qty, target_qty, in_bag])
		item_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_lbl.add_theme_font_size_override("font_size", 14)
		var item_color: Color = UIPalette.STAT_POSITIVE if slot_done else (
			ItemActionCard.get_rarity_color(item_preview.rarity) if item_preview != null else UIPalette.TEXT_PRIMARY
		)
		item_lbl.add_theme_color_override("font_color", item_color)
		item_row.add_child(item_lbl)

		var btn_reg: Button = Button.new()
		btn_reg.custom_minimum_size = Vector2(158.0, 40.0)
		btn_reg.focus_mode = Control.FOCUS_NONE
		if slot_done:
			btn_reg.text = LocalizationManager.t("CODEX_BTN_DONE")
			btn_reg.disabled = true
		else:
			var can_submit: int = mini(target_qty - reg_qty, in_bag)
			btn_reg.text = LocalizationManager.tf("CODEX_BTN_SUBMIT", [can_submit]) if can_submit > 0 else LocalizationManager.t("CODEX_BTN_MISSING")
			btn_reg.disabled = can_submit <= 0
			btn_reg.pressed.connect(_on_register_pressed.bind(cid, item_id, item_name))
		item_row.add_child(btn_reg)
	UIPalette.apply_current_text_scale(_entries_list)

func _create_item_icon_frame(item: ItemData) -> PanelContainer:
	var frame: PanelContainer = PanelContainer.new()
	frame.custom_minimum_size = Vector2(46.0, 46.0)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var st: StyleBoxTexture = StyleBoxTexture.new()
	var rarity_tex: Texture2D = ItemData.get_rarity_slot_texture(item.rarity) if item != null else null
	if rarity_tex != null:
		st.texture = rarity_tex
		st.modulate_color = Color.WHITE
	elif ResourceLoader.exists(TEX_SLOT_FRAME):
		st.texture = load(TEX_SLOT_FRAME) as Texture2D
		if item != null:
			st.modulate_color = Color.WHITE.lerp(ItemData.get_rarity_border_color(item.rarity), 0.40)
	st.texture_margin_left = 5.0
	st.texture_margin_right = 5.0
	st.texture_margin_top = 5.0
	st.texture_margin_bottom = 5.0
	st.content_margin_left = 2.0
	st.content_margin_right = 2.0
	st.content_margin_top = 2.0
	st.content_margin_bottom = 2.0
	frame.add_theme_stylebox_override("panel", st)

	var icon: TextureRect = TextureRect.new()
	icon.texture = item.icon if item != null else null
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(icon)
	return frame

func _make_subpanel_style(tint: Color, m_h: float, m_v: float, pad_h: float, pad_v: float) -> StyleBoxTexture:
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(TEX_SUBPANEL):
		st.texture = load(TEX_SUBPANEL) as Texture2D
	st.texture_margin_left = m_h
	st.texture_margin_right = m_h
	st.texture_margin_top = m_v
	st.texture_margin_bottom = m_v
	st.content_margin_left = pad_h
	st.content_margin_right = pad_h
	st.content_margin_top = pad_v
	st.content_margin_bottom = pad_v
	st.modulate_color = tint
	return st

func _make_tab_style(tex_path: String, tint: Color) -> StyleBoxTexture:
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(tex_path):
		st.texture = load(tex_path) as Texture2D
	st.texture_margin_left = 12.0
	st.texture_margin_right = 12.0
	st.texture_margin_top = 8.0
	st.texture_margin_bottom = 8.0
	st.content_margin_left = 12.0
	st.content_margin_right = 12.0
	st.content_margin_top = 4.0
	st.content_margin_bottom = 4.0
	st.modulate_color = tint
	return st

func _on_register_pressed(codex_id: String, item_id: String, item_name: String) -> void:
	if _player == null or _player.codex == null:
		return
	if _confirm_dialog != null:
		_confirm_dialog.open_confirm(
			LocalizationManager.t("CODEX_CONFIRM_TITLE"),
			LocalizationManager.tf("CODEX_CONFIRM_BODY", [item_name]),
			LocalizationManager.t("CODEX_CONFIRM_BTN"),
			_execute_register.bind(codex_id, item_id, item_name),
			LocalizationManager.t("UI_CANCEL"),
			false
		)
		return
	_execute_register(codex_id, item_id, item_name)

func _execute_register(codex_id: String, item_id: String, item_name: String) -> void:
	if _player == null or _player.codex == null:
		return
	var submitted: int = _player.codex.register_item(codex_id, item_id, _player)
	if submitted > 0:
		if _player.codex.is_collection_completed(codex_id):
			var db: CodexDB = CodexDB.get_instance()
			var entry: Dictionary = db.get_entry(codex_id) if db != null else {}
			var loc_bonus: String = LocalizationManager.codex_bonus(codex_id, str(entry.get("bonus_label", "")))
			_set_status(LocalizationManager.tf("CODEX_STATUS_DONE", [loc_bonus]), UIPalette.GOLD_BRIGHT)
		else:
			_set_status(LocalizationManager.tf("CODEX_STATUS_REG", [item_name, submitted]), UIPalette.STAT_POSITIVE)
		refresh_codex()

func _set_status(msg: String, color: Color) -> void:
	if _status_label != null:
		_status_label.text = msg
		_status_label.add_theme_color_override("font_color", color)

func _clear_children(container: Node) -> void:
	for child: Node in container.get_children():
		child.queue_free()
