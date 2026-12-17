extends Resource
class_name ItemData

# --- 1. КАТЕГОРІЇ (Для фільтрів) ---
enum ItemType {
	WEAPON,     # Зброя
	ARMOR,      # Обладунки
	CONSUMABLE, # Банки, їжа (Хілки, МП)
	RESOURCE,   # Трави, руда, крафт
	QUEST,      # Квестові предмети
	MISC        # Різне (мотлох)
}

# --- 2. РІДКІСНІСТЬ (Для кольору рамки) ---
enum Rarity {
	COMMON,     # Сірий
	UNCOMMON,   # Зелений
	RARE,       # Синій
	EPIC,       # Фіолетовий
	LEGENDARY   # Помаранчевий
}

# --- НАЛАШТУВАННЯ ПРЕДМЕТА ---
@export_group("General")
@export var id: String = ""
@export var name: String = "Item"
@export var type: ItemType = ItemType.MISC       # Вибираємо зі списку!
@export var rarity: Rarity = Rarity.COMMON       # Вибираємо рідкісність
@export_multiline var description: String = ""
@export var icon: Texture2D

@export_group("Economy & Stacking")
@export var price: int = 10                      # Ціна продажу
@export var is_stackable: bool = false
@export var max_stack_size: int = 1              # Для трав став 99 або 9999
var quantity: int = 1

@export_group("Stats")
@export var stats_bonus: AttributeData           # Якщо це меч/броня

## Колір рамки слота відповідно до рідкісності предмета (із зафіксованої палітри UIPalette)
static func get_rarity_border_color(item_rarity: Rarity) -> Color:
	match item_rarity:
		Rarity.UNCOMMON:
			return Color(UIPalette.RARITY_UNCOMMON_BORDER, 0.96)
		Rarity.RARE:
			return Color(UIPalette.RARITY_RARE_BORDER, 0.96)
		Rarity.EPIC:
			return Color(UIPalette.RARITY_EPIC_BORDER, 0.98)
		Rarity.LEGENDARY:
			return Color(UIPalette.RARITY_LEGENDARY_BORDER, 1.0)
		_:
			return Color(UIPalette.RARITY_COMMON_BORDER, 0.78)

## Колір м'якої підкладки всередині слота для візуальної градації якості
static func get_rarity_bg_color(item_rarity: Rarity) -> Color:
	match item_rarity:
		Rarity.UNCOMMON:
			return Color(UIPalette.RARITY_UNCOMMON_BG, 0.56)
		Rarity.RARE:
			return Color(UIPalette.RARITY_RARE_BG, 0.58)
		Rarity.EPIC:
			return Color(UIPalette.RARITY_EPIC_BG, 0.60)
		Rarity.LEGENDARY:
			return Color(UIPalette.RARITY_LEGENDARY_BG, 0.64)
		_:
			return Color(UIPalette.RARITY_COMMON_BG, 0.44)

## Колір тексту назви предмета відповідно до рідкісності
static func get_rarity_text_color(item_rarity: Rarity) -> Color:
	match item_rarity:
		Rarity.UNCOMMON:
			return UIPalette.RARITY_UNCOMMON_TEXT
		Rarity.RARE:
			return UIPalette.RARITY_RARE_TEXT
		Rarity.EPIC:
			return UIPalette.RARITY_EPIC_TEXT
		Rarity.LEGENDARY:
			return UIPalette.RARITY_LEGENDARY_TEXT
		_:
			return UIPalette.RARITY_COMMON_TEXT

## Локалізована назва предмета відповідно до активної мови
func get_localized_name() -> String:
	return LocalizationManager.item_name(id, name)

## Локалізований опис предмета відповідно до активної мови
func get_localized_description() -> String:
	return LocalizationManager.item_desc(id, description)

## Локалізована назва тиру рідкісності
static func get_rarity_label_uk(item_rarity: Rarity) -> String:
	match item_rarity:
		Rarity.UNCOMMON:
			return LocalizationManager.t("RARITY_UNCOMMON", "Незвичайне")
		Rarity.RARE:
			return LocalizationManager.t("RARITY_RARE", "Рідкісне")
		Rarity.EPIC:
			return LocalizationManager.t("RARITY_EPIC", "Епічне")
		Rarity.LEGENDARY:
			return LocalizationManager.t("RARITY_LEGENDARY", "Легендарне")
		_:
			return LocalizationManager.t("RARITY_COMMON", "Звичайне")
