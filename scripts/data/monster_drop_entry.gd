extends Resource
class_name MonsterDropEntry

## Унікальний ID предмета з ItemDB, що може випасти з моба
@export var item_id: String = ""
## Ймовірність випадіння (0.0 .. 1.0)
@export_range(0.0, 1.0) var chance: float = 0.0
## Мінімальна кількість предметів у дропі
@export var min_quantity: int = 1
## Максимальна кількість предметів у дропі
@export var max_quantity: int = 1

func _init(p_item_id: String = "", p_chance: float = 0.0, p_min_qty: int = 1, p_max_qty: int = 1) -> void:
	item_id = p_item_id
	chance = clampf(p_chance, 0.0, 1.0)
	min_quantity = maxi(1, p_min_qty)
	max_quantity = maxi(min_quantity, p_max_qty)
