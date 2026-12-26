extends Node2D
class_name DamageNumber

## Стилі поведінки бойового тексту (визначають траєкторію, масштаб і тривалість)
enum Style {
	NORMAL_HIT,
	CRITICAL_HIT,
	PLAYER_HIT,
	HEAL,
	MANA,
	EVADE,
	NOTICE
}

const ANTI_OVERLAP_WINDOW_MSEC: int = 380
const ANTI_OVERLAP_DIST_X: float = 54.0
const ANTI_OVERLAP_DIST_Y: float = 30.0
const ANTI_OVERLAP_SHIFT_Y: float = 28.0

## Легкий буфер останніх спавнів для автоматичного розведення цифр у натовпі
static var _recent_spawns: Array[Dictionary] = []

var _elapsed: float = 0.0
var _duration: float = 0.80
var _velocity: Vector2 = Vector2.ZERO
var _gravity_y: float = 220.0
var _drag_x: float = 3.2
var _pop_time: float = 0.16
var _peak_scale: float = 1.22
var _settle_scale: float = 1.0

## Створення спливаючого числа шкоди (звичайного або критичного)
static func spawn_damage(
	parent: Node,
	world_pos: Vector2,
	amount: int,
	is_critical: bool,
	is_player_target: bool = false,
	hit_dir_x: float = 0.0
) -> void:
	var text_val: String = LocalizationManager.tf("COMBAT_CRIT", [amount], "КРИТ! %d") if is_critical else str(amount)
	var style: Style = Style.CRITICAL_HIT if is_critical else (Style.PLAYER_HIT if is_player_target else Style.NORMAL_HIT)
	var color: Color = Color(1.0, 0.85, 0.28) if is_critical else (Color(1.0, 0.34, 0.34) if is_player_target else Color(1.0, 0.99, 0.96))
	_spawn_styled(parent, world_pos, text_val, color, style, hit_dir_x)

## Створення спливаючого числа лікування ХП
static func spawn_heal(parent: Node, world_pos: Vector2, amount: int) -> void:
	if amount <= 0:
		return
	_spawn_styled(parent, world_pos, "+%d" % amount, Color(0.36, 0.96, 0.48), Style.HEAL, 0.0)

## Створення спливаючого числа відновлення МП
static func spawn_mana(parent: Node, world_pos: Vector2, amount: int) -> void:
	if amount <= 0:
		return
	_spawn_styled(parent, world_pos, "+%d MP" % amount, Color(0.42, 0.78, 1.0), Style.MANA, 0.0)

## Створення напису ухилення
static func spawn_evade(parent: Node, world_pos: Vector2, evade_dir_x: float = 0.0) -> void:
	_spawn_styled(parent, world_pos, LocalizationManager.t("COMBAT_EVADE", "УХИЛЕННЯ"), Color(0.62, 0.88, 1.0), Style.EVADE, evade_dir_x)

## Базовий спавнер анімованого бойового тексту в координатах світу (зворотно сумісний)
static func spawn(parent: Node, world_pos: Vector2, text_value: String, color: Color, is_critical: bool = false) -> void:
	var style: Style = Style.CRITICAL_HIT if is_critical else Style.NOTICE
	_spawn_styled(parent, world_pos, text_value, color, style, 0.0)

static func _spawn_styled(
	parent: Node,
	world_pos: Vector2,
	text_value: String,
	color: Color,
	style: Style,
	hit_dir_x: float
) -> void:
	if parent == null or not is_instance_valid(parent):
		return

	var spawn_pos: Vector2 = _resolve_non_overlapping_pos(world_pos)
	var instance: DamageNumber = DamageNumber.new()
	instance.z_index = 65 if style == Style.CRITICAL_HIT else 60
	instance.global_position = spawn_pos
	parent.add_child(instance)
	instance._configure(text_value, color, style, hit_dir_x)

static func _resolve_non_overlapping_pos(raw_pos: Vector2) -> Vector2:
	var now_ms: int = Time.get_ticks_msec()
	var kept: Array[Dictionary] = []
	for entry: Dictionary in _recent_spawns:
		if now_ms - int(entry.get("t", 0)) <= ANTI_OVERLAP_WINDOW_MSEC:
			kept.append(entry)
	_recent_spawns = kept

	var pos: Vector2 = raw_pos + Vector2(randf_range(-14.0, 14.0), randf_range(-6.0, 6.0))
	var attempts: int = 0
	while attempts < 6:
		var collided: bool = false
		for entry: Dictionary in _recent_spawns:
			var other: Vector2 = entry.get("p", Vector2.ZERO) as Vector2
			if absf(pos.x - other.x) < ANTI_OVERLAP_DIST_X and absf(pos.y - other.y) < ANTI_OVERLAP_DIST_Y:
				collided = true
				break
		if not collided:
			break
		attempts += 1
		var side_nudge: float = (18.0 if (attempts % 2 == 1) else -18.0) * float((attempts + 1) / 2)
		pos.y -= ANTI_OVERLAP_SHIFT_Y
		pos.x += side_nudge * 0.45

	_recent_spawns.append({"p": pos, "t": now_ms})
	if _recent_spawns.size() > 24:
		_recent_spawns.pop_front()
	return pos

func _configure(text_value: String, color: Color, style: Style, hit_dir_x: float) -> void:
	var is_crit: bool = (style == Style.CRITICAL_HIT)
	var font_size: int = 23
	match style:
		Style.CRITICAL_HIT:
			font_size = 34
		Style.NORMAL_HIT:
			font_size = 24
		Style.PLAYER_HIT:
			font_size = 23
		Style.HEAL, Style.MANA:
			font_size = 22
		Style.EVADE:
			font_size = 20
		Style.NOTICE:
			font_size = 22

	var label: Label = Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = Vector2(-140.0, -26.0)
	label.custom_minimum_size = Vector2(280.0, 52.0)
	var bold_f: Font = UIPalette.get_bold_font()
	if bold_f != null:
		label.add_theme_font_override("font", bold_f)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.035, 0.028, 0.022, 0.98))
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.72))
	label.add_theme_constant_override("outline_size", 6 if is_crit else 4)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(label)

	var dir_bias: float = signf(hit_dir_x) if not is_zero_approx(hit_dir_x) else (1.0 if randf() >= 0.5 else -1.0)

	match style:
		Style.CRITICAL_HIT:
			_duration = 1.06
			_velocity = Vector2(dir_bias * randf_range(58.0, 96.0), -185.0)
			_gravity_y = 250.0
			_drag_x = 2.6
			_pop_time = 0.18
			_peak_scale = 1.56
			_settle_scale = 1.04
		Style.NORMAL_HIT:
			_duration = 0.78
			_velocity = Vector2(dir_bias * randf_range(44.0, 82.0), -145.0)
			_gravity_y = 235.0
			_drag_x = 2.8
			_pop_time = 0.14
			_peak_scale = 1.24
			_settle_scale = 0.98
		Style.PLAYER_HIT:
			_duration = 0.82
			_velocity = Vector2(-dir_bias * randf_range(36.0, 68.0), -132.0)
			_gravity_y = 220.0
			_drag_x = 2.8
			_pop_time = 0.14
			_peak_scale = 1.22
			_settle_scale = 0.96
		Style.HEAL, Style.MANA:
			_duration = 0.90
			_velocity = Vector2(randf_range(-16.0, 16.0), -94.0)
			_gravity_y = 45.0
			_drag_x = 4.0
			_pop_time = 0.16
			_peak_scale = 1.18
			_settle_scale = 1.0
		Style.EVADE:
			_duration = 0.76
			_velocity = Vector2(dir_bias * randf_range(70.0, 98.0), -82.0)
			_gravity_y = 95.0
			_drag_x = 4.4
			_pop_time = 0.13
			_peak_scale = 1.16
			_settle_scale = 0.96
		_:
			_duration = 0.96
			_velocity = Vector2(0.0, -86.0)
			_gravity_y = 35.0
			_drag_x = 4.0
			_pop_time = 0.16
			_peak_scale = 1.18
			_settle_scale = 1.0

	scale = Vector2(0.55, 0.55)

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return

	# Параболічна траєкторія з м'яким опором повітря
	_velocity.x = lerpf(_velocity.x, 0.0, minf(1.0, _drag_x * delta))
	_velocity.y += _gravity_y * delta
	global_position += _velocity * delta

	# Еластичний pop-in у перші мілісекунди для виразності удару
	if _elapsed < _pop_time:
		var t: float = _elapsed / _pop_time
		var s: float = lerpf(0.55, _peak_scale, 1.0 - pow(1.0 - t, 3.0))
		scale = Vector2(s, s)
	elif _elapsed < _pop_time + 0.14:
		var t2: float = (_elapsed - _pop_time) / 0.14
		var s2: float = lerpf(_peak_scale, _settle_scale, t2)
		scale = Vector2(s2, s2)
	else:
		scale = Vector2(_settle_scale, _settle_scale)

	# Плавне згасання в останні 36% тривалості
	var fade_start: float = _duration * 0.64
	if _elapsed >= fade_start:
		var ft: float = (_elapsed - fade_start) / maxf(0.01, _duration - fade_start)
		modulate.a = clampf(1.0 - ft * ft, 0.0, 1.0)
