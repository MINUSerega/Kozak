extends HBoxContainer
class_name ItemActionCard

## Сигнали дій гравця з вибраним предметом (універсальні для ПК та сенсорних екранів)
signal equip_requested(slot_index: int)
signal unequip_requested(slot_type: int)
signal use_requested(slot_index: int)
signal hotbar_assign_requested(slot_index: int)
signal drop_requested(slot_index: int)
signal card_closed

const SCENE_PATH: String = "res://ui/item_action_card.tscn"
const TEX_BADGE_EQUIPPED: String = "res://ui/sprites/badge_equipped_ink.png"
const TEX_CARD_HEADER: String = "res://ui/sprites/card_header_ink.png"
const TEX_SLOT_FRAME: String = "res://ui/sprites/slot_ink.png"

var _current_slot_index: int = -1
var _current_equipped_slot: int = -1
var _current_item: ItemData = null

# Ліва картка порівняння ("Споряджено")
var _equipped_panel: PanelContainer = null
var _eq_badge_label: Label = null
var _eq_header_panel: PanelContainer = null
var _eq_header_style: StyleBoxTexture = null
var _eq_icon_frame: PanelContainer = null
var _eq_icon_style: StyleBoxTexture = null
var _eq_icon_rect: TextureRect = null
var _eq_enchant_label: Label = null
var _eq_title_label: Label = null
var _eq_slot_label: Label = null
var _eq_rarity_label: Label = null
var _eq_stats_vbox: VBoxContainer = null
var _eq_price_label: Label = null
var _eq_desc_label: Label = null

# Права (основна) картка обраного предмета в інвентарі
var _main_panel: PanelContainer = null
var _main_header_panel: PanelContainer = null
var _main_header_style: StyleBoxTexture = null
var _main_icon_frame: PanelContainer = null
var _main_icon_style: StyleBoxTexture = null
var _icon_rect: TextureRect = null
var _main_enchant_label: Label = null
var _title_label: Label = null
var _slot_label: Label = null
var _rarity_label: Label = null
var _eq_stats_sep: HSeparator = null
var _eq_desc_sep: HSeparator = null
var _main_stats_sep: HSeparator = null
var _main_desc_sep: HSeparator = null
var _stats_vbox: VBoxContainer = null
var _price_label: Label = null
var _desc_label: Label = null
var _touch_actions_sep: HSeparator = null
var _touch_actions_box: VBoxContainer = null
var _btn_primary: Button = null
var _btn_hotbar: Button = null
var _btn_drop: Button = null
var _btn_corner_close: Button = null

## Створює екземпляр картки зі сцени .tscn (із резервом на програмне створення)
static func instantiate_scene() -> ItemActionCard:
	if ResourceLoader.exists(SCENE_PATH):
		var packed: PackedScene = load(SCENE_PATH) as PackedScene
		if packed != null:
			return packed.instantiate() as ItemActionCard
	return ItemActionCard.new()

func _ready() -> void:
	name = "ItemActionCard"
	if not _bind_scene_nodes():
		# Сам контейнер прозорий для кліків, щоб порожня ліва частина (коли немає порівняння) не блокувала гру
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		alignment = BoxContainer.ALIGNMENT_END
		size_flags_horizontal = Control.SIZE_SHRINK_END
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_theme_constant_override("separation", -6)
		_build_layout()
	hide()

func _bind_scene_nodes() -> bool:
	_equipped_panel = get_node_or_null("%EquippedPanel") as PanelContainer
	_eq_badge_label = get_node_or_null("%EqBadgeLabel") as Label
	_eq_header_panel = get_node_or_null("%EqHeaderPanel") as PanelContainer
	_eq_icon_frame = get_node_or_null("%EqIconFrame") as PanelContainer
	_eq_icon_rect = get_node_or_null("%EqIconRect") as TextureRect
	_eq_enchant_label = get_node_or_null("%EqEnchantLabel") as Label
	_eq_title_label = get_node_or_null("%EqTitleLabel") as Label
	_eq_slot_label = get_node_or_null("%EqSlotLabel") as Label
	_eq_rarity_label = get_node_or_null("%EqRarityLabel") as Label
	_eq_stats_sep = get_node_or_null("%EqStatsSep") as HSeparator
	_eq_stats_vbox = get_node_or_null("%EqStatsVBox") as VBoxContainer
	_eq_desc_sep = get_node_or_null("%EqDescSep") as HSeparator
	_eq_desc_label = get_node_or_null("%EqDescLabel") as Label
	_eq_price_label = get_node_or_null("%EqPriceLabel") as Label

	_main_panel = get_node_or_null("%MainPanel") as PanelContainer
	_main_header_panel = get_node_or_null("%MainHeaderPanel") as PanelContainer
	_main_icon_frame = get_node_or_null("%MainIconFrame") as PanelContainer
	_icon_rect = get_node_or_null("%MainIconRect") as TextureRect
	_main_enchant_label = get_node_or_null("%MainEnchantLabel") as Label
	_title_label = get_node_or_null("%MainTitleLabel") as Label
	_slot_label = get_node_or_null("%MainSlotLabel") as Label
	_rarity_label = get_node_or_null("%MainRarityLabel") as Label
	_main_stats_sep = get_node_or_null("%MainStatsSep") as HSeparator
	_stats_vbox = get_node_or_null("%MainStatsVBox") as VBoxContainer
	_main_desc_sep = get_node_or_null("%MainDescSep") as HSeparator
	_desc_label = get_node_or_null("%MainDescLabel") as Label
	_price_label = get_node_or_null("%MainPriceLabel") as Label
	_touch_actions_sep = get_node_or_null("%TouchActionsSep") as HSeparator
	_touch_actions_box = get_node_or_null("%TouchActionsBox") as VBoxContainer
	_btn_primary = get_node_or_null("%BtnPrimary") as Button
	_btn_drop = get_node_or_null("%BtnDrop") as Button
	_btn_corner_close = get_node_or_null("%BtnCornerClose") as Button

	if _equipped_panel == null or _main_panel == null or _title_label == null or _stats_vbox == null:
		return false

	# Унікальні копії StyleBoxTexture для динамічного фарбування шапки й слота під рідкісність предмета
	_eq_header_style = _make_rarity_header_style(ItemData.Rarity.COMMON)
	if _eq_header_panel != null:
		_eq_header_panel.add_theme_stylebox_override("panel", _eq_header_style)
	_eq_icon_style = _make_icon_frame_style(ItemData.Rarity.COMMON)
	if _eq_icon_frame != null:
		_eq_icon_frame.add_theme_stylebox_override("panel", _eq_icon_style)
	_main_header_style = _make_rarity_header_style(ItemData.Rarity.COMMON)
	if _main_header_panel != null:
		_main_header_panel.add_theme_stylebox_override("panel", _main_header_style)
	_main_icon_style = _make_icon_frame_style(ItemData.Rarity.COMMON)
	if _main_icon_frame != null:
		_main_icon_frame.add_theme_stylebox_override("panel", _main_icon_style)

	if _btn_primary != null and not _btn_primary.pressed.is_connected(_on_primary_pressed):
		_btn_primary.pressed.connect(_on_primary_pressed)
	_ensure_hotbar_button()
	if _btn_drop != null and not _btn_drop.pressed.is_connected(_on_drop_pressed):
		_btn_drop.pressed.connect(_on_drop_pressed)
	if _btn_corner_close != null and not _btn_corner_close.pressed.is_connected(_on_close_pressed):
		_btn_corner_close.pressed.connect(_on_close_pressed)
	return true

## Встановлює відступ між карткою порівняння («Споряджено») та основною карткою предмета
func set_card_gap(gap_px: int) -> void:
	add_theme_constant_override("separation", gap_px)

func _build_layout() -> void:
	_build_equipped_comparison_panel()
	_build_main_item_panel()

func _build_equipped_comparison_panel() -> void:
	_equipped_panel = PanelContainer.new()
	_equipped_panel.custom_minimum_size = Vector2(318.0, 0.0)
	_equipped_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_equipped_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_equipped_panel.visible = false
	add_child(_equipped_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_equipped_panel.add_child(vbox)

	# Рвана бронзова стрічка "✦ СПОРЯДЖЕНО" зверху картки порівняння
	var badge_panel: PanelContainer = PanelContainer.new()
	var badge_style: StyleBox = _make_badge_ribbon_style()
	badge_panel.add_theme_stylebox_override("panel", badge_style)
	vbox.add_child(badge_panel)

	_eq_badge_label = Label.new()
	_eq_badge_label.text = LocalizationManager.t("CARD_EQUIPPED_BADGE")
	_eq_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_eq_badge_label.add_theme_font_size_override("font_size", 14)
	_eq_badge_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
	badge_panel.add_child(_eq_badge_label)

	# Рвана акварельно-тушева шапка рідкісності
	_eq_header_panel = PanelContainer.new()
	_eq_header_style = _make_rarity_header_style(ItemData.Rarity.COMMON)
	_eq_header_panel.add_theme_stylebox_override("panel", _eq_header_style)
	vbox.add_child(_eq_header_panel)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	_eq_header_panel.add_child(header)

	_eq_icon_frame = PanelContainer.new()
	_eq_icon_frame.custom_minimum_size = Vector2(54.0, 54.0)
	_eq_icon_frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_eq_icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_eq_icon_style = _make_icon_frame_style(ItemData.Rarity.COMMON)
	_eq_icon_frame.add_theme_stylebox_override("panel", _eq_icon_style)
	header.add_child(_eq_icon_frame)

	var eq_icon_overlay: Control = Control.new()
	eq_icon_overlay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eq_icon_overlay.size_flags_vertical = Control.SIZE_EXPAND_FILL
	eq_icon_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eq_icon_frame.add_child(eq_icon_overlay)

	_eq_icon_rect = TextureRect.new()
	_eq_icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eq_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_eq_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_eq_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eq_icon_overlay.add_child(_eq_icon_rect)

	_eq_enchant_label = _create_enchant_badge_label()
	eq_icon_overlay.add_child(_eq_enchant_label)

	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_box.add_theme_constant_override("separation", 3)
	header.add_child(title_box)

	_eq_title_label = Label.new()
	_eq_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_eq_title_label.add_theme_font_size_override("font_size", 17)
	title_box.add_child(_eq_title_label)

	var sub_row: HBoxContainer = HBoxContainer.new()
	title_box.add_child(sub_row)

	_eq_slot_label = Label.new()
	_eq_slot_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eq_slot_label.add_theme_font_size_override("font_size", 14)
	_eq_slot_label.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	sub_row.add_child(_eq_slot_label)

	_eq_rarity_label = Label.new()
	_eq_rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_eq_rarity_label.add_theme_font_size_override("font_size", 14)
	sub_row.add_child(_eq_rarity_label)

	_eq_stats_sep = HSeparator.new()
	vbox.add_child(_eq_stats_sep)

	_eq_stats_vbox = VBoxContainer.new()
	_eq_stats_vbox.add_theme_constant_override("separation", 4)
	vbox.add_child(_eq_stats_vbox)

	_eq_desc_sep = HSeparator.new()
	vbox.add_child(_eq_desc_sep)

	_eq_desc_label = Label.new()
	_eq_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_eq_desc_label.add_theme_font_size_override("font_size", 15)
	_eq_desc_label.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	vbox.add_child(_eq_desc_label)

	_eq_price_label = Label.new()
	_eq_price_label.add_theme_font_size_override("font_size", 15)
	_eq_price_label.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	vbox.add_child(_eq_price_label)

func _build_main_item_panel() -> void:
	_main_panel = PanelContainer.new()
	_main_panel.custom_minimum_size = Vector2(326.0, 0.0)
	_main_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_main_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_main_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_main_panel.add_child(vbox)

	# Рвана шапка рідкісності з безрамковим хрестиком-клинками закриття
	_main_header_panel = PanelContainer.new()
	_main_header_style = _make_rarity_header_style(ItemData.Rarity.COMMON)
	_main_header_panel.add_theme_stylebox_override("panel", _main_header_style)
	vbox.add_child(_main_header_panel)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	_main_header_panel.add_child(header)

	_main_icon_frame = PanelContainer.new()
	_main_icon_frame.custom_minimum_size = Vector2(54.0, 54.0)
	_main_icon_frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_main_icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_main_icon_style = _make_icon_frame_style(ItemData.Rarity.COMMON)
	_main_icon_frame.add_theme_stylebox_override("panel", _main_icon_style)
	header.add_child(_main_icon_frame)

	var main_icon_overlay: Control = Control.new()
	main_icon_overlay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_icon_overlay.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_icon_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main_icon_frame.add_child(main_icon_overlay)

	_icon_rect = TextureRect.new()
	_icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_icon_overlay.add_child(_icon_rect)

	_main_enchant_label = _create_enchant_badge_label()
	main_icon_overlay.add_child(_main_enchant_label)

	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_box.add_theme_constant_override("separation", 3)
	header.add_child(title_box)

	var top_title_row: HBoxContainer = HBoxContainer.new()
	top_title_row.add_theme_constant_override("separation", 6)
	title_box.add_child(top_title_row)

	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.add_theme_font_size_override("font_size", 17)
	top_title_row.add_child(_title_label)

	# Невеликий правий запас, щоб довгі назви не наїжджали на кутовий хрестик закриття
	var title_right_pad: Control = Control.new()
	title_right_pad.custom_minimum_size = Vector2(18.0, 0.0)
	title_right_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_title_row.add_child(title_right_pad)

	var sub_row: HBoxContainer = HBoxContainer.new()
	title_box.add_child(sub_row)

	_slot_label = Label.new()
	_slot_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slot_label.add_theme_font_size_override("font_size", 14)
	_slot_label.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	sub_row.add_child(_slot_label)

	_rarity_label = Label.new()
	_rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rarity_label.add_theme_font_size_override("font_size", 14)
	sub_row.add_child(_rarity_label)

	_main_stats_sep = HSeparator.new()
	vbox.add_child(_main_stats_sep)

	# Таблиця характеристик із кольоровим порівнянням
	_stats_vbox = VBoxContainer.new()
	_stats_vbox.add_theme_constant_override("separation", 4)
	vbox.add_child(_stats_vbox)

	_main_desc_sep = HSeparator.new()
	vbox.add_child(_main_desc_sep)

	_desc_label = Label.new()
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.add_theme_font_size_override("font_size", 15)
	_desc_label.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	vbox.add_child(_desc_label)

	_price_label = Label.new()
	_price_label.add_theme_font_size_override("font_size", 15)
	_price_label.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	vbox.add_child(_price_label)

	# Кнопки дій показуються лише на сенсорних пристроях (Android / iOS), на ПК працюють ПКМ та Drag & Drop
	_touch_actions_sep = HSeparator.new()
	_touch_actions_sep.visible = false
	vbox.add_child(_touch_actions_sep)

	_touch_actions_box = VBoxContainer.new()
	_touch_actions_box.add_theme_constant_override("separation", 6)
	_touch_actions_box.visible = false
	vbox.add_child(_touch_actions_box)

	_btn_primary = Button.new()
	_btn_primary.custom_minimum_size = Vector2(0.0, 42.0)
	_btn_primary.focus_mode = Control.FOCUS_NONE
	_btn_primary.pressed.connect(_on_primary_pressed)
	_touch_actions_box.add_child(_btn_primary)

	_btn_drop = Button.new()
	_btn_drop.text = LocalizationManager.t("CARD_BTN_DROP")
	_btn_drop.custom_minimum_size = Vector2(0.0, 38.0)
	_btn_drop.focus_mode = Control.FOCUS_NONE
	_btn_drop.pressed.connect(_on_drop_pressed)
	_touch_actions_box.add_child(_btn_drop)

	# Хрестик закриття впритул у верхньому правому куті картки
	_btn_corner_close = UIPalette.attach_corner_close_button(_main_panel, _on_close_pressed, 24.0, 10.0, 10.0, LocalizationManager.t("UI_CLOSE"))

func _create_enchant_badge_label() -> Label:
	var lbl: Label = Label.new()
	lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	lbl.offset_left = 3.0
	lbl.offset_top = 0.0
	lbl.offset_right = 38.0
	lbl.offset_bottom = 18.0
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.set_meta("ignore_text_scale", true)
	lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	lbl.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.hide()
	return lbl

## Відображення картки предмета + автоматичне парне порівняння з одягненим у той самий слот
func show_item(slot_index: int, item: ItemData, compared_equipped: EquipmentData = null) -> void:
	if item == null:
		close_card()
		return

	_current_slot_index = slot_index
	_current_equipped_slot = -1
	_current_item = item

	var eq_item: EquipmentData = item as EquipmentData if item is EquipmentData else null
	var has_compare: bool = (eq_item != null and compared_equipped != null)

	# 1. Заповнення основної (правої) картки обраного предмета
	_apply_rarity_header(_main_header_style, _main_icon_style, item.rarity)
	_icon_rect.texture = item.get_icon()
	if _main_enchant_label != null:
		if eq_item != null and eq_item.enchant_level > 0:
			_main_enchant_label.text = "+%d" % eq_item.enchant_level
			_main_enchant_label.show()
		else:
			_main_enchant_label.hide()

	var base_title: String = eq_item.get_display_name() if eq_item != null else item.get_localized_name()
	_title_label.text = base_title if item.quantity <= 1 else (base_title + " x" + str(item.quantity))
	_title_label.add_theme_color_override("font_color", ItemData.get_rarity_text_color(item.rarity))

	_slot_label.text = _format_equipment_slot_caption(eq_item) if eq_item != null else _get_type_label(item.type)
	_rarity_label.text = ItemData.get_rarity_label_uk(item.rarity)
	_rarity_label.add_theme_color_override("font_color", ItemData.get_rarity_text_color(item.rarity))

	if _eq_badge_label != null:
		_eq_badge_label.text = LocalizationManager.t("CARD_EQUIPPED_BADGE")
	if _btn_drop != null:
		_btn_drop.text = LocalizationManager.t("CARD_BTN_DROP")
	if _btn_corner_close != null:
		_btn_corner_close.tooltip_text = LocalizationManager.t("UI_CLOSE")

	var loc_desc: String = item.get_localized_description().strip_edges()
	var has_main_desc: bool = not loc_desc.is_empty()
	_desc_label.text = loc_desc
	_desc_label.visible = has_main_desc

	var has_main_price: bool = item.price > 0
	_price_label.text = LocalizationManager.tf("CARD_SELL_PRICE_ONE", [item.price])
	_price_label.visible = has_main_price
	if _main_desc_sep != null:
		_main_desc_sep.visible = has_main_desc or has_main_price

	var is_touch_ui: bool = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.force_touch_controls:
		is_touch_ui = true

	if _touch_actions_sep != null:
		_touch_actions_sep.visible = is_touch_ui or item.type == ItemData.ItemType.CONSUMABLE
	if _touch_actions_box != null:
		_touch_actions_box.visible = is_touch_ui or item.type == ItemData.ItemType.CONSUMABLE

	if eq_item != null:
		_btn_primary.text = LocalizationManager.t("CARD_BTN_REPLACE") if has_compare else LocalizationManager.t("CARD_BTN_EQUIP")
		_btn_primary.visible = is_touch_ui
	elif item.type == ItemData.ItemType.CONSUMABLE:
		_btn_primary.text = LocalizationManager.t("CARD_BTN_USE")
		_btn_primary.visible = is_touch_ui
	else:
		_btn_primary.hide()

	if _btn_drop != null:
		_btn_drop.visible = is_touch_ui
	_ensure_hotbar_button()
	if _btn_hotbar != null:
		if item.type == ItemData.ItemType.CONSUMABLE:
			_btn_hotbar.text = LocalizationManager.t("CARD_BTN_HOTBAR")
			_btn_hotbar.show()
		else:
			_btn_hotbar.hide()

	# 2. Заповнення статів + парне порівняння з одягненою річчю (ховаємо зайві розділювачі автоматично)
	if has_compare:
		var has_eq_stats: bool = _populate_comparison_stats(_eq_stats_vbox, compared_equipped, eq_item, false)
		var has_main_stats: bool = _populate_comparison_stats(_stats_vbox, eq_item, compared_equipped, true)
		if _eq_stats_sep != null:
			_eq_stats_sep.visible = has_eq_stats
		if _main_stats_sep != null:
			_main_stats_sep.visible = has_main_stats

		_apply_rarity_header(_eq_header_style, _eq_icon_style, compared_equipped.rarity)
		_eq_icon_rect.texture = compared_equipped.get_icon()
		if _eq_enchant_label != null:
			if compared_equipped.enchant_level > 0:
				_eq_enchant_label.text = "+%d" % compared_equipped.enchant_level
				_eq_enchant_label.show()
			else:
				_eq_enchant_label.hide()

		_eq_title_label.text = compared_equipped.get_display_name()
		_eq_title_label.add_theme_color_override("font_color", ItemData.get_rarity_text_color(compared_equipped.rarity))
		_eq_slot_label.text = _format_equipment_slot_caption(compared_equipped)
		_eq_rarity_label.text = ItemData.get_rarity_label_uk(compared_equipped.rarity)
		_eq_rarity_label.add_theme_color_override("font_color", ItemData.get_rarity_text_color(compared_equipped.rarity))

		var eq_loc_desc: String = compared_equipped.get_localized_description().strip_edges()
		var has_eq_desc: bool = not eq_loc_desc.is_empty()
		_eq_desc_label.text = eq_loc_desc
		_eq_desc_label.visible = has_eq_desc

		var has_eq_price: bool = compared_equipped.price > 0
		_eq_price_label.text = LocalizationManager.tf("CARD_SELL_PRICE_ONE", [compared_equipped.price])
		_eq_price_label.visible = has_eq_price
		if _eq_desc_sep != null:
			_eq_desc_sep.visible = has_eq_desc or has_eq_price
		_equipped_panel.visible = true
	else:
		_equipped_panel.visible = false
		var has_main_stats: bool = _populate_single_item_stats(_stats_vbox, item)
		if _main_stats_sep != null:
			_main_stats_sep.visible = has_main_stats

	show()
	UIPalette.animate_window_open(self, null, 0.11)

## Відображення картки вже одягненого предмета (перегляд опису/статів + кнопка «Зняти»)
func show_equipped_item(slot_type: int, item: EquipmentData) -> void:
	if item == null:
		close_card()
		return

	_current_slot_index = -1
	_current_equipped_slot = slot_type
	_current_item = item

	if _equipped_panel != null:
		_equipped_panel.visible = false

	_apply_rarity_header(_main_header_style, _main_icon_style, item.rarity)
	_icon_rect.texture = item.get_icon()
	if _main_enchant_label != null:
		if item.enchant_level > 0:
			_main_enchant_label.text = "+%d" % item.enchant_level
			_main_enchant_label.show()
		else:
			_main_enchant_label.hide()

	_title_label.text = item.get_display_name()
	_title_label.add_theme_color_override("font_color", ItemData.get_rarity_text_color(item.rarity))

	_slot_label.text = _format_equipment_slot_caption(item)
	_rarity_label.text = ItemData.get_rarity_label_uk(item.rarity)
	_rarity_label.add_theme_color_override("font_color", ItemData.get_rarity_text_color(item.rarity))

	if _btn_corner_close != null:
		_btn_corner_close.tooltip_text = LocalizationManager.t("UI_CLOSE")

	var has_main_stats: bool = _populate_single_item_stats(_stats_vbox, item)
	if _main_stats_sep != null:
		_main_stats_sep.visible = has_main_stats

	var loc_desc: String = item.get_localized_description().strip_edges()
	var has_main_desc: bool = not loc_desc.is_empty()
	_desc_label.text = loc_desc
	_desc_label.visible = has_main_desc

	var has_main_price: bool = item.price > 0
	_price_label.text = LocalizationManager.tf("CARD_SELL_PRICE_ONE", [item.price])
	_price_label.visible = has_main_price
	if _main_desc_sep != null:
		_main_desc_sep.visible = has_main_desc or has_main_price

	if _touch_actions_sep != null:
		_touch_actions_sep.visible = true
	if _touch_actions_box != null:
		_touch_actions_box.visible = true
	if _btn_primary != null:
		_btn_primary.text = LocalizationManager.t("CARD_BTN_UNEQUIP")
		_btn_primary.show()
	if _btn_drop != null:
		_btn_drop.hide()
	_ensure_hotbar_button()
	if _btn_hotbar != null:
		_btn_hotbar.hide()

	show()
	UIPalette.animate_window_open(self, null, 0.11)

## Закриття картки та скидання вибору
func close_card() -> void:
	_current_slot_index = -1
	_current_equipped_slot = -1
	_current_item = null
	if _equipped_panel != null:
		_equipped_panel.visible = false
	hide()

func _populate_single_item_stats(container: VBoxContainer, item: ItemData) -> bool:
	_clear_children(container)
	var added_count: int = 0
	if item is EquipmentData:
		var eq: EquipmentData = item as EquipmentData
		var stats_list: Array[Dictionary] = _extract_equipment_metrics(eq)
		for m: Dictionary in stats_list:
			var val: float = float(m["val"])
			if not is_zero_approx(val):
				_add_stat_row(container, str(m["label"]), "+%d" % int(roundf(val)), UIPalette.STAT_POSITIVE)
				added_count += 1
	elif item.type == ItemData.ItemType.CONSUMABLE:
		if BuffComponent.is_buff_consumable(item.id):
			var spec: Dictionary = BuffComponent.CONSUMABLE_BUFFS[item.id] as Dictionary
			var mods: Dictionary = spec.get("mods", {}) as Dictionary
			for stat_k: Variant in mods.keys():
				var k_str: String = str(stat_k)
				var v: float = float(mods[stat_k])
				if is_zero_approx(v):
					continue
				var row_info: Dictionary = _format_buff_stat_row(k_str, v)
				_add_stat_row(container, str(row_info["label"]), str(row_info["val"]), UIPalette.STAT_POSITIVE)
				added_count += 1
			var dur_sec: int = maxi(1, int(roundf(float(spec.get("duration", 60.0)))))
			var dur_str: String = "%d:%02d" % [dur_sec / 60, dur_sec % 60]
			_add_stat_row(container, LocalizationManager.t("CARD_BUFF_DURATION"), dur_str, UIPalette.GOLD_BRIGHT)
			added_count += 1
		else:
			var is_mana: bool = item.id == "con_0004" or item.id.to_lower().contains("mana") or item.id.to_lower().contains("_mp")
			if is_mana:
				_add_stat_row(container, LocalizationManager.t("CARD_EFFECT_LABEL"), LocalizationManager.t("CARD_EFFECT_MANA"), Color(0.45, 0.78, 1.0))
			else:
				_add_stat_row(container, LocalizationManager.t("CARD_EFFECT_LABEL"), LocalizationManager.t("CARD_EFFECT_HEAL_VAL"), UIPalette.STAT_POSITIVE)
			added_count += 1

	var has_rows: bool = added_count > 0
	container.visible = has_rows
	return has_rows

## Побудова синхронізованих рядків порівняння з підсвіткою кращих (зелений) та гірших (червоний) параметрів
func _populate_comparison_stats(container: VBoxContainer, target_eq: EquipmentData, other_eq: EquipmentData, show_delta: bool) -> bool:
	_clear_children(container)
	var added_count: int = 0
	var m_self: Array[Dictionary] = _extract_equipment_metrics(target_eq)
	var m_other: Array[Dictionary] = _extract_equipment_metrics(other_eq)
	for i: int in range(m_self.size()):
		var v_self: float = float(m_self[i]["val"])
		var v_other: float = float(m_other[i]["val"])
		if is_zero_approx(v_self) and is_zero_approx(v_other):
			continue
		var diff: int = int(roundf(v_self)) - int(roundf(v_other))
		var val_col: Color = UIPalette.STAT_POSITIVE if diff > 0 else (UIPalette.STAT_NEGATIVE if diff < 0 else UIPalette.TEXT_PRIMARY)
		var val_str: String = str(int(roundf(v_self)))
		if show_delta and diff != 0:
			val_str += " (%+d)" % diff
		_add_stat_row(container, str(m_self[i]["label"]), val_str, val_col)
		added_count += 1

	var has_rows: bool = added_count > 0
	container.visible = has_rows
	return has_rows

func _extract_equipment_metrics(eq: EquipmentData) -> Array[Dictionary]:
	return [
		{"label": LocalizationManager.t("STAT_PHYS_DMG_LONG"),  "val": eq.get_effective_damage()},
		{"label": LocalizationManager.t("STAT_PHYS_DEF_LONG"),  "val": eq.get_effective_defense()},
		{"label": LocalizationManager.t("STAT_STR_LONG"),       "val": eq.get_effective_bonus_stat(eq.bonus_strength)},
		{"label": LocalizationManager.t("STAT_DEX_LONG"),       "val": eq.get_effective_bonus_stat(eq.bonus_dexterity)},
		{"label": LocalizationManager.t("STAT_INT_LONG"),       "val": eq.get_effective_bonus_stat(eq.bonus_intelligence)},
		{"label": LocalizationManager.t("STAT_CON_LONG"),       "val": eq.get_effective_bonus_stat(eq.bonus_constitution)},
		{"label": LocalizationManager.t("STAT_MOVE_SPD_LONG"),  "val": eq.get_effective_bonus_stat(eq.bonus_speed)},
		{"label": LocalizationManager.t("STAT_INV_SLOTS_LONG"), "val": float(eq.bonus_inventory_slots)}
	]

func _format_buff_stat_row(stat_key: String, value: float) -> Dictionary:
	match stat_key:
		"physical_damage":
			return {"label": LocalizationManager.t("STAT_PHYS_DMG_LONG"), "val": "+%d" % int(roundf(value))}
		"armor":
			return {"label": LocalizationManager.t("STAT_PHYS_DEF_LONG"), "val": "+%d" % int(roundf(value))}
		"movement_speed":
			return {"label": LocalizationManager.t("STAT_MOVE_SPD_LONG"), "val": "+%d" % int(roundf(value))}
		"max_health":
			return {"label": LocalizationManager.t("STAT_MAX_HP_LONG"), "val": "+%d" % int(roundf(value))}
		"critical_chance":
			return {"label": LocalizationManager.t("STAT_CRIT_CHANCE"), "val": "+%d%%" % int(roundf(value * 100.0))}
		"health_regeneration":
			return {"label": LocalizationManager.t("STAT_HP_REGEN"), "val": "+%d/s" % int(roundf(value))}
		"mana_regeneration":
			return {"label": LocalizationManager.t("STAT_MP_REGEN"), "val": "+%d/s" % int(roundf(value))}
		_:
			return {"label": stat_key, "val": "+%d" % int(roundf(value))}

func _add_stat_row(container: VBoxContainer, label_text: String, value_text: String, value_color: Color) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	container.add_child(row)

	var l_name: Label = Label.new()
	l_name.text = label_text + ":"
	l_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_name.add_theme_font_size_override("font_size", 15)
	l_name.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	row.add_child(l_name)

	var l_val: Label = Label.new()
	l_val.text = value_text
	l_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l_val.add_theme_font_size_override("font_size", 15)
	l_val.add_theme_color_override("font_color", value_color)
	row.add_child(l_val)
	UIPalette.apply_current_text_scale(row)

func _apply_rarity_header(header_style: StyleBoxTexture, icon_style: StyleBoxTexture, rarity: ItemData.Rarity) -> void:
	if header_style != null:
		header_style.modulate_color = _get_rarity_header_tint(rarity)
	if icon_style != null:
		var rarity_tex: Texture2D = ItemData.get_rarity_slot_texture(rarity)
		if rarity_tex != null:
			icon_style.texture = rarity_tex
			icon_style.modulate_color = Color.WHITE
		else:
			var border_col: Color = ItemData.get_rarity_border_color(rarity)
			icon_style.modulate_color = Color.WHITE.lerp(border_col, 0.45)

func _get_rarity_header_tint(rarity: ItemData.Rarity) -> Color:
	match rarity:
		ItemData.Rarity.UNCOMMON:
			return Color(0.18, 0.44, 0.28, 0.94)
		ItemData.Rarity.RARE:
			return Color(0.16, 0.36, 0.62, 0.94)
		ItemData.Rarity.EPIC:
			return Color(0.40, 0.21, 0.60, 0.94)
		ItemData.Rarity.LEGENDARY:
			return Color(0.62, 0.38, 0.14, 0.96)
		ItemData.Rarity.UNIQUE:
			return Color(0.58, 0.16, 0.18, 0.96)
		_:
			return Color(0.28, 0.26, 0.23, 0.90)

func _make_badge_ribbon_style() -> StyleBox:
	if ResourceLoader.exists(TEX_BADGE_EQUIPPED):
		var st: StyleBoxTexture = StyleBoxTexture.new()
		st.texture = load(TEX_BADGE_EQUIPPED) as Texture2D
		st.texture_margin_left = 24.0
		st.texture_margin_right = 24.0
		st.texture_margin_top = 6.0
		st.texture_margin_bottom = 6.0
		st.content_margin_left = 12.0
		st.content_margin_right = 12.0
		st.content_margin_top = 5.0
		st.content_margin_bottom = 5.0
		return st
	var fallback: StyleBoxFlat = StyleBoxFlat.new()
	fallback.bg_color = UIPalette.INK_WARM_GLOW
	fallback.content_margin_top = 4.0
	fallback.content_margin_bottom = 4.0
	return fallback

func _make_rarity_header_style(rarity: ItemData.Rarity) -> StyleBoxTexture:
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(TEX_CARD_HEADER):
		st.texture = load(TEX_CARD_HEADER) as Texture2D
	st.texture_margin_left = 20.0
	st.texture_margin_right = 20.0
	st.texture_margin_top = 14.0
	st.texture_margin_bottom = 14.0
	st.content_margin_left = 10.0
	st.content_margin_right = 10.0
	st.content_margin_top = 10.0
	st.content_margin_bottom = 10.0
	st.modulate_color = _get_rarity_header_tint(rarity)
	return st

func _make_icon_frame_style(rarity: ItemData.Rarity) -> StyleBoxTexture:
	var st: StyleBoxTexture = StyleBoxTexture.new()
	var rarity_tex: Texture2D = ItemData.get_rarity_slot_texture(rarity)
	if rarity_tex != null:
		st.texture = rarity_tex
		st.modulate_color = Color.WHITE
	elif ResourceLoader.exists(TEX_SLOT_FRAME):
		st.texture = load(TEX_SLOT_FRAME) as Texture2D
		st.modulate_color = Color.WHITE.lerp(ItemData.get_rarity_border_color(rarity), 0.45)
	st.texture_margin_left = 6.0
	st.texture_margin_right = 6.0
	st.texture_margin_top = 6.0
	st.texture_margin_bottom = 6.0
	st.content_margin_left = 3.0
	st.content_margin_right = 3.0
	st.content_margin_top = 3.0
	st.content_margin_bottom = 3.0
	return st

func _clear_children(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()

func _on_primary_pressed() -> void:
	if _current_equipped_slot >= 0:
		var slot_to_unequip: int = _current_equipped_slot
		close_card()
		unequip_requested.emit(slot_to_unequip)
		return
	if _current_item == null or _current_slot_index < 0:
		return
	if _current_item is EquipmentData:
		equip_requested.emit(_current_slot_index)
	elif _current_item.type == ItemData.ItemType.CONSUMABLE:
		use_requested.emit(_current_slot_index)

func _ensure_hotbar_button() -> void:
	if _btn_hotbar != null or _touch_actions_box == null:
		return
	_btn_hotbar = Button.new()
	_btn_hotbar.name = "BtnAssignHotbar"
	_btn_hotbar.custom_minimum_size = Vector2(0.0, 40.0)
	_btn_hotbar.focus_mode = Control.FOCUS_NONE
	_btn_hotbar.pressed.connect(_on_hotbar_assign_pressed)
	_btn_hotbar.hide()
	_touch_actions_box.add_child(_btn_hotbar)
	if _btn_drop != null and _btn_drop.get_parent() == _touch_actions_box:
		_touch_actions_box.move_child(_btn_hotbar, _btn_drop.get_index())

func _on_hotbar_assign_pressed() -> void:
	if _current_slot_index >= 0 and _current_item != null and _current_item.type == ItemData.ItemType.CONSUMABLE:
		hotbar_assign_requested.emit(_current_slot_index)

func _on_drop_pressed() -> void:
	if _current_slot_index >= 0:
		drop_requested.emit(_current_slot_index)

func _on_close_pressed() -> void:
	close_card()
	card_closed.emit()

## Колір назви предмета відповідно до рідкісності
static func get_rarity_color(rarity: ItemData.Rarity) -> Color:
	return ItemData.get_rarity_text_color(rarity)

func _format_equipment_slot_caption(eq: EquipmentData) -> String:
	var base_slot: String = _get_slot_label(eq.slot_type)
	if eq.is_two_handed:
		return "%s · %s" % [base_slot, LocalizationManager.t("CARD_TWO_HANDED_TAG")]
	return base_slot

func _get_slot_label(slot_type: EquipmentData.EquipmentSlot) -> String:
	match slot_type:
		EquipmentData.EquipmentSlot.WEAPON:
			return LocalizationManager.t("SLOT_LONG_WEAPON")
		EquipmentData.EquipmentSlot.OFFHAND:
			return LocalizationManager.t("SLOT_LONG_OFFHAND")
		EquipmentData.EquipmentSlot.HEAD:
			return LocalizationManager.t("SLOT_LONG_HEAD")
		EquipmentData.EquipmentSlot.CHEST:
			return LocalizationManager.t("SLOT_LONG_CHEST")
		EquipmentData.EquipmentSlot.OUTERWEAR:
			return LocalizationManager.t("SLOT_OUTERWEAR")
		EquipmentData.EquipmentSlot.LEGS:
			return LocalizationManager.t("SLOT_LEGS")
		EquipmentData.EquipmentSlot.FEET:
			return LocalizationManager.t("SLOT_FEET")
		EquipmentData.EquipmentSlot.BELT:
			return LocalizationManager.t("SLOT_BELT")
		EquipmentData.EquipmentSlot.AMULET:
			return LocalizationManager.t("SLOT_AMULET")
		EquipmentData.EquipmentSlot.ACCESSORY, EquipmentData.EquipmentSlot.RING_2:
			return LocalizationManager.t("SLOT_LONG_RING")
		EquipmentData.EquipmentSlot.EARRING_1, EquipmentData.EquipmentSlot.EARRING_2:
			return LocalizationManager.t("SLOT_EARRING")
		EquipmentData.EquipmentSlot.RUNE_1, EquipmentData.EquipmentSlot.RUNE_2, EquipmentData.EquipmentSlot.RUNE_3, EquipmentData.EquipmentSlot.RUNE_4:
			return LocalizationManager.t("SLOT_LONG_RUNE")
		_:
			return LocalizationManager.t("SLOT_LONG_DEFAULT")

func _get_type_label(item_type: ItemData.ItemType) -> String:
	match item_type:
		ItemData.ItemType.WEAPON:
			return LocalizationManager.t("TYPE_WEAPON")
		ItemData.ItemType.ARMOR:
			return LocalizationManager.t("TYPE_ARMOR")
		ItemData.ItemType.CONSUMABLE:
			return LocalizationManager.t("TYPE_CONSUMABLE")
		ItemData.ItemType.RESOURCE:
			return LocalizationManager.t("TYPE_RESOURCE")
		ItemData.ItemType.QUEST:
			return LocalizationManager.t("TYPE_QUEST")
		_:
			return LocalizationManager.t("TYPE_MISC")
