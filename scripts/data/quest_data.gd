extends Resource
class_name QuestData

enum ObjectiveType {
	KILL = 0,
	COLLECT = 1,
	TALK = 2
}

## Унікальний строковий ID квесту (стандарт qst_0001)
@export var id: String = ""
@export var title: String = ""
@export_multiline var description: String = ""

## ID NPC, який видає квест, та ID NPC, якому квест здається
@export var giver_npc_id: String = ""
@export var turnin_npc_id: String = ""

## Тип цілі, ID цілі (монстр / предмет / NPC) та потрібна кількість
@export var objective_type: ObjectiveType = ObjectiveType.KILL
@export var target_id: String = ""
@export var target_qty: int = 1
@export var consume_items: bool = false
## Опціональний ID попереднього квесту в ланцюжку
@export var prereq_quest_id: String = ""

## Нагороди за виконання
@export var reward_gold: int = 0
@export var reward_xp: int = 0
var reward_items: Array[ItemQuantity] = []

## Репліки NPC під час видачі, прогресу та здачі квесту
@export_multiline var offer_dialogue: String = ""
@export_multiline var progress_dialogue: String = ""
@export_multiline var complete_dialogue: String = ""

## Парсинг типу цілі з CSV
static func parse_objective_type(raw: String) -> ObjectiveType:
	match raw.strip_edges().to_upper():
		"COLLECT":
			return ObjectiveType.COLLECT
		"TALK":
			return ObjectiveType.TALK
		_:
			return ObjectiveType.KILL
