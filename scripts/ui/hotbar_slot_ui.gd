extends TextureRect
class_name HotbarSlotUI

## Сигнал активації слота (ЛКМ / тап або клавіша 1–6)
signal slot_activated(slot_index: int)
## Сигнал перемикання Авто-ХП / Авто-МП (ПКМ по банці здоров'я або мани)
signal slot_auto_toggle_requested(slot_index: int)
## Сигнал очищення слота (витягування за межі панелі)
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
var _auto_ring: _AutoPerimeterOverlay = null

var _bound_kind: String = ""
var _bound_id: String = ""
var _bound_item: ItemData = null
var _bound_skill: SkillData = null
var _bound_count: int = 0
var _auto_enabled: bool = false
var _is_drag_hovered: bool = false
var _flash_tween: Tween = null

## Анімована підсвітка периметра слота (синхронізоване золоте біжуче світло для Авто-ХП / Авто-МП)
class _AutoPerimeterOverlay extends Control:
	var _active: bool = false
	var _primary_color: Color = UIPalette.GOLD_BRIGHT
	var _spark_color: Color = Color(1.0, 0.97, 0.86, 1.0)
	var _is_depleted: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		set_process(false)
		hide()

	func configure(active: bool, depleted: bool) -> void:
		_active = active
		_is_depleted = depleted
		_primary_color = UIPalette.GOLD_BRIGHT
		_spark_color = Color(1.0, 0.97, 0.86, 1.0)
		visible = _active
		set_process(_active)
		queue_redraw()

	func _process(_delta: float) -> void:
		if not _active or not is_visible_in_tree():
			return
		queue_redraw()

	func _get_synced_phase() -> float:
		var now_sec: float = float(Time.get_ticks_msec()) * 0.001
		var speed: float = 0.14 if _is_depleted else 0.36
		return fposmod(now_sec * speed, 1.0)

	func _point_on_perimeter(t: float, r: Rect2) -> Vector2:
		var u: float = fposmod(t, 1.0)
		var perim: float = (r.size.x + r.size.y) * 2.0
		var dist: float = u * perim
		if dist <= r.size.x:
			return Vector2(r.position.x + dist, r.position.y)
		dist -= r.size.x
		if dist <= r.size.y:
			return Vector2(r.position.x + r.size.x, r.position.y + dist)
		dist -= r.size.y
		if dist <= r.size.x:
			return Vector2(r.position.x + r.size.x - dist, r.position.y + r.size.y)
		dist -= r.size.x
		return Vector2(r.position.x, r.position.y + r.size.y - dist)

	func _draw() -> void:
		if not _active:
			return
		var inset: float = 1.5
		var r: Rect2 = Rect2(Vector2(inset, inset), size - Vector2(inset * 2.0, inset * 2.0))
		if r.size.x <= 4.0 or r.size.y <= 4.0:
			return

		var phase: float = _get_synced_phase()
		var breath: float = 0.5 + 0.5 * sin(phase * TAU * 2.0)
		if _is_depleted:
			# Авто увімкнено, але банки закінчились — стриманий приглушений контур очікування
			var pause_col: Color = Color(0.88, 0.66, 0.34, lerpf(0.32, 0.62, breath))
			draw_rect(r, pause_col, false, 1.6, true)
			return

		# 1. М'яка дихаюча базова рамка + делікатне внутрішнє сяйво по контуру
		var base_col: Color = Color(_primary_color.r, _primary_color.g, _primary_color.b, lerpf(0.45, 0.78, breath))
		draw_rect(r, base_col, false, 2.0, true)
		var inner_r: Rect2 = Rect2(r.position + Vector2(1.5, 1.5), r.size - Vector2(3.0, 3.0))
		var glow_col: Color = Color(_primary_color.r, _primary_color.g, _primary_color.b, lerpf(0.14, 0.28, breath))
		draw_rect(inner_r, glow_col, false, 1.5, true)

		# 2. Дві симетричні світлові іскри, що плавно й синхронно біжать по периметру слота
		const TRAIL_STEPS: int = 12
		const TRAIL_SPAN: float = 0.22
		for comet_idx: int in range(2):
			var head_t: float = fposmod(phase + float(comet_idx) * 0.5, 1.0)
			for s: int in range(TRAIL_STEPS):
				var frac0: float = float(s) / float(TRAIL_STEPS)
				var frac1: float = float(s + 1) / float(TRAIL_STEPS)
				var p0: Vector2 = _point_on_perimeter(head_t - frac0 * TRAIL_SPAN, r)
				var p1: Vector2 = _point_on_perimeter(head_t - frac1 * TRAIL_SPAN, r)
				var fade: float = pow(1.0 - frac0, 1.8)
				var seg_col: Color = _primary_color.lerp(_spark_color, pow(1.0 - frac0, 2.5))
				seg_col.a = fade * 0.96
				draw_line(p0, p1, seg_col, lerpf(1.2, 2.6, 1.0 - frac0), true)
			var head_p: Vector2 = _point_on_perimeter(head_t, r)
			draw_circle(head_p, 2.2, Color(_spark_color.r, _spark_color.g, _spark_color.b, 0.98))

## Повертає цифру клавіші на слоті (1..9, 0 для 10-го слота)
static func get_key_number(idx: int) -> int:
	return (idx + 1) % 10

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

	if _auto_ring == null:
		_auto_ring = _AutoPerimeterOverlay.new()
		_auto_ring.name = "AutoPerimeterOverlay"
		add_child(_auto_ring)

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
		_key_label.text = str(get_key_number(slot_index))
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
	_auto_enabled = false
	if _auto_ring != null:
		_auto_ring.configure(false, false)
	if _default_slot_tex != null:
		texture = _default_slot_tex
	_icon_rect.texture = null
	_icon_rect.modulate = Color.WHITE
	_count_label.hide()
	_key_label.text = str(get_key_number(slot_index))
	update_cooldown(0.0, 1.0)
	tooltip_text = LocalizationManager.tf("HOTBAR_EMPTY_TIP", [get_key_number(slot_index)])
	modulate = Color(0.90, 0.89, 0.86, 0.88)

## Встановлює прив'язаний витратний предмет, його поточну кількість у сумці та статус Авто-ХП / Авто-МП
func set_bound_item(item_template: ItemData, total_count: int, is_auto_enabled: bool = false) -> void:
	_ensure_visual_layers()
	if item_template == null:
		set_empty()
		return

	_bound_kind = "item"
	_bound_id = item_template.id
	_bound_item = item_template
	_bound_skill = null
	_bound_count = maxi(0, total_count)
	_key_label.text = str(get_key_number(slot_index))

	var auto_kind: InventoryComponent.AutoPotionKind = InventoryComponent.get_auto_potion_kind(item_template.id)
	var supports_auto: bool = auto_kind != InventoryComponent.AutoPotionKind.NONE
	_auto_enabled = supports_auto and is_auto_enabled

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
		modulate = Color.WHITE
	else:
		# Якщо зілля закінчились — слот лишається прив'язаним (приглушеним) і сам оживе після поповнення сумки
		_icon_rect.modulate = Color(0.45, 0.45, 0.48, 0.65)
		_count_label.text = "0"
		_count_label.add_theme_color_override("font_color", UIPalette.STAT_NEGATIVE)
		_count_label.show()
		modulate = Color(0.76, 0.75, 0.74, 0.88)

	if supports_auto:
		if _auto_ring != null:
			_auto_ring.configure(_auto_enabled, _bound_count <= 0)
		var auto_status_txt: String = LocalizationManager.t("HOTBAR_AUTO_ON", "Авто: УВІМК (ПКМ — вимк.)") if _auto_enabled else LocalizationManager.t("HOTBAR_AUTO_OFF", "Авто: ВИМК (ПКМ — увімк.)")
		tooltip_text = LocalizationManager.tf(
			"HOTBAR_AUTO_POTION_TIP",
			[item_template.get_localized_name(), _bound_count, get_key_number(slot_index), auto_status_txt],
			"%s ×%d\n[%d] / ЛКМ — випити • %s\nПеретягніть за межі панелі, щоб прибрати"
		)
	else:
		if _auto_ring != null:
			_auto_ring.configure(false, false)
		if _bound_count > 0:
			tooltip_text = LocalizationManager.tf("HOTBAR_ITEM_TIP", [item_template.get_localized_name(), _bound_count, get_key_number(slot_index)])
		else:
			tooltip_text = LocalizationManager.tf("HOTBAR_EMPTY_COUNT_TIP", [item_template.get_localized_name(), get_key_number(slot_index)])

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
	_auto_enabled = false
	if _auto_ring != null:
		_auto_ring.configure(false, false)
	_key_label.text = str(get_key_number(slot_index))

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
	tooltip_text = LocalizationManager.tf("HOTBAR_SKILL_TIP", [skill.get_localized_title(), rank, mp_int, get_key_number(slot_index)])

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
				if _bound_kind == "item" and InventoryComponent.get_auto_potion_kind(_bound_id) != InventoryComponent.AutoPotionKind.NONE:
					slot_auto_toggle_requested.emit(slot_index)
				else:
					slot_activated.emit(slot_index)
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
