extends TextureRect
class_name HotbarSlotUI

## Сигнал активації слота (ЛКМ / тап або клавіша 1–6)
signal slot_activated(slot_index: int)
## Сигнал очищення слота (ПКМ або витягування за межі панелі)
signal slot_clear_requested(slot_index: int)
## Сигнал прив'язки витратного предмета з інвентарю на цей слот
signal item_assigned(slot_index: int, item_id: String)
## Сигнал прив'язки активної навички на цей слот
signal skill_assigned(slot_index: int, skill_id: String)
## Сигнал обміну двох слотів панелі швидкого доступу
signal hotbar_swap_requested(from_slot: int, to_slot: int)

@export var slot_index: int = 0

var _default_slot_tex: Texture2D = null
var _icon_rect: TextureRect = null
var _key_label: Label = null
var _count_label: Label = null
var _cooldown_curtain: ColorRect = null
var _cooldown_label: Label = null
var _highlight_border: Panel = null
var _highlight_style: StyleBoxFlat = null

var _bound_kind: String = ""
var _bound_id: String = ""
var _bound_item: ItemData = null
var _bound_skill: SkillData = null
var _bound_count: int = 0
var _is_drag_hovered: bool = false
var _flash_tween: Tween = null

func _ready() -> void:
	custom_minimum_size = Vector2(52.0, 52.0)
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	if ResourceLoader.exists("res://ui/sprites/slot_ink.png"):
		_default_slot_tex = load("res://ui/sprites/slot_ink.png") as Texture2D
		texture = _default_slot_tex

	_ensure_visual_layers()
	set_empty()

func _ensure_visual_layers() -> void:
	if _icon_rect == null:
		_icon_rect = TextureRect.new()
		_icon_rect.name = "ItemIcon"
		_icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
		_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_icon_rect)

	if _cooldown_curtain == null:
		_cooldown_curtain = ColorRect.new()
		_cooldown_curtain.name = "CooldownCurtain"
		_cooldown_curtain.anchor_left = 0.0
		_cooldown_curtain.anchor_right = 1.0
		_cooldown_curtain.anchor_top = 0.0
		_cooldown_curtain.anchor_bottom = 1.0
		_cooldown_curtain.offset_left = 3.0
		_cooldown_curtain.offset_right = -3.0
		_cooldown_curtain.offset_top = 3.0
		_cooldown_curtain.offset_bottom = -3.0
		_cooldown_curtain.color = Color(0.05, 0.04, 0.04, 0.72)
		_cooldown_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cooldown_curtain.hide()
		add_child(_cooldown_curtain)

	if _highlight_border == null:
		_highlight_border = Panel.new()
		_highlight_border.name = "HighlightBorder"
		_highlight_border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_highlight_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_highlight_style = StyleBoxFlat.new()
		_highlight_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		_highlight_style.border_color = UIPalette.GOLD_BRIGHT
		_highlight_style.set_border_width_all(2)
		_highlight_style.set_corner_radius_all(3)
		_highlight_border.add_theme_stylebox_override("panel", _highlight_style)
		_highlight_border.hide()
		add_child(_highlight_border)

	if _key_label == null:
		_key_label = Label.new()
		_key_label.name = "KeyLabel"
		_key_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		_key_label.offset_left = 4.0
		_key_label.offset_top = 1.0
		_key_label.offset_right = 24.0
		_key_label.offset_bottom = 18.0
		_key_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_key_label.set_meta("ignore_text_scale", true)
		_key_label.add_theme_font_size_override("font_size", 12)
		_key_label.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
		_key_label.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
		_key_label.add_theme_constant_override("outline_size", 3)
		_key_label.text = str(slot_index + 1)
		add_child(_key_label)

	if _count_label == null:
		_count_label = Label.new()
		_count_label.name = "CountLabel"
		_count_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		_count_label.offset_left = -36.0
		_count_label.offset_top = -19.0
		_count_label.offset_right = -4.0
		_count_label.offset_bottom = -1.0
		_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_count_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_count_label.set_meta("ignore_text_scale", true)
		_count_label.add_theme_font_size_override("font_size", 13)
		_count_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
		_count_label.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
		_count_label.add_theme_constant_override("outline_size", 3)
		_count_label.hide()
		add_child(_count_label)

	if _cooldown_label == null:
		_cooldown_label = Label.new()
		_cooldown_label.name = "CooldownLabel"
		_cooldown_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_cooldown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_cooldown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_cooldown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cooldown_label.set_meta("ignore_text_scale", true)
		_cooldown_label.add_theme_font_size_override("font_size", 16)
		_cooldown_label.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
		_cooldown_label.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
		_cooldown_label.add_theme_constant_override("outline_size", 4)
		_cooldown_label.hide()
		add_child(_cooldown_label)

## Встановлює порожній стан слота
func set_empty() -> void:
	_ensure_visual_layers()
	_bound_kind = ""
	_bound_id = ""
	_bound_item = null
	_bound_skill = null
	_bound_count = 0
	if _default_slot_tex != null:
		texture = _default_slot_tex
	_icon_rect.texture = null
	_icon_rect.modulate = Color.WHITE
	_count_label.hide()
	_key_label.text = str(slot_index + 1)
	update_cooldown(0.0, 1.0)
	tooltip_text = LocalizationManager.tf("HOTBAR_EMPTY_TIP", [slot_index + 1])
	modulate = Color(0.90, 0.89, 0.86, 0.88)

## Встановлює прив'язаний витратний предмет і його поточну кількість у сумці
func set_bound_item(item_template: ItemData, total_count: int) -> void:
	_ensure_visual_layers()
	if item_template == null:
		set_empty()
		return

	_bound_kind = "item"
	_bound_id = item_template.id
	_bound_item = item_template
	_bound_skill = null
	_bound_count = maxi(0, total_count)
	_key_label.text = str(slot_index + 1)

	var rarity_tex: Texture2D = ItemData.get_rarity_slot_texture(item_template.rarity)
	if rarity_tex != null:
		texture = rarity_tex
	elif _default_slot_tex != null:
		texture = _default_slot_tex

	_icon_rect.texture = item_template.get_icon()
	if _bound_count > 0:
		_icon_rect.modulate = Color.WHITE
		_count_label.text = str(_bound_count)
		_count_label.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
		_count_label.show()
		tooltip_text = LocalizationManager.tf("HOTBAR_ITEM_TIP", [item_template.get_localized_name(), _bound_count, slot_index + 1])
		modulate = Color.WHITE
	else:
		# Якщо зілля закінчились — слот лишається прив'язаним (приглушеним) і сам оживе після поповнення сумки
		_icon_rect.modulate = Color(0.45, 0.45, 0.48, 0.65)
		_count_label.text = "0"
		_count_label.add_theme_color_override("font_color", UIPalette.STAT_NEGATIVE)
		_count_label.show()
		tooltip_text = LocalizationManager.tf("HOTBAR_EMPTY_COUNT_TIP", [item_template.get_localized_name(), slot_index + 1])
		modulate = Color(0.76, 0.75, 0.74, 0.88)

## Встановлює прив'язану активну навичку зброї (іконка, вартість MP та підказка)
func set_bound_skill(skill: SkillData, rank: int, has_enough_mana: bool) -> void:
	_ensure_visual_layers()
	if skill == null:
		set_empty()
		return

	_bound_kind = "skill"
	_bound_id = skill.id
	_bound_item = null
	_bound_skill = skill
	_bound_count = rank
	_key_label.text = str(slot_index + 1)

	var rare_frame: Texture2D = ItemData.get_rarity_slot_texture(ItemData.Rarity.RARE)
	if rare_frame != null:
		texture = rare_frame
	elif _default_slot_tex != null:
		texture = _default_slot_tex

	_icon_rect.texture = skill.get_icon()
	var mp_int: int = int(roundf(skill.mana_cost))
	if mp_int > 0:
		_count_label.text = str(mp_int)
		_count_label.show()
	else:
		_count_label.hide()

	set_skill_mana_ready(has_enough_mana)
	tooltip_text = LocalizationManager.tf("HOTBAR_SKILL_TIP", [skill.get_localized_title(), rank, mp_int, slot_index + 1])

## Швидко оновлює підсвітку слота навички залежно від наявності мани (без повного перемальовування)
func set_skill_mana_ready(has_enough_mana: bool) -> void:
	if _bound_kind != "skill" or _icon_rect == null or _count_label == null:
		return
	if has_enough_mana:
		_icon_rect.modulate = Color.WHITE
		_count_label.add_theme_color_override("font_color", Color(0.54, 0.82, 1.0, 1.0))
		modulate = Color.WHITE
	else:
		_icon_rect.modulate = Color(0.48, 0.50, 0.56, 0.72)
		_count_label.add_theme_color_override("font_color", UIPalette.STAT_NEGATIVE)
		modulate = Color(0.78, 0.78, 0.82, 0.90)

## Оновлює затемнену шторку кулдауну та відлік секунд у центрі слота
func update_cooldown(remaining: float, total: float) -> void:
	if _cooldown_curtain == null or _cooldown_label == null:
		return
	if remaining <= 0.02 or total <= 0.0:
		_cooldown_curtain.hide()
		_cooldown_label.hide()
		return

	var ratio: float = clampf(remaining / total, 0.0, 1.0)
	_cooldown_curtain.anchor_top = 1.0 - ratio
	_cooldown_curtain.offset_top = 3.0 if ratio >= 0.99 else 0.0
	_cooldown_curtain.show()
	_cooldown_label.text = "%.1f" % remaining if remaining < 10.0 else str(int(ceilf(remaining)))
	_cooldown_label.show()

## Короткий золотий спалах рамки при натисканні слота
func play_trigger_flash() -> void:
	if _highlight_border == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_highlight_style.border_color = UIPalette.GOLD_BRIGHT
	_highlight_border.modulate.a = 1.0
	_highlight_border.show()
	_flash_tween = create_tween()
	_flash_tween.tween_property(_highlight_border, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_flash_tween.tween_callback(func() -> void:
		if not _is_drag_hovered and is_instance_valid(_highlight_border):
			_highlight_border.hide()
			_highlight_border.modulate.a = 1.0
	)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_LEFT:
				slot_activated.emit(slot_index)
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_RIGHT and not _bound_id.is_empty():
				slot_clear_requested.emit(slot_index)
				accept_event()
	elif event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			slot_activated.emit(slot_index)
			accept_event()

func _get_drag_data(_at_position: Vector2) -> Variant:
	if _bound_id.is_empty():
		return null
	if _bound_kind == "item" and _bound_item != null:
		set_drag_preview(UIPalette.create_item_drag_preview(_bound_item, 48.0))
	elif _bound_kind == "skill" and _bound_skill != null:
		var preview: TextureRect = TextureRect.new()
		preview.texture = _bound_skill.get_icon()
		preview.custom_minimum_size = Vector2(46.0, 46.0)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		set_drag_preview(preview)
	else:
		return null
	return {
		"source": "hotbar",
		"hotbar_slot": slot_index,
		"kind": _bound_kind,
		"item_id": _bound_id
	}

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary):
		return false
	var payload: Dictionary = data as Dictionary
	var src: String = str(payload.get("source", ""))

	var ok: bool = false
	if src == "inventory":
		var dragged_item: ItemData = payload.get("item") as ItemData
		ok = dragged_item != null and dragged_item.type == ItemData.ItemType.CONSUMABLE
	elif src == "skill":
		var skill_id: String = str(payload.get("skill_id", ""))
		ok = not skill_id.is_empty()
	elif src == "hotbar":
		var from_slot: int = int(payload.get("hotbar_slot", -1))
		ok = from_slot >= 0 and from_slot != slot_index

	if ok and not _is_drag_hovered:
		_is_drag_hovered = true
		if _highlight_border != null:
			_highlight_style.border_color = UIPalette.GOLD_BRIGHT
			_highlight_border.modulate.a = 1.0
			_highlight_border.show()
	return ok

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	_clear_drag_hover()
	if not (data is Dictionary):
		return
	var payload: Dictionary = data as Dictionary
	var src: String = str(payload.get("source", ""))

	if src == "inventory":
		var dragged_item: ItemData = payload.get("item") as ItemData
		if dragged_item != null and dragged_item.type == ItemData.ItemType.CONSUMABLE:
			item_assigned.emit(slot_index, dragged_item.id)
			play_trigger_flash()
	elif src == "skill":
		var skill_id: String = str(payload.get("skill_id", ""))
		if not skill_id.is_empty():
			skill_assigned.emit(slot_index, skill_id)
			play_trigger_flash()
	elif src == "hotbar":
		var from_slot: int = int(payload.get("hotbar_slot", -1))
		if from_slot >= 0 and from_slot != slot_index:
			hotbar_swap_requested.emit(from_slot, slot_index)

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_DRAG_END:
		if what == NOTIFICATION_DRAG_END:
			var vp: Viewport = get_viewport()
			if vp != null and not vp.gui_is_drag_successful():
				var drag_data: Variant = vp.gui_get_drag_data()
				if drag_data is Dictionary and str((drag_data as Dictionary).get("source", "")) == "hotbar":
					if int((drag_data as Dictionary).get("hotbar_slot", -1)) == slot_index:
						slot_clear_requested.emit(slot_index)
		_clear_drag_hover()

func _clear_drag_hover() -> void:
	_is_drag_hovered = false
	if _highlight_border != null and (_flash_tween == null or not _flash_tween.is_valid()):
		_highlight_border.hide()
