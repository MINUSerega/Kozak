extends RefCounted
class_name CraftingSystem

## Перевіряє, чи має гравець достатньо золота та всіх інгредієнтів для крафту за ID рецепта
static func can_craft(recipe_id: String, player: Player) -> bool:
	if player == null or not is_instance_valid(player):
		return false

	var recipe_db: RecipeDB = RecipeDB.get_instance()
	if recipe_db == null:
		return false

	var recipe: RecipeData = recipe_db.get_recipe(recipe_id)
	if recipe == null:
		return false

	if player.gold < recipe.gold_cost:
		return false

	for ing: ItemQuantity in recipe.ingredients:
		if player.count_item_by_id(ing.item_id) < ing.quantity:
			return false

	return true

## Перевіряє, чи вміститься результат крафту в сумку (з урахуванням слотів, що звільнить списання інгредієнтів)
static func has_room_for_result(recipe_id: String, player: Player) -> bool:
	if player == null or not is_instance_valid(player):
		return false
	var recipe_db: RecipeDB = RecipeDB.get_instance()
	var item_db: ItemDB = ItemDB.get_instance()
	if recipe_db == null or item_db == null:
		return false
	var recipe: RecipeData = recipe_db.get_recipe(recipe_id)
	if recipe == null:
		return false
	var result_item: ItemData = item_db.create_item(recipe.result_item_id, maxi(1, recipe.result_qty))
	if result_item == null:
		return false

	var freed_slots: int = 0
	for ing: ItemQuantity in recipe.ingredients:
		if player.count_item_by_id(ing.item_id) == ing.quantity:
			freed_slots += player.count_item_stacks_by_id(ing.item_id)

	var result_items: Array[ItemData] = [result_item]
	return player.can_fit_items(result_items, freed_slots)

## Виконує крафт: списує ресурси й золото, видає готовий предмет і досвід
static func craft_recipe(recipe_id: String, player: Player) -> ItemData:
	if not can_craft(recipe_id, player):
		return null
	if not has_room_for_result(recipe_id, player):
		player.notify_inventory_full()
		return null

	var recipe_db: RecipeDB = RecipeDB.get_instance()
	var item_db: ItemDB = ItemDB.get_instance()
	if recipe_db == null or item_db == null:
		return null

	var recipe: RecipeData = recipe_db.get_recipe(recipe_id)
	if recipe == null:
		return null

	var crafted_item: ItemData = item_db.create_item(recipe.result_item_id, maxi(1, recipe.result_qty))
	if crafted_item == null:
		push_error("CraftingSystem: Не знайдено цільовий предмет рецепта -> " + recipe.result_item_id)
		return null

	if recipe.gold_cost > 0:
		player.spend_gold(recipe.gold_cost)

	for ing: ItemQuantity in recipe.ingredients:
		player.remove_item_by_id(ing.item_id, ing.quantity)

	player.add_item(crafted_item)

	if recipe.xp_reward > 0:
		player.add_experience(recipe.xp_reward)

	if player.achievements != null:
		player.achievements.add_stat("items_crafted", 1.0, player)

	return crafted_item
