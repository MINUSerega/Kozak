extends Resource
class_name CodexEntryData

@export_category("Запис Кодексу")
@export var id: String = ""
@export var title: String = ""
@export var category: String = ""

## Список необхідних предметів для завершення колекції
var required_items: Array[ItemQuantity] = []

@export_category("Перманентний Бонус")
@export var bonus_stat: String = ""
@export var bonus_value: float = 0.0
@export var bonus_label: String = ""
