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

# --- 2. РІДКІСНІСТЬ (6 тирів: текстуровані клітинки та кольори) ---
enum Rarity {
	COMMON,     # Сірий (Звичайне)
	UNCOMMON,   # Зелений (Незвичайне)
	RARE,       # Синій (Рідкісне)
	EPIC,       # Фіолетовий (Епічне)
	LEGENDARY,  # Золото-помаранчевий (Легендарне)
	UNIQUE      # Червоний / рубіновий (Унікальне)
}

const RARITY_SLOT_PATHS: Dictionary = {
	Rarity.COMMON:    "res://ui/sprites/slot_rarity_common.png",
	Rarity.UNCOMMON:  "res://ui/sprites/slot_rarity_uncommon.png",
	Rarity.RARE:      "res://ui/sprites/slot_rarity_rare.png",
	Rarity.EPIC:      "res://ui/sprites/slot_rarity_epic.png",
	Rarity.LEGENDARY: "res://ui/sprites/slot_rarity_legendary.png",
	Rarity.UNIQUE:    "res://ui/sprites/slot_rarity_unique.png"
}

static var _rarity_slot_tex_cache: Dictionary = {}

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

## Текстура кольорової клітинки відповідно до рідкісності (кешується 1 раз у пам'яті)
static func get_rarity_slot_texture(item_rarity: Rarity) -> Texture2D:
	var key: int = int(item_rarity)
	if _rarity_slot_tex_cache.has(key):
		return _rarity_slot_tex_cache[key] as Texture2D
	var path: String = str(RARITY_SLOT_PATHS.get(item_rarity, RARITY_SLOT_PATHS[Rarity.COMMON]))
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path) as Texture2D
		_rarity_slot_tex_cache[key] = tex
		return tex
	return null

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
		Rarity.UNIQUE:
			return Color(UIPalette.RARITY_UNIQUE_BORDER, 1.0)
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
		Rarity.UNIQUE:
			return Color(UIPalette.RARITY_UNIQUE_BG, 0.68)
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
		Rarity.UNIQUE:
			return UIPalette.RARITY_UNIQUE_TEXT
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
		Rarity.UNIQUE:
			return LocalizationManager.t("RARITY_UNIQUE", "Унікальне")
		_:
			return LocalizationManager.t("RARITY_COMMON", "Звичайне")
