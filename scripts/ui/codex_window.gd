extends Control
class_name CodexWindow

## Сигнал закриття вікна Кодексу
signal closed

const ALL_CATEGORY: String = "Усі"

var _player: Player = null
var _selected_category: String = ALL_CATEGORY

var _progress_label: Label = null
var _bonuses_label: Label = null
var _status_label: Label = null
var _filter_bar: HBoxContainer = null
var _entries_list: VBoxContainer = null

func _ready() -> void:
	name = "CodexWindow"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	hide()

func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.0, 0.0, 0.0, 0.62)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center_box: CenterContainer = CenterContainer.new()
	center_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center_box)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(900.0, 640.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.11, 0.96)
	style.border_color = Color(0.78, 0.66, 0.30, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	center_box.add_child(panel)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	panel.add_child(root_vbox)

	# Заголовок Кодексу + лічильник завершених колекцій
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_vbox.add_child(header)

	var title: Label = Label.new()
	title.text = "КОДЕКС / КОЛЕКЦІЯ ПРЕДМЕТІВ"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color(0.96, 0.82, 0.38))
	header.add_child(title)

	_progress_label = Label.new()
	_progress_label.text = "Завершено: 0 / 0"
	_progress_label.add_theme_font_size_override("font_size", 16)
	_progress_label.add_theme_color_override("font_color", Color(0.65, 0.94, 0.72))
	header.add_child(_progress_label)

	var close_x: Button = Button.new()
	close_x.text = "X"
	close_x.custom_minimum_size = Vector2(40.0, 40.0)
	close_x.pressed.connect(close_codex)
	header.add_child(close_x)

	# Активні перманентні бонуси
	_bonuses_label = Label.new()
	_bonuses_label.text = "Активні перманентні бонуси: поки що немає (здавай предмети нижче!)"
	_bonuses_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bonuses_label.add_theme_font_size_override("font_size", 14)
	_bonuses_label.add_theme_color_override("font_color", Color(0.55, 0.95, 0.62))
	root_vbox.add_child(_bonuses_label)

	# Рядок статусу реєстрації
	_status_label = Label.new()
	_status_label.text = "Реєструй знайдені предмети й дублікати назавжди, щоб підсилити характеристики Козака."
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", Color(0.76, 0.84, 0.94))
	root_vbox.add_child(_status_label)

	# Панель фільтрів за категоріями
	var filter_scroll: ScrollContainer = ScrollContainer.new()
	filter_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	filter_scroll.custom_minimum_size = Vector2(0.0, 46.0)
	root_vbox.add_child(filter_scroll)

	_filter_bar = HBoxContainer.new()
	_filter_bar.add_theme_constant_override("separation", 8)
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

	var btn_close: Button = Button.new()
	btn_close.text = "Закрити Кодекс [K]"
	btn_close.custom_minimum_size = Vector2(200.0, 44.0)
	btn_close.pressed.connect(close_codex)
	footer.add_child(btn_close)

## Відкриття вікна Кодексу для активного гравця
func open_codex(player: Player) -> void:
	if player == null or not is_instance_valid(player):
		return
	_player = player
	_selected_category = ALL_CATEGORY
	_rebuild_filters()
	refresh_codex()
	show()

func close_codex() -> void:
	hide()
	closed.emit()

func _rebuild_filters() -> void:
	_clear_children(_filter_bar)
	var db: CodexDB = CodexDB.get_instance()
	var categories: Array[String] = [ALL_CATEGORY]
	if db != null:
		for cat: String in db.get_categories():
			categories.append(cat)

	for cat_name: String in categories:
		var btn: Button = Button.new()
		btn.text = cat_name
		btn.custom_minimum_size = Vector2(110.0, 38.0)
		btn.toggle_mode = true
		btn.button_pressed = (cat_name == _selected_category)
		btn.pressed.connect(_on_category_selected.bind(cat_name))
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
	_progress_label.text = "Завершено: %d / %d" % [completed_cnt, all_entries.size()]

	var active_bonuses: Array[String] = _player.codex.get_active_bonus_labels()
	if active_bonuses.is_empty():
		_bonuses_label.text = "Активні перманентні бонуси: поки що немає"
	else:
		_bonuses_label.text = "Активні перманентні бонуси: " + "  •  ".join(active_bonuses)

	_clear_children(_entries_list)

	for entry: Dictionary in all_entries:
		var cat: String = str(entry.get("category", ""))
		if _selected_category != ALL_CATEGORY and cat != _selected_category:
			continue
		_build_collection_card(entry, item_db)

func _build_collection_card(entry: Dictionary, item_db: Node) -> void:
	var cid: String = str(entry.get("id", ""))
	var title: String = str(entry.get("title", ""))
	var category: String = str(entry.get("category", ""))
	var bonus_label: String = str(entry.get("bonus_label", ""))
	var is_done: bool = _player.codex.is_collection_completed(cid)

	var card: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.16, 0.12, 0.94) if is_done else Color(0.12, 0.13, 0.16, 0.92)
	style.border_color = Color(0.45, 0.92, 0.52, 0.95) if is_done else Color(0.36, 0.33, 0.28, 0.88)
	style.set_border_width_all(2 if is_done else 1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", style)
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
	title_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.62) if is_done else Color(0.95, 0.88, 0.72))
	top_row.add_child(title_lbl)

	var bonus_lbl: Label = Label.new()
	bonus_lbl.text = ("✓ АКТИВНО: " + bonus_label) if is_done else ("Бонус: " + bonus_label)
	bonus_lbl.add_theme_font_size_override("font_size", 15)
	bonus_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.30) if is_done else Color(0.65, 0.88, 1.0))
	top_row.add_child(bonus_lbl)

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

		var icon: TextureRect = TextureRect.new()
		icon.texture = item_preview.icon if item_preview != null else null
		icon.custom_minimum_size = Vector2(38.0, 38.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		item_row.add_child(icon)

		var item_name: String = item_preview.name if item_preview != null else item_id
		var item_lbl: Label = Label.new()
		item_lbl.text = "%s — здано: %d / %d   (у сумці: %d)" % [item_name, reg_qty, target_qty, in_bag]
		item_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_lbl.add_theme_font_size_override("font_size", 14)
		var item_color: Color = Color(0.55, 0.96, 0.62) if slot_done else (
			ItemActionCard.get_rarity_color(item_preview.rarity) if item_preview != null else Color.WHITE
		)
		item_lbl.add_theme_color_override("font_color", item_color)
		item_row.add_child(item_lbl)

		var btn_reg: Button = Button.new()
		btn_reg.custom_minimum_size = Vector2(150.0, 40.0)
		if slot_done:
			btn_reg.text = "Зареєстровано ✓"
			btn_reg.disabled = true
		else:
			var can_submit: int = mini(target_qty - reg_qty, in_bag)
			btn_reg.text = ("Здати (+%d)" % can_submit) if can_submit > 0 else "Немає в сумці"
			btn_reg.disabled = can_submit <= 0
			btn_reg.pressed.connect(_on_register_pressed.bind(cid, item_id, item_name))
		item_row.add_child(btn_reg)

func _on_register_pressed(codex_id: String, item_id: String, item_name: String) -> void:
	if _player == null or _player.codex == null:
		return
	var submitted: int = _player.codex.register_item(codex_id, item_id, _player)
	if submitted > 0:
		if _player.codex.is_collection_completed(codex_id):
			var db: CodexDB = CodexDB.get_instance()
			var entry: Dictionary = db.get_entry(codex_id) if db != null else {}
			_set_status("КОЛЕКЦІЮ ЗАВЕРШЕНО! Отримано перманентний бонус: %s!" % str(entry.get("bonus_label", "")), Color(1.0, 0.88, 0.30))
		else:
			_set_status("Зареєстровано в Кодекс: %s x%d." % [item_name, submitted], Color(0.55, 1.0, 0.62))
		refresh_codex()

func _set_status(msg: String, color: Color) -> void:
	if _status_label != null:
		_status_label.text = msg
		_status_label.add_theme_color_override("font_color", color)

func _clear_children(container: Node) -> void:
	for child: Node in container.get_children():
		child.queue_free()
