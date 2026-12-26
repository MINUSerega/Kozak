extends Node
class_name TimeManager

## Фази доби для освітлення, розкладу NPC та поведінки мобів
enum DayPhase {
	NIGHT,
	DAWN,
	DAY,
	DUSK
}

## Сигнал оновлення ігрового часу (поточна година 0..24 та номер дня)
signal time_updated(hour: float, day: int)
## Сигнал переходу між фазами доби (Ніч / Світанок / День / Захід)
signal phase_changed(new_phase: DayPhase)
## Сигнал настання ранку (06:00 — вимикання ліхтарів, пробудження NPC)
signal day_started(day_number: int)
## Сигнал настання ночі (20:00 — вмикання ліхтарів і вікон, нічний режим NPC)
signal night_started(day_number: int)

## Тривалість повної ігрової доби (24 ігрові години) у реальних секундах
@export var day_length_seconds: float = 480.0
## Стартова година при новій грі (8.0 = 08:00 ранку)
@export var start_hour: float = 8.0

static var _instance: TimeManager = null

var current_day: int = 1
var time_of_day: float = 8.0
var time_scale: float = 1.0
var is_paused: bool = false

var _current_phase: DayPhase = DayPhase.DAY
var _was_night: bool = false
var _cached_player: Player = null
var _player_lookup_cooldown: float = 0.0

## Повертає активний екземпляр менеджера часу
static func get_instance() -> TimeManager:
	return _instance

func _ready() -> void:
	_instance = self
	time_of_day = fposmod(start_hour, 24.0)
	_current_phase = _calculate_phase(time_of_day)
	_was_night = is_night()

func _process(delta: float) -> void:
	if is_paused or get_tree().paused:
		return
	if day_length_seconds <= 0.0:
		return

	# Просуваємо ігровий час лише під час активної ігрової сцени світу (з кешем посилання без group-lookup щокадру)
	if _cached_player == null or not is_instance_valid(_cached_player):
		_player_lookup_cooldown -= delta
		if _player_lookup_cooldown > 0.0:
			return
		_player_lookup_cooldown = 0.35
		var found_p: Node = get_tree().get_first_node_in_group("Player")
		if found_p is Player:
			_cached_player = found_p as Player
		else:
			return

	var hours_per_second: float = 24.0 / day_length_seconds
	var prev_hour: float = time_of_day
	time_of_day += hours_per_second * delta * time_scale

	if time_of_day >= 24.0:
		var extra_days: int = int(floor(time_of_day / 24.0))
		current_day += extra_days
		time_of_day = fposmod(time_of_day, 24.0)

	_check_phase_and_night_transitions(prev_hour)
	time_updated.emit(time_of_day, current_day)

## Миттєве встановлення години доби (для Адмін-панелі F1, сну чи завантаження збереження)
func set_time(hour: float, day: int = -1) -> void:
	if day >= 1:
		current_day = day
	var prev_hour: float = time_of_day
	time_of_day = fposmod(hour, 24.0)
	_check_phase_and_night_transitions(prev_hour)
	time_updated.emit(time_of_day, current_day)

## Зміна прискорення плину часу (1.0 = нормально, 20.0 = прискорений тест циклу)
func set_time_scale(new_scale: float) -> void:
	time_scale = clampf(new_scale, 0.0, 200.0)

## Скидання часу до старту нової гри
func reset_to_new_game() -> void:
	current_day = 1
	time_scale = 1.0
	set_time(start_hour, 1)

## Чи вважається зараз нічний час (для ліхтарів, вікон будинків та нічного ШІ)
func is_night() -> bool:
	return time_of_day >= 20.0 or time_of_day < 6.0

## Поточна фаза доби
func get_current_phase() -> DayPhase:
	return _current_phase

## Локалізована назва поточної пори доби
func get_phase_name_uk() -> String:
	match _current_phase:
		DayPhase.DAWN:
			return LocalizationManager.t("TIME_PHASE_DAWN", "Світанок")
		DayPhase.DAY:
			return LocalizationManager.t("TIME_PHASE_DAY", "День")
		DayPhase.DUSK:
			return LocalizationManager.t("TIME_PHASE_DUSK", "Захід")
		_:
			return LocalizationManager.t("TIME_PHASE_NIGHT", "Ніч")

## Форматований рядок часу (наприклад: "День 1 • 08:15" / "Day 1 • 08:15")
func get_formatted_time() -> String:
	var h: int = int(floor(time_of_day)) % 24
	var m: int = int(floor((time_of_day - floor(time_of_day)) * 60.0)) % 60
	return LocalizationManager.tf("TIME_DAY_FMT", [current_day, h, m], "День %d • %02d:%02d")

## Плавний колір глобального освітлення CanvasModulate для поточної години
## Вдень тримаємо ~0.92, щоб разом із DirectionalLight2D (~0.08) сума дорівнювала рівно 1.0 без пересвіту текстур
func get_ambient_color() -> Color:
	var night_col: Color = Color(0.08, 0.11, 0.22, 1.0)
	var dawn_col: Color = Color(0.84, 0.68, 0.56, 1.0)
	var day_col: Color = Color(0.92, 0.93, 0.96, 1.0)
	var dusk_col: Color = Color(0.82, 0.58, 0.48, 1.0)

	if time_of_day >= 5.0 and time_of_day < 6.5:
		return night_col.lerp(dawn_col, (time_of_day - 5.0) / 1.5)
	elif time_of_day >= 6.5 and time_of_day < 8.0:
		return dawn_col.lerp(day_col, (time_of_day - 6.5) / 1.5)
	elif time_of_day >= 8.0 and time_of_day < 18.0:
		return day_col
	elif time_of_day >= 18.0 and time_of_day < 19.5:
		return day_col.lerp(dusk_col, (time_of_day - 18.0) / 1.5)
	elif time_of_day >= 19.5 and time_of_day < 21.0:
		return dusk_col.lerp(night_col, (time_of_day - 19.5) / 1.5)
	return night_col

## Плавний колір неба для заднього фону SkyLayer
func get_sky_color() -> Color:
	var night_sky: Color = Color(0.02, 0.04, 0.11, 1.0)
	var dawn_sky: Color = Color(0.86, 0.52, 0.40, 1.0)
	var day_sky: Color = Color(0.38, 0.68, 0.94, 1.0)
	var dusk_sky: Color = Color(0.76, 0.36, 0.32, 1.0)

	if time_of_day >= 5.0 and time_of_day < 6.5:
		return night_sky.lerp(dawn_sky, (time_of_day - 5.0) / 1.5)
	elif time_of_day >= 6.5 and time_of_day < 8.5:
		return dawn_sky.lerp(day_sky, (time_of_day - 6.5) / 2.0)
	elif time_of_day >= 8.5 and time_of_day < 17.5:
		return day_sky
	elif time_of_day >= 17.5 and time_of_day < 19.5:
		return day_sky.lerp(dusk_sky, (time_of_day - 17.5) / 2.0)
	elif time_of_day >= 19.5 and time_of_day < 21.5:
		return dusk_sky.lerp(night_sky, (time_of_day - 19.5) / 2.0)
	return night_sky

func _calculate_phase(hour: float) -> DayPhase:
	if hour >= 5.0 and hour < 7.5:
		return DayPhase.DAWN
	elif hour >= 7.5 and hour < 18.5:
		return DayPhase.DAY
	elif hour >= 18.5 and hour < 21.0:
		return DayPhase.DUSK
	return DayPhase.NIGHT

func _check_phase_and_night_transitions(_prev_hour: float) -> void:
	var next_phase: DayPhase = _calculate_phase(time_of_day)
	if next_phase != _current_phase:
		_current_phase = next_phase
		phase_changed.emit(_current_phase)

	var night_now: bool = is_night()
	if night_now != _was_night:
		_was_night = night_now
		if night_now:
			night_started.emit(current_day)
		else:
			day_started.emit(current_day)

## Серіалізація ігрового часу для SaveManager / Steam Cloud
func to_dict() -> Dictionary:
	return {
		"current_day": current_day,
		"time_of_day": time_of_day
	}

## Відновлення ігрового часу зі збереження
func from_dict(data: Dictionary) -> void:
	var saved_day: int = maxi(1, int(data.get("current_day", 1)))
	var saved_hour: float = float(data.get("time_of_day", start_hour))
	set_time(saved_hour, saved_day)
