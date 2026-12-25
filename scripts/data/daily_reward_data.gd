extends Resource
class_name DailyRewardData

enum RewardType {
	ITEM = 0,
	GOLD = 1,
	PREMIUM = 2
}

@export var day: int = 1
@export var reward_type: RewardType = RewardType.ITEM
@export var item_id: String = ""
@export var quantity: int = 1
@export var is_milestone: bool = false

static func parse_reward_type(raw: String) -> RewardType:
	match raw.strip_edges().to_upper():
		"GOLD":
			return RewardType.GOLD
		"PREMIUM":
			return RewardType.PREMIUM
		_:
			return RewardType.ITEM

## Повертає локалізовану назву нагороди для підказок і повідомлень у фіді
func get_display_name() -> String:
	match reward_type:
		RewardType.GOLD:
			return LocalizationManager.t("DAILY_REW_GOLD")
		RewardType.PREMIUM:
			return LocalizationManager.t("DAILY_REW_PREMIUM")
		_:
			if GameDB.items != null:
				return GameDB.items.get_localized_name(item_id)
			return item_id
