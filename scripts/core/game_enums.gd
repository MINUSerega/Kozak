class_name GameEnums
extends Node

## Перелік типів шкоди у грі
enum DamageType {
	PHYSICAL,
	FIRE,
	COLD,
	LIGHTNING,
	POISON,
	CHAOS,
	COSMIC
}

## Перелік основних характеристик персонажа та монстрів (6 базових L2-атрибутів + бойові)
enum Stat {
	STRENGTH,
	DEXTERITY,
	CONSTITUTION,
	INTELLIGENCE,
	WIT,
	MENTALITY,
	ARMOR,
	EVASION,
	MOVEMENT_SPEED
}

## Слоти екіпірування персонажа
enum EquipmentSlot {
	WEAPON,
	OFFHAND,
	HEAD,
	CHEST,
	LEGS,
	FEET,
	ACCESSORY
}
