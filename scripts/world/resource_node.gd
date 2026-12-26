extends Area2D
class_name ResourceNode

## Сигнал успішного збору ресурсу гравцем
signal resource_gathered(item_id: String, quantity: int)

enum ResourceType {
	TREE,
	ORE,
	HERB
}

@export_category("Параметри ресурсу")
@export var resource_type: ResourceType = ResourceType.TREE
## ID ресурсу з ItemDB (якщо порожньо — вибирається автоматично за типом: дерево / руда / трава)
@export var drop_item_id: String = ""
@export var min_yield: int = 2
@export var max_yield: int = 4
@export var hits_required: int = 3
## Тривалість збору ресурсу в секундах (рух A/D або удар ворога переривають дію)
@export var gather_duration: float = 1.45
@export var xp_reward: int = 12
@export var respawn_time: float = 35.0

var _is_gathering: bool = false
var _gather_elapsed: float = 0.0
var _gather_tick_timer: float = 0.0
var _active_duration: float = 1.45
var _is_depleted: bool = false
var _player_in_range: Player = null

var _visual_root: Node2D = null
var _prompt_label: Label = null
var _progress_bar: ProgressBar = null

func _ready() -> void:
	add_to_group("ResourceNode")
	collision_layer = 0
	collision_mask = 2 # Layer 2 = Player

	if drop_item_id.is_empty():
		drop_item_id = _get_default_item_id()
	if resource_type == ResourceType.HERB and is_equal_approx(gather_duration, 1.45):
		gather_duration = 0.55

	_active_duration = maxf(0.25, gather_duration)
	set_process(false)
	_ensure_structure()
	_bind_settings()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _exit_tree() -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		if settings.settings_changed.is_connected(_refresh_ui_visibility):
			settings.settings_changed.disconnect(_refresh_ui_visibility)
		if settings.hud_hidden_changed.is_connected(_on_hud_hidden_changed):
			settings.hud_hidden_changed.disconnect(_on_hud_hidden_changed)
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _on_language_changed(_locale: String) -> void:
	if _prompt_label != null:
		_prompt_label.text = _get_action_prompt()

func _get_default_item_id() -> String:
	match resource_type:
		ResourceType.ORE:
			return "res_0004"
		ResourceType.HERB:
			return "res_0005"
		_:
			return "res_0003"

func _get_action_prompt() -> String:
	match resource_type:
		ResourceType.ORE:
			return LocalizationManager.t("WORLD_PROMPT_ORE")
		ResourceType.HERB:
			return LocalizationManager.t("WORLD_PROMPT_HERB")
		_:
			return LocalizationManager.t("WORLD_PROMPT_TREE")

func _ensure_structure() -> void:
	if get_node_or_null("CollisionShape2D") == null:
		var col: CollisionShape2D = CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = 125.0
		col.shape = circle
		col.position = Vector2(0.0, -55.0)
		add_child(col)

	_visual_root = get_node_or_null("Visuals") as Node2D
	if _visual_root == null:
		_visual_root = get_node_or_null("Sprite2D") as Node2D
	if _visual_root == null:
		_visual_root = _build_placeholder_visual()
		add_child(_visual_root)
	else:
		# Якщо в шаблоні .tscn лишився лише редакторний маркер — підставляємо силует за типом ресурсу (дерево/руда/трава)
		var editor_marker: Node = _visual_root.get_node_or_null("EditorPlaceholder")
		if _visual_root.get_child_count() == 0 or (_visual_root.get_child_count() == 1 and editor_marker != null):
			if editor_marker != null:
				editor_marker.queue_free()
			_populate_placeholder_visual(_visual_root)

	_prompt_label = get_node_or_null("PromptLabel") as Label
	if _prompt_label == null:
		_prompt_label = Label.new()
		_prompt_label.name = "PromptLabel"
		_prompt_label.position = Vector2(-110.0, -210.0 if resource_type == ResourceType.TREE else -125.0)
		_prompt_label.custom_minimum_size = Vector2(220.0, 28.0)
		add_child(_prompt_label)
	else:
		_prompt_label.position.y = -210.0 if resource_type == ResourceType.TREE else -125.0
	UIPalette.style_world_label(_prompt_label, Color(0.55, 0.96, 0.62), scale, 15)
	_prompt_label.text = _get_action_prompt()
	_prompt_label.hide()

	_progress_bar = get_node_or_null("GatherProgress") as ProgressBar
	var bar_top_y: float = -176.0 if resource_type == ResourceType.TREE else -92.0
	if _progress_bar == null:
		_progress_bar = ProgressBar.new()
		_progress_bar.name = "GatherProgress"
		add_child(_progress_bar)
	UIPalette.style_overhead_hp_bar(_progress_bar, scale, bar_top_y)
	_progress_bar.max_value = _active_duration
	_progress_bar.value = 0.0
	_progress_bar.hide()

## Стилізований прототип дерева / рудної жили / трави (поки в редакторі не призначено власний спрайт)
func _build_placeholder_visual() -> Node2D:
	var root: Node2D = Node2D.new()
	root.name = "Visuals"
	_populate_placeholder_visual(root)
	return root

func _populate_placeholder_visual(root: Node2D) -> void:
	match resource_type:
		ResourceType.TREE:
			var trunk: Polygon2D = Polygon2D.new()
			trunk.polygon = PackedVector2Array([
				Vector2(-16, -95), Vector2(16, -95), Vector2(22, 0), Vector2(-22, 0)
			])
			trunk.color = Color(0.38, 0.24, 0.14)
			root.add_child(trunk)

			var crown: Polygon2D = Polygon2D.new()
			crown.polygon = PackedVector2Array([
				Vector2(0, -210), Vector2(68, -145), Vector2(56, -85), Vector2(-56, -85), Vector2(-68, -145)
			])
			crown.color = Color(0.18, 0.48, 0.22)
			root.add_child(crown)

		ResourceType.ORE:
			var rock: Polygon2D = Polygon2D.new()
			rock.polygon = PackedVector2Array([
				Vector2(-52, 0), Vector2(-44, -46), Vector2(-12, -74), Vector2(28, -66), Vector2(54, -34), Vector2(50, 0)
			])
			rock.color = Color(0.36, 0.38, 0.42)
			root.add_child(rock)

			var vein: Polygon2D = Polygon2D.new()
			vein.polygon = PackedVector2Array([
				Vector2(-14, -52), Vector2(12, -46), Vector2(22, -22), Vector2(-4, -26)
			])
			vein.color = Color(0.75, 0.56, 0.34)
			root.add_child(vein)

		ResourceType.HERB:
			var stem: Polygon2D = Polygon2D.new()
			stem.polygon = PackedVector2Array([
				Vector2(-24, 0), Vector2(-34, -34), Vector2(-6, -24), Vector2(0, -56), Vector2(8, -24), Vector2(34, -36), Vector2(24, 0)
			])
			stem.color = Color(0.24, 0.72, 0.34)
			root.add_child(stem)

			var blossom: Polygon2D = Polygon2D.new()
			blossom.polygon = PackedVector2Array([
				Vector2(-10, -56), Vector2(0, -70), Vector2(10, -56), Vector2(0, -46)
			])
			blossom.color = Color(0.95, 0.85, 0.25)
			root.add_child(blossom)

func _bind_settings() -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		settings.settings_changed.connect(_refresh_ui_visibility)
		settings.hud_hidden_changed.connect(_on_hud_hidden_changed)
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)

func _unhandled_input(event: InputEvent) -> void:
	if _is_depleted or _is_gathering or _player_in_range == null or not is_instance_valid(_player_in_range) or _player_in_range.is_dead:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return

	if event.is_action_pressed("interact"):
		if _start_gathering():
			get_viewport().set_input_as_handled()

func _start_gathering() -> bool:
	if _player_in_range == null or not is_instance_valid(_player_in_range):
		return false
	if _player_in_range.is_busy_with_action():
		return false
	# Нема місця в сумці — не починаємо видобуток, щоб ресурс не зник без видачі здобутку
	if not _has_room_for_drop():
		_player_in_range.notify_inventory_full()
		return false
	if not _player_in_range.begin_gathering(self):
		return false

	_is_gathering = true
	_gather_elapsed = 0.0
	_gather_tick_timer = 0.0
	_active_duration = maxf(0.25, gather_duration)
	set_process(true)

	if _prompt_label != null:
		_prompt_label.hide()
	if _progress_bar != null:
		_progress_bar.max_value = _active_duration
		_progress_bar.value = 0.0
		_progress_bar.show()

	_trigger_gather_hit_feedback()
	return true

func _process(delta: float) -> void:
	if not _is_gathering:
		set_process(false)
		return
	if _player_in_range == null or not is_instance_valid(_player_in_range) or _player_in_range.is_dead or not _player_in_range.is_gathering:
		cancel_gathering()
		return

	_gather_elapsed += delta
	_gather_tick_timer += delta
	if _progress_bar != null:
		_progress_bar.value = minf(_active_duration, _gather_elapsed)

	# Ритмічні удари й звук кожні ~0.48 с під час рубки дерева або видобутку руди
	if _gather_tick_timer >= 0.48 and _gather_elapsed < _active_duration - 0.12:
		_gather_tick_timer = 0.0
		_trigger_gather_hit_feedback()

	if _gather_elapsed >= _active_duration:
		_complete_gathering()

func _trigger_gather_hit_feedback() -> void:
	_play_hit_shake()
	AudioManager.play_sfx("gather_hit")
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		settings.rumble_gamepad(0.20, 0.12, 0.07)

## Перериває поточний збір ресурсу (викликається при русі гравця, ударі ворога або виході із зони)
func cancel_gathering() -> void:
	if not _is_gathering:
		return
	_is_gathering = false
	_gather_elapsed = 0.0
	_gather_tick_timer = 0.0
	set_process(false)
	if _progress_bar != null:
		_progress_bar.value = 0.0
		_progress_bar.hide()
	if _player_in_range != null and is_instance_valid(_player_in_range):
		_player_in_range.end_gathering(self)
	_refresh_ui_visibility()

## Перевіряє, чи є місце в сумці гравця хоча б для мінімальної кількості здобутку
func _has_room_for_drop() -> bool:
	if _player_in_range == null or not is_instance_valid(_player_in_range):
		return true
	var item_db: ItemDB = GameDB.items
	if item_db == null:
		return true
	var probe: ItemData = item_db.create_item(drop_item_id, maxi(1, min_yield))
	if probe == null:
		return true
	return _player_in_range.get_addable_quantity(probe) > 0

func _complete_gathering() -> void:
	_is_gathering = false
	_gather_elapsed = 0.0
	_gather_tick_timer = 0.0
	set_process(false)
	_is_depleted = true
	if _player_in_range != null and is_instance_valid(_player_in_range):
		_player_in_range.end_gathering(self)
	if _prompt_label != null:
		_prompt_label.hide()
	if _progress_bar != null:
		_progress_bar.hide()

	var qty: int = randi_range(maxi(1, min_yield), maxi(min_yield, max_yield))
	var item_db: ItemDB = GameDB.items
	var item_name: String = drop_item_id

	if item_db != null and _player_in_range != null:
		var item_data: ItemData = item_db.create_item(drop_item_id, qty)
		if item_data != null:
			item_name = item_data.get_localized_name()
			qty = _player_in_range.add_item(item_data)

	if _player_in_range != null and xp_reward > 0:
		_player_in_range.add_experience(xp_reward)

	if get_tree().current_scene != null and qty > 0:
		var settings: GameSettings = GameSettings.get_instance()
		if settings == null or not settings.hud_hidden:
			DamageNumber.spawn(
				get_tree().current_scene,
				global_position + Vector2(0.0, -110.0),
				"+%d %s" % [qty, item_name],
				Color(0.55, 0.96, 0.62),
				false
			)

	if _player_in_range != null and qty > 0 and _player_in_range.achievements != null:
		_player_in_range.achievements.add_stat("resources_gathered", float(qty), _player_in_range)

	resource_gathered.emit(drop_item_id, qty)

	# Візуальний стан виснаження (пеньок / порожня жила) до респавну
	if _visual_root != null:
		_visual_root.modulate = Color(0.45, 0.45, 0.45, 0.35)
		_visual_root.scale.y = 0.45

	await get_tree().create_timer(respawn_time).timeout
	if is_instance_valid(self):
		_respawn_node()

func _respawn_node() -> void:
	_is_depleted = false
	_is_gathering = false
	_gather_elapsed = 0.0
	if _visual_root != null:
		_visual_root.modulate = Color.WHITE
		_visual_root.scale.y = 1.0
	if _progress_bar != null:
		_progress_bar.max_value = _active_duration
		_progress_bar.value = 0.0
		_progress_bar.hide()
	_refresh_ui_visibility()

func _play_hit_shake() -> void:
	if _visual_root == null or not is_instance_valid(_visual_root):
		return
	var orig_x: float = _visual_root.position.x
	var tween: Tween = create_tween()
	tween.tween_property(_visual_root, "position:x", orig_x + 7.0, 0.04)
	tween.tween_property(_visual_root, "position:x", orig_x - 7.0, 0.05)
	tween.tween_property(_visual_root, "position:x", orig_x, 0.04)

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_player_in_range = body as Player
		_refresh_ui_visibility()

func _on_body_exited(body: Node2D) -> void:
	if body == _player_in_range:
		cancel_gathering()
		_player_in_range = null
		if _prompt_label != null:
			_prompt_label.hide()

func _on_hud_hidden_changed(_hidden: bool) -> void:
	_refresh_ui_visibility()

func _refresh_ui_visibility() -> void:
	if _prompt_label == null:
		return
	var settings: GameSettings = GameSettings.get_instance()
	var hide_all: bool = settings != null and settings.hud_hidden
	var can_show: bool = (
		not hide_all
		and not _is_depleted
		and not _is_gathering
		and _player_in_range != null
		and is_instance_valid(_player_in_range)
		and not _player_in_range.is_dead
	)
	_prompt_label.visible = can_show
