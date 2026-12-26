extends Control
class_name DeleteConfirmModal

## Модальне вікно підтвердження видалення одного або кількох предметів через кошик (із вибором кількості стаку).

signal confirmed(indices: Array[int], is_partial_stack: bool, qty: int)

const TEX_BTN_SQ_NORMAL: String = "res://ui/sprites/btn_ink_sq_normal.png"
const TEX_BTN_SQ_HOVER: String = "res://ui/sprites/btn_ink_sq_hover.png"

var _panel: PanelContainer = null
var _title_label: Label = null
var _desc_label: Label = null
var _warn_label: Label = null
var _qty_box: VBoxContainer = null
var _qty_label: Label = null
var _qty_slider: HSlider = null
var _btn_one: Button = null
var _btn_half: Button = null
var _btn_all: Button = null
var _btn_cancel: Button = null
var _btn_confirm: Button = null

var _pending_indices: Array[int] = []
var _pending_qty: int = 1
var _pending_max_qty: int = 1

func _ready() -> void:
	name = "DeleteConfirmOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_visuals()

func open_for_items(player: Player, indices: Array[int]) -> void:
	if player == null or not is_instance_valid(player):
		return
	var valid: Array[int] = []
	var names: Array[String] = []
	var has_valuable: bool = false
	for idx: int in indices:
		if idx >= 0 and idx < player.inventory.size() and not valid.has(idx):
			valid.append(idx)
			var item: ItemData = player.inventory[idx]
			if item != null:
				var title_str: String = (item as EquipmentData).get_display_name() if item is EquipmentData else item.get_localized_name()
				if item.quantity > 1:
					title_str += " x%d" % item.quantity
				names.append(title_str)
				if int(item.rarity) >= int(ItemData.Rarity.RARE):
					has_valuable = true

	if valid.is_empty():
		return
	_pending_indices = valid

	var preview_lines: Array[String] = []
	var max_preview: int = mini(5, names.size())
	for i: int in range(max_preview):
		preview_lines.append("• " + names[i])
	if names.size() > max_preview:
		preview_lines.append(LocalizationManager.tf("INV_DEL_AND_MORE", [names.size() - max_preview]))

	var single_stack_item: ItemData = null
	if valid.size() == 1:
		var only_item: ItemData = player.inventory[valid[0]]
		if only_item != null and only_item.quantity > 1:
			single_stack_item = only_item

	if single_stack_item != null:
		_pending_max_qty = single_stack_item.quantity
		_qty_slider.max_value = float(_pending_max_qty)
		_qty_box.visible = true
		_set_qty(1)
		_desc_label.text = LocalizationManager.tf("INV_DEL_STACK_DESC", [
			single_stack_item.get_localized_name(),
			single_stack_item.quantity
		])
	else:
		_pending_max_qty = 1
		_pending_qty = 1
		_qty_box.visible = false
		_btn_confirm.text = LocalizationManager.t("INV_DEL_BTN_FOREVER")
		if valid.size() == 1:
			_desc_label.text = LocalizationManager.tf("INV_DEL_SINGLE_DESC", [preview_lines[0]])
		else:
			_desc_label.text = LocalizationManager.tf("INV_DEL_MULTI_DESC", [
				valid.size(),
				"\n".join(preview_lines)
			])

	_warn_label.visible = has_valuable
	if has_valuable:
		_warn_label.text = LocalizationManager.t("INV_DEL_VALUABLE_WARN")

	show()
	UIPalette.animate_window_open(self, _panel, 0.13)

func close_modal() -> void:
	_pending_indices.clear()
	_pending_qty = 1
	_pending_max_qty = 1
	hide()

func apply_localization() -> void:
	if _title_label != null:
		_title_label.text = LocalizationManager.t("INV_DEL_TITLE")
	if _btn_one != null:
		_btn_one.text = LocalizationManager.t("INV_DEL_ONE_PCS")
	if _btn_half != null:
		_btn_half.text = LocalizationManager.t("INV_DEL_HALF")
	if _btn_all != null:
		_btn_all.text = LocalizationManager.t("UI_ALL")
	if _btn_cancel != null:
		_btn_cancel.text = LocalizationManager.t("UI_CANCEL")
	if _btn_confirm != null and (_qty_box == null or not _qty_box.visible):
		_btn_confirm.text = LocalizationManager.t("INV_DEL_BTN_FOREVER")

func _build_visuals() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.035, 0.045, 0.72)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(440.0, 220.0)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_panel.add_child(vbox)

	_title_label = Label.new()
	_title_label.text = LocalizationManager.t("INV_DEL_TITLE")
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIPalette.style_window_title(_title_label, UIPalette.STAT_NEGATIVE)
	vbox.add_child(_title_label)

	vbox.add_child(HSeparator.new())

	_desc_label = Label.new()
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc_label.add_theme_font_size_override("font_size", 15)
	_desc_label.add_theme_color_override("font_color", Color(0.86, 0.84, 0.79))
	vbox.add_child(_desc_label)

	_qty_box = VBoxContainer.new()
	_qty_box.add_theme_constant_override("separation", 8)
	_qty_box.visible = false
	vbox.add_child(_qty_box)

	_qty_label = Label.new()
	_qty_label.text = LocalizationManager.tf("INV_DEL_QTY_FMT", [1, 1])
	_qty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_qty_label.add_theme_font_size_override("font_size", 14)
	_qty_label.add_theme_color_override("font_color", Color(0.94, 0.84, 0.56))
	_qty_box.add_child(_qty_label)

	var qty_slider_row: HBoxContainer = HBoxContainer.new()
	qty_slider_row.add_theme_constant_override("separation", 8)
	_qty_box.add_child(qty_slider_row)

	var btn_minus: Button = _make_compact_btn("-", 34.0)
	btn_minus.pressed.connect(func() -> void: _set_qty(_pending_qty - 1))
	qty_slider_row.add_child(btn_minus)

	_qty_slider = HSlider.new()
	_qty_slider.min_value = 1.0
	_qty_slider.max_value = 1.0
	_qty_slider.step = 1.0
	_qty_slider.value = 1.0
	_qty_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_qty_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_qty_slider.value_changed.connect(func(v: float) -> void: _set_qty(int(roundf(v))))
	qty_slider_row.add_child(_qty_slider)

	var btn_plus: Button = _make_compact_btn("+", 34.0)
	btn_plus.pressed.connect(func() -> void: _set_qty(_pending_qty + 1))
	qty_slider_row.add_child(btn_plus)

	var presets_row: HBoxContainer = HBoxContainer.new()
	presets_row.alignment = BoxContainer.ALIGNMENT_CENTER
	presets_row.add_theme_constant_override("separation", 8)
	_qty_box.add_child(presets_row)

	_btn_one = _make_compact_btn(LocalizationManager.t("INV_DEL_ONE_PCS"), 72.0)
	_btn_one.pressed.connect(func() -> void: _set_qty(1))
	presets_row.add_child(_btn_one)

	_btn_half = _make_compact_btn(LocalizationManager.t("INV_DEL_HALF"), 96.0)
	_btn_half.pressed.connect(func() -> void: _set_qty(maxi(1, int(floor(float(_pending_max_qty) * 0.5)))))
	presets_row.add_child(_btn_half)

	_btn_all = _make_compact_btn(LocalizationManager.t("UI_ALL"), 76.0)
	_btn_all.pressed.connect(func() -> void: _set_qty(_pending_max_qty))
	presets_row.add_child(_btn_all)

	_warn_label = Label.new()
	_warn_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warn_label.add_theme_font_size_override("font_size", 14)
	_warn_label.add_theme_color_override("font_color", Color(0.98, 0.72, 0.30))
	_warn_label.visible = false
	vbox.add_child(_warn_label)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vbox.add_child(btn_row)

	_btn_cancel = Button.new()
	_btn_cancel.text = LocalizationManager.t("UI_CANCEL")
	_btn_cancel.custom_minimum_size = Vector2(160.0, 44.0)
	_btn_cancel.focus_mode = Control.FOCUS_NONE
	_btn_cancel.pressed.connect(close_modal)
	btn_row.add_child(_btn_cancel)

	_btn_confirm = Button.new()
	_btn_confirm.text = LocalizationManager.t("INV_DEL_BTN_FOREVER")
	_btn_confirm.custom_minimum_size = Vector2(196.0, 44.0)
	_btn_confirm.focus_mode = Control.FOCUS_NONE
	_btn_confirm.add_theme_color_override("font_color", Color(1.0, 0.62, 0.56))
	_btn_confirm.pressed.connect(_on_confirm_pressed)
	btn_row.add_child(_btn_confirm)

func _make_compact_btn(label_text: String, min_width: float) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(min_width, 32.0)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 15)
	var st_norm: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(TEX_BTN_SQ_NORMAL):
		st_norm.texture = load(TEX_BTN_SQ_NORMAL) as Texture2D
	st_norm.texture_margin_left = 10.0
	st_norm.texture_margin_right = 10.0
	st_norm.texture_margin_top = 8.0
	st_norm.texture_margin_bottom = 8.0
	st_norm.content_margin_left = 8.0
	st_norm.content_margin_right = 8.0
	var st_hov: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(TEX_BTN_SQ_HOVER):
		st_hov.texture = load(TEX_BTN_SQ_HOVER) as Texture2D
	st_hov.texture_margin_left = 10.0
	st_hov.texture_margin_right = 10.0
	st_hov.texture_margin_top = 8.0
	st_hov.texture_margin_bottom = 8.0
	st_hov.content_margin_left = 8.0
	st_hov.content_margin_right = 8.0
	btn.add_theme_stylebox_override("normal", st_norm)
	btn.add_theme_stylebox_override("hover", st_hov)
	btn.add_theme_stylebox_override("pressed", st_norm)
	btn.add_theme_stylebox_override("focus", st_hov)
	return btn

func _set_qty(new_qty: int) -> void:
	_pending_qty = clampi(new_qty, 1, maxi(1, _pending_max_qty))
	if _qty_slider != null and not is_equal_approx(_qty_slider.value, float(_pending_qty)):
		_qty_slider.set_value_no_signal(float(_pending_qty))
	if _qty_label != null:
		_qty_label.text = LocalizationManager.tf("INV_DEL_QTY_FMT", [_pending_qty, _pending_max_qty])
	if _btn_confirm != null and _qty_box != null and _qty_box.visible:
		_btn_confirm.text = LocalizationManager.tf("INV_DEL_BTN_QTY", [_pending_qty])

func _on_confirm_pressed() -> void:
	if not _pending_indices.is_empty():
		var is_partial: bool = _qty_box != null and _qty_box.visible and _pending_indices.size() == 1
		var indices_copy: Array[int] = _pending_indices.duplicate()
		var qty_copy: int = _pending_qty
		close_modal()
		confirmed.emit(indices_copy, is_partial, qty_copy)
	else:
		close_modal()
