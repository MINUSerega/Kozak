extends Node
class_name RecipeDB

## Шлях до CSV-таблиці рецептів багатошарового крафту
const CSV_PATH: String = "res://data/source/recipes.csv"

static var _instance: RecipeDB = null

# Упорядкований список усіх рецептів та швидкий пошук за ID
var _recipes_order: Array[String] = []
var _recipes: Dictionary = {}

## Повертає активний екземпляр бази рецептів
static func get_instance() -> RecipeDB:
	return _instance

func _ready() -> void:
	_instance = self
	reload_database()

## Повне перезавантаження рецептів із CSV
func reload_database() -> void:
	_recipes_order.clear()
	_recipes.clear()
	_load_from_csv()

func get_all_recipes() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for r_id: String in _recipes_order:
		result.append(_recipes[r_id] as Dictionary)
	return result

func get_recipe(recipe_id: String) -> Dictionary:
	return _recipes.get(recipe_id, {}) as Dictionary

## Перевіряє, чи має гравець достатньо золота та всіх інгредієнтів для крафту
func can_craft(recipe_id: String, player: Player) -> bool:
	if player == null or not is_instance_valid(player) or not _recipes.has(recipe_id):
		return false

	var recipe: Dictionary = _recipes[recipe_id] as Dictionary
	var gold_cost: int = int(recipe.get("gold_cost", 0))
	if player.gold < gold_cost:
		return false

	var ingredients: Array = recipe.get("ingredients", []) as Array
	for ing_var: Variant in ingredients:
		if ing_var is Dictionary:
			var ing: Dictionary = ing_var as Dictionary
			var req_id: String = str(ing.get("item_id", ""))
			var req_qty: int = int(ing.get("qty", 1))
			if player.count_item_by_id(req_id) < req_qty:
				return false

	return true

## Виконує крафт: списує ресурси й золото, видає готовий предмет і досвід
func craft_recipe(recipe_id: String, player: Player) -> ItemData:
	if not can_craft(recipe_id, player):
		return null

	var recipe: Dictionary = _recipes[recipe_id] as Dictionary
	var item_db: Node = get_node_or_null("/root/ItemDB")
	if item_db == null or not item_db.has_method("create_item"):
		return null

	var result_id: String = str(recipe.get("result_item_id", ""))
	var result_qty: int = maxi(1, int(recipe.get("result_qty", 1)))
	var created_var: Variant = item_db.call("create_item", result_id, result_qty)
	if not (created_var is ItemData):
		push_error("RecipeDB: Не знайдено цільовий предмет рецепта -> " + result_id)
		return null

	var gold_cost: int = int(recipe.get("gold_cost", 0))
	if gold_cost > 0:
		player.spend_gold(gold_cost)

	var ingredients: Array = recipe.get("ingredients", []) as Array
	for ing_var: Variant in ingredients:
		if ing_var is Dictionary:
			var ing: Dictionary = ing_var as Dictionary
			player.remove_item_by_id(str(ing.get("item_id", "")), int(ing.get("qty", 1)))

	var crafted_item: ItemData = created_var as ItemData
	player.add_item(crafted_item)

	var xp_val: int = int(recipe.get("xp_reward", 0))
	if xp_val > 0:
		player.add_experience(xp_val)

	return crafted_item

func _load_from_csv() -> void:
	if not FileAccess.file_exists(CSV_PATH):
		push_warning("RecipeDB: Файл рецептів не знайдено -> " + CSV_PATH)
		return

	var file: FileAccess = FileAccess.open(CSV_PATH, FileAccess.READ)
	if file == null:
		push_error("RecipeDB: Не вдалося відкрити файл -> " + CSV_PATH)
		return

	var first_line: String = file.get_line()
	var delim: String = ";" if first_line.contains(";") else ","
	file.seek(0)

	var _headers: PackedStringArray = file.get_csv_line(delim)

	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line(delim)
		if row.size() < 7:
			continue

		var recipe_id: String = row[0].strip_edges()
		if recipe_id.is_empty():
			continue

		var ingredients_list: Array[Dictionary] = []
		var raw_ing: String = row[6].strip_edges()
		for part: String in raw_ing.split("|", false):
			var kv: PackedStringArray = part.split(":")
			if kv.size() >= 2:
				ingredients_list.append({
					"item_id": kv[0].strip_edges(),
					"qty": maxi(1, kv[1].to_int())
				})

		_recipes_order.append(recipe_id)
		_recipes[recipe_id] = {
			"id": recipe_id,
			"category": row[1].strip_edges(),
			"result_item_id": row[2].strip_edges(),
			"result_qty": maxi(1, row[3].to_int()),
			"gold_cost": maxi(0, row[4].to_int()),
			"xp_reward": maxi(0, row[5].to_int()),
			"ingredients": ingredients_list
		}

	file.close()
