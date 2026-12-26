extends Resource
class_name RecipeData

@export_category("Рецепт Крафту")
@export var id: String = ""
@export var category: String = ""
@export var result_item_id: String = ""
@export var result_qty: int = 1
@export var gold_cost: int = 0
@export var xp_reward: int = 0

## Список необхідних інгредієнтів (типізовані пари item_id + quantity)
var ingredients: Array[ItemQuantity] = []

## Повертає нейтральний код ремісничої станції ("alchemy", "cooking" або "blacksmith")
func get_station_id() -> String:
	var cat_norm: String = category.strip_edges().to_lower()
	if cat_norm == "alchemy" or cat_norm == "алхімія" or cat_norm == "potions" or cat_norm == "зілля та сувої":
		return "alchemy"
	if cat_norm == "cooking" or cat_norm == "кулінарія":
		return "cooking"
	return "blacksmith"
