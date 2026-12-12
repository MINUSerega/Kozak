class_name DamageSystem
extends RefCounted

# Коефіцієнт зменшення фізичної шкоди бронею (нелінійна формула захисту)
# Наприклад: 10 броні ≈ 37.5% зменшення, 50 броні ≈ 75% зменшення шкоди
const ARMOR_COEFFICIENT: float = 0.06

## Розрахунок фінальної шкоди з урахуванням броні та магічного опору захисника
static func apply_defense(data: DamageData, defender_stats: StatsComponent) -> int:
	if data == null:
		return 0

	var final_damage: float = maxf(0.0, data.amount)

	if defender_stats != null:
		if data.damage_type == GameEnums.DamageType.PHYSICAL:
			var armor: float = maxf(0.0, defender_stats.get_stat("armor"))
			var reduction_multiplier: float = 1.0 - ((armor * ARMOR_COEFFICIENT) / (1.0 + armor * ARMOR_COEFFICIENT))
			final_damage *= reduction_multiplier
		else:
			var magic_resist: float = clampf(defender_stats.get_stat("magic_resistance"), 0.0, 0.95)
			final_damage *= (1.0 - magic_resist)

	# Мінімальна шкода — 1, щоб гравець завжди бачив факт влучання
	return maxi(1, int(roundf(final_damage)))
