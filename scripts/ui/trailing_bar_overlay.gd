extends Control
class_name TrailingBarOverlay

## ААА-шлейф отриманої шкоди поверх будь-якої смужки HP (ProgressBar або TextureProgressBar).
## Малює лише втрачений сегмент [current .. trail] без зміни структури .tscn і зупиняє _process() у спокої.

@export var hold_duration: float = 0.22
@export var catchup_rate: float = 4.6
@export var catchup_min_speed: float = 0.22

var _inset: Vector4 = Vector4(2.0, 2.0, 2.0, 2.0)
var _trail_color: Color = Color(0.98, 0.84, 0.48, 0.94)
var _current_ratio: float = 1.0
var _trail_ratio: float = 1.0
var _hold_timer: float = 0.0

static func attach(
	bar: Range,
	inset_px: Vector4 = Vector4(2.0, 2.0, 2.0, 2.0),
	trail_color: Color = Color(0.98, 0.84, 0.48, 0.94)
) -> TrailingBarOverlay:
	if bar == null or not is_instance_valid(bar):
		return null
	var existing: TrailingBarOverlay = bar.get_node_or_null("DamageTrailOverlay") as TrailingBarOverlay
	if existing != null:
		return existing

	var overlay: TrailingBarOverlay = TrailingBarOverlay.new()
	overlay.name = "DamageTrailOverlay"
	overlay._inset = inset_px
	overlay._trail_color = trail_color
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.add_child(overlay)
	# Тримаємо позаду текстового HPLabel (індекс 0), але поверх самої текстури бару
	bar.move_child(overlay, 0)
	overlay.snap_to(bar.value, bar.max_value)
	return overlay

func _ready() -> void:
	set_process(false)

## Миттєва синхронізація без шлейфу (при старті, перемиканні таргету або респавні)
func snap_to(current_val: float, max_val: float) -> void:
	var safe_max: float = maxf(1.0, max_val)
	var ratio: float = clampf(current_val / safe_max, 0.0, 1.0)
	_current_ratio = ratio
	_trail_ratio = ratio
	_hold_timer = 0.0
	set_process(false)
	queue_redraw()

## Оновлення значення ХП: при зменшенні залишає золотистий шлейф, при лікуванні миттєво підтягує
func set_health_value(current_val: float, max_val: float) -> void:
	var safe_max: float = maxf(1.0, max_val)
	var new_ratio: float = clampf(current_val / safe_max, 0.0, 1.0)

	if new_ratio < _current_ratio - 0.0005:
		_trail_ratio = maxf(_trail_ratio, _current_ratio)
		_current_ratio = new_ratio
		_hold_timer = hold_duration
		set_process(true)
		queue_redraw()
	else:
		_current_ratio = new_ratio
		if _trail_ratio <= _current_ratio + 0.001:
			_trail_ratio = _current_ratio
			_hold_timer = 0.0
			set_process(false)
		queue_redraw()

func _process(delta: float) -> void:
	if _trail_ratio <= _current_ratio + 0.001:
		_trail_ratio = _current_ratio
		set_process(false)
		queue_redraw()
		return

	if _hold_timer > 0.0:
		_hold_timer = maxf(0.0, _hold_timer - delta)
		return

	var gap: float = _trail_ratio - _current_ratio
	var step: float = maxf(catchup_min_speed, gap * catchup_rate) * delta
	_trail_ratio = maxf(_current_ratio, _trail_ratio - step)
	if _trail_ratio <= _current_ratio + 0.001:
		_trail_ratio = _current_ratio
		set_process(false)
	queue_redraw()

func _draw() -> void:
	if _trail_ratio <= _current_ratio + 0.002:
		return
	var inner_w: float = size.x - _inset.x - _inset.z
	var inner_h: float = size.y - _inset.y - _inset.w
	if inner_w <= 2.0 or inner_h <= 1.0:
		return

	var x0: float = _inset.x + inner_w * _current_ratio
	var x1: float = _inset.x + inner_w * _trail_ratio
	var seg_w: float = maxf(1.0, x1 - x0)
	var seg_rect: Rect2 = Rect2(x0, _inset.y, seg_w, inner_h)

	# 1. Теплий золотисто-бурштиновий корпус шлейфу шкоди
	draw_rect(seg_rect, _trail_color, true)

	# 2. М'який світлий блік зверху та тінь знизу для об'ємності
	var bevel_h: float = maxf(1.0, inner_h * 0.26)
	draw_rect(Rect2(x0, _inset.y, seg_w, bevel_h), Color(1.0, 0.97, 0.88, 0.50), true)
	draw_rect(Rect2(x0, _inset.y + inner_h - bevel_h, seg_w, bevel_h), Color(0.45, 0.22, 0.06, 0.36), true)

	# 3. Яскрава 2px грань на стику зі свіжою лінією ХП
	var edge_w: float = minf(2.0, seg_w)
	draw_rect(Rect2(x0, _inset.y, edge_w, inner_h), Color(1.0, 0.96, 0.84, 0.88), true)
