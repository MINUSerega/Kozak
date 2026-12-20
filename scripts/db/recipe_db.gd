extends Node
class_name RecipeDB

## Шлях до CSV-таблиці рецептів багатошарового крафту
const CSV_PATH: String = "res://data/source/recipes.csv"

static var _instance: RecipeDB = null

# Упорядкований список усіх рецептів та типізований кеш за ID: { recipe_id (String): RecipeData }
var _recipes_order: Array[String] = []
var _recipes: Dictionary = {}
var _load_issues: Array[String] = []

## Повертає активний екземпляр бази рецептів (належить GameDB)
static func get_instance() -> RecipeDB:
	return _instance

func _ready() -> void:
	_instance = self
	reload_database()

## Повне перезавантаження рецептів із CSV
func reload_database() -> void:
	_recipes_order.clear()
	_recipes.clear()
	_load_issues.clear()
	_load_from_csv()

func has_recipe(recipe_id: String) -> bool:
	return _recipes.has(recipe_id)

func get_recipe(recipe_id: String) -> RecipeData:
	return _recipes.get(recipe_id, null) as RecipeData

func get_all_recipes() -> Array[RecipeData]:
	var result: Array[RecipeData] = []
	for r_id: String in _recipes_order:
		var recipe: RecipeData = _recipes.get(r_id, null) as RecipeData
		if recipe != null:
			result.append(recipe)
	return result

func get_all_recipe_ids() -> Array[String]:
	return _recipes_order.duplicate()

func get_count() -> int:
	return _recipes.size()

## Крос-таблична валідація рецептів: перевірка результату та всіх інгредієнтів у ItemDB
func validate(item_db: ItemDB) -> Array[String]:
	var issues: Array[String] = _load_issues.duplicate()

	for r_id: String in _recipes_order:
		var recipe: RecipeData = _recipes.get(r_id, null) as RecipeData
		if recipe == null:
			continue

		if item_db != null and not item_db.has_item(recipe.result_item_id):
			issues.append("RecipeDB: У рецепті '%s' цільовий предмет '%s' не існує в ItemDB." % [r_id, recipe.result_item_id])
		if recipe.ingredients.is_empty():
			issues.append("RecipeDB: У рецепті '%s' немає жодного інгредієнта." % r_id)
		for ing: ItemQuantity in recipe.ingredients:
			if item_db != null and not item_db.has_item(ing.item_id):
				issues.append("RecipeDB: У рецепті '%s' інгредієнт '%s' не існує в ItemDB." % [r_id, ing.item_id])

	return issues

func _load_from_csv() -> void:
	var rows: Array[Dictionary] = CsvUtils.load_table(CSV_PATH, "RecipeDB")

	for row: Dictionary in rows:
		var line_num: int = CsvUtils.get_line_number(row)
		var recipe_id: String = CsvUtils.get_str(row, "id")
		if recipe_id.is_empty():
			continue

		if _recipes.has(recipe_id):
			_load_issues.append("RecipeDB (рядок %d): Дублікат ID '%s' — попередній запис перезаписано." % [line_num, recipe_id])
		else:
			_recipes_order.append(recipe_id)

		var recipe: RecipeData = RecipeData.new()
		recipe.id = recipe_id
		recipe.category = CsvUtils.get_str(row, "category")
		recipe.result_item_id = CsvUtils.get_str(row, "result_item_id")
		recipe.result_qty = maxi(1, CsvUtils.get_int(row, "result_qty", 1))
		recipe.gold_cost = maxi(0, CsvUtils.get_int(row, "gold_cost", 0))
		recipe.xp_reward = maxi(0, CsvUtils.get_int(row, "xp_reward", 0))

		var raw_ing: String = CsvUtils.get_str(row, "ingredients")
		recipe.ingredients = CsvUtils.parse_item_qty_list(raw_ing)
		if not raw_ing.is_empty():
			for part: String in raw_ing.split("|", false):
				if part.split(":").size() < 2:
					_load_issues.append("RecipeDB (рядок %d, '%s'): Некоректний формат інгредієнта '%s' (очікується id:qty)." % [line_num, recipe_id, part])

		_recipes[recipe_id] = recipe
