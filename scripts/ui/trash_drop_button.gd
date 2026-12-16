extends Button
class_name TrashDropButton

## Сигнал скидання предмета з інвентарю безпосередньо на іконку кошика
signal item_dropped_on_trash(inventory_index: int)

var _drag_hovering: bool = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT:
		if _drag_hovering:
			_drag_hovering = false
			modulate = Color.WHITE

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary):
		return false
	var payload: Dictionary = data as Dictionary
	var can_drop: bool = str(payload.get("source", "")) == "inventory" and int(payload.get("inventory_index", -1)) >= 0
	if can_drop and not _drag_hovering:
		_drag_hovering = true
		modulate = Color(1.35, 0.72, 0.68, 1.0)
	return can_drop

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	_drag_hovering = false
	modulate = Color.WHITE
	if not (data is Dictionary):
		return
	var payload: Dictionary = data as Dictionary
	if str(payload.get("source", "")) == "inventory":
		var inv_idx: int = int(payload.get("inventory_index", -1))
		if inv_idx >= 0:
			item_dropped_on_trash.emit(inv_idx)
