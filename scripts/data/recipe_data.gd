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
