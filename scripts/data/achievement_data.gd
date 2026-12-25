extends Resource
class_name AchievementData

## Допустимі ключі лічильників статистики гравця для прив'язки досягнень
const VALID_STAT_KEYS: Array[String] = [
	"enemies_killed",
	"distance_walked_m",
	"resources_gathered",
	"max_enchant_level",
	"gold_earned",
	"quests_completed",
	"items_crafted",
	"items_salvaged",
	"play_time_seconds"
]

@export var id: String = ""
## API-ідентифікатор досягнення для інтеграції зі Steamworks (GodotSteam)
@export var steam_id: String = ""
@export var title: String = ""
@export var description: String = ""
@export var stat_key: String = "enemies_killed"
@export var target_value: int = 1
@export var reward_gold: int = 0
@export var reward_premium: int = 0
@export var reward_xp: int = 0

## Формує стислий рядок нагород для банера й картки досягнення
func get_reward_summary() -> String:
	var parts: Array[String] = []
	if reward_gold > 0:
		parts.append(LocalizationManager.tf("QST_REW_GOLD_FMT", [reward_gold]))
	if reward_premium > 0:
		parts.append(LocalizationManager.tf("ACH_REW_PREM_FMT", [reward_premium]))
	if reward_xp > 0:
		parts.append(LocalizationManager.tf("QST_REW_XP_FMT", [reward_xp]))
	return "  •  ".join(parts)
