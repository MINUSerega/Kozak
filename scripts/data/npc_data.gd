extends Resource
class_name NpcData

@export_category("Ідентифікація NPC")
@export var id: String = ""
@export var npc_name: String = ""
@export var role: String = ""
@export var schedule_mode: String = "SLEEP_AT_NIGHT"

@export_category("Діалоги")
@export var greeting_day: String = ""
@export var greeting_night: String = ""
@export var talk_lines: Array[String] = []

@export_category("Торгівля та Поведінка")
@export var shop_items: Array[String] = []
@export var buy_multiplier: float = 1.0
@export var sell_multiplier: float = 0.5
@export var move_speed: float = 85.0
@export var patrol_radius: float = 70.0
