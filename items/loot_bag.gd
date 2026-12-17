extends Area2D
class_name LootBag

## Час життя мішечка з лутом у секундах до автоматичного зникнення
@export var lifetime_seconds: float = 1200.0

# Список предметів усередині мішечка
var items_inside: Array[ItemData] = []
var player_in_range: Node2D = null

@onready var label: Label = $Label as Label

func _ready() -> void:
	if label != null:
		label.text = LocalizationManager.t("WORLD_PROMPT_LOOT")
		label.hide()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)

	# Автоматичне очищення мішка через заданий час
	var despawn_timer: SceneTreeTimer = get_tree().create_timer(lifetime_seconds)
	despawn_timer.timeout.connect(_on_despawn_timeout)

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _on_language_changed(_locale: String) -> void:
	if label != null:
		label.text = LocalizationManager.t("WORLD_PROMPT_LOOT")

func _on_despawn_timeout() -> void:
	if is_instance_valid(self):
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player"):
		player_in_range = body
		if label != null:
			label.show()

func _on_body_exited(body: Node2D) -> void:
	if body == player_in_range:
		player_in_range = null
		if label != null:
			label.hide()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and player_in_range != null and is_instance_valid(player_in_range):
		loot_items()

## Передача всіх предметів із мішечка в інвентар гравця
func loot_items() -> void:
	if items_inside.is_empty():
		queue_free()
		return

	if player_in_range != null and is_instance_valid(player_in_range) and player_in_range.has_method("add_item"):
		for item: ItemData in items_inside:
			if item != null:
				player_in_range.call("add_item", item)

	queue_free()
