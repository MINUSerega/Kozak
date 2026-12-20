extends RefCounted
class_name ItemQuantity

## Унікальний ID предмета з ItemDB (напр. "res_0001")
var item_id: String = ""
## Необхідна або видавана кількість предмета
var quantity: int = 1

func _init(p_item_id: String = "", p_quantity: int = 1) -> void:
	item_id = p_item_id
	quantity = maxi(1, p_quantity)
