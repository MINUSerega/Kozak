extends Node2D
class_name DamageNumber

## Створення спливаючого числа шкоди (звичайного або критичного)
static func spawn_damage(parent: Node, world_pos: Vector2, amount: int, is_critical: bool, is_player_target: bool = false) -> void:
	var text_val: String = LocalizationManager.tf("COMBAT_CRIT", [amount], "КРИТ! %d") if is_critical else str(amount)
	var color: Color = Color(1.0, 0.82, 0.22) if is_critical else (Color(1.0, 0.32, 0.32) if is_player_target else Color(1.0, 1.0, 1.0))
	spawn(parent, world_pos, text_val, color, is_critical)

## Створення спливаючого числа лікування
static func spawn_heal(parent: Node, world_pos: Vector2, amount: int) -> void:
	if amount <= 0:
		return
	spawn(parent, world_pos, "+%d" % amount, Color(0.35, 0.95, 0.45), false)

## Створення напису ухилення
static func spawn_evade(parent: Node, world_pos: Vector2) -> void:
	spawn(parent, world_pos, LocalizationManager.t("COMBAT_EVADE", "УХИЛЕННЯ"), Color(0.60, 0.85, 1.0), false)

## Базовий спавнер анімованого бойового тексту в координатах світу
static func spawn(parent: Node, world_pos: Vector2, text_value: String, color: Color, is_critical: bool = false) -> void:
	if parent == null or not is_instance_valid(parent):
		return

	var instance: DamageNumber = DamageNumber.new()
	instance.z_index = 60
	instance.global_position = world_pos + Vector2(randf_range(-24.0, 24.0), randf_range(-10.0, 10.0))
	parent.add_child(instance)
	instance._setup_and_animate(text_value, color, is_critical)

func _setup_and_animate(text_value: String, color: Color, is_critical: bool) -> void:
	var label: Label = Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(-90.0, -24.0)
	label.custom_minimum_size = Vector2(180.0, 40.0)
	label.add_theme_font_size_override("font_size", 32 if is_critical else 22)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.04, 0.95))
	label.add_theme_constant_override("outline_size", 5 if is_critical else 4)
	add_child(label)

	var rise_distance: float = 95.0 if is_critical else 65.0
	var duration: float = 0.95 if is_critical else 0.72
	var start_scale: Vector2 = Vector2(1.45, 1.45) if is_critical else Vector2(1.15, 1.15)
	scale = start_scale

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "global_position:y", global_position.y - rise_distance, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(self, "scale", Vector2.ONE, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "modulate:a", 0.0, duration * 0.45).set_delay(duration * 0.55)
	tween.finished.connect(queue_free)
