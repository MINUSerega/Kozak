extends RefCounted
class_name UIPalette

## ЄДИНА ЗАФІКСОВАНА КОЛІРНА ПАЛІТРА UI (Стиль: Dark Ink-Wash / Aged Charcoal Parchment)
## Усі скрипти інтерфейсу мають брати кольори звідси, щоб не було розбіжностей між вікнами.

# --- БАЗОВІ ПОВЕРХНІ ТА ТУШ ---
const INK_DEEP: Color        = Color("#121110") # Глибока вугільна основа панелей
const INK_SURFACE: Color     = Color("#181614") # Основна поверхня пергаменту/туші
const INK_SUBPANEL: Color    = Color("#1F1D1A") # Внутрішні блоки (бонуси, слоти, поля вводу)
const INK_WARM_GLOW: Color   = Color("#4A3520") # Теплий димчасто-бронзовий відблиск у шапці вікон
const INK_SLATE_HUD: Color   = Color("#14171D") # Глибока темна туш верхнього HUD-мазка

# --- БРОНЗА, ЗОЛОТО ТА АКЦЕНТИ ---
const BRONZE_MUTED: Color    = Color("#4A3F32") # Спокійні потерті контури та роздільники
const BRONZE_WARM: Color     = Color("#7A6141") # Активна антична бронза (наведення, бейджі)
const GOLD_ANTIQUE: Color    = Color("#C9AC77") # Античне золото (лічильники, ключові акценти)
const GOLD_BRIGHT: Color     = Color("#E8D3A2") # Світле золото (виділення, активна вкладка)

# --- ТЕКСТ ---
const TEXT_PRIMARY: Color    = Color("#EAE0CD") # Теплий пергаментно-кремовий (заголовки, значення)
const TEXT_SECONDARY: Color  = Color("#B5AB9A") # Спокійний сіро-бежевий (підписи характеристик)
const TEXT_MUTED: Color      = Color("#7D7568") # Приглушений текст (підказки, неактивні елементи)
const TEXT_OUTLINE: Color    = Color("#080706") # М'яка темна обводка тексту на HUD

# --- ШКАЛИ HUD ---
const HP_LIGHT: Color        = Color("#B5312A") # Матовий рубіново-цегляний (верх HP)
const HP_DARK: Color         = Color("#7A1B17") # Глибокий рубіновий (низ HP)
const MP_LIGHT: Color        = Color("#4E7299") # Матовий сланцево-синій (верх MP)
const MP_DARK: Color         = Color("#304B6B") # Глибокий сталево-синій (низ MP)
const XP_GOLD: Color         = Color("#D4AF5A") # Тонка золота смужка досвіду (3 px)

# --- СЕМАНТИКА СТАТІВ ТА ДІЙ ---
const STAT_POSITIVE: Color   = Color("#5FD478") # Кращий показник / активний бонус
const STAT_NEGATIVE: Color   = Color("#E85852") # Гірший показник / попередження
const DANGER_BG: Color       = Color("#3B1615") # Фон небезпечних дій (кошик, видалення)
const DANGER_BORDER: Color   = Color("#C94B44") # Рамка небезпечних дій
const CURRENCY_GOLD: Color   = Color("#E5C370") # Золоті монети
const CURRENCY_PREM: Color   = Color("#77B8F2") # Преміум-монети

# --- ГРАДАЦІЯ РІДКІСНОСТІ ПРЕДМЕТІВ (5 тирів) ---
const RARITY_COMMON_BORDER: Color    = Color("#7E786E") # Звичайне (потертий сіро-кам'яний)
const RARITY_COMMON_BG: Color        = Color("#2E2B27")
const RARITY_COMMON_TEXT: Color      = Color("#C8BFA9")

const RARITY_UNCOMMON_BORDER: Color  = Color("#47A863") # Незвичайне (лісовий смарагд)
const RARITY_UNCOMMON_BG: Color      = Color("#1E452B")
const RARITY_UNCOMMON_TEXT: Color    = Color("#66D482")

const RARITY_RARE_BORDER: Color      = Color("#4C86D6") # Рідкісне (королівський сапфір)
const RARITY_RARE_BG: Color          = Color("#1B3459")
const RARITY_RARE_TEXT: Color        = Color("#6DA8FA")

const RARITY_EPIC_BORDER: Color      = Color("#9A5EDB") # Епічне (аметист)
const RARITY_EPIC_BG: Color          = Color("#3B2159")
const RARITY_EPIC_TEXT: Color        = Color("#C087FA")

const RARITY_LEGENDARY_BORDER: Color = Color("#D99436") # Легендарне (бурштинове золото)
const RARITY_LEGENDARY_BG: Color     = Color("#593714")
const RARITY_LEGENDARY_TEXT: Color   = Color("#F5B74E")

# --- СПІЛЬНИЙ КОМПОНЕНТ КНОПКИ ЗАКРИТТЯ У САМОМУ КУТІ ВІКНА ---
const ICON_CLOSE_PATH: String = "res://ui/sprites/icons/icon_close_ink.png"

## Створює безрамкову кнопку закриття з мальованим кованим бронзовим хрестиком
static func create_close_button(btn_size: float = 24.0, tooltip: String = "Закрити") -> Button:
	var btn: Button = Button.new()
	btn.name = "BtnCornerClose"
	btn.custom_minimum_size = Vector2(btn_size, btn_size)
	btn.size = Vector2(btn_size, btn_size)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.expand_icon = true
	btn.tooltip_text = tooltip
	if ResourceLoader.exists(ICON_CLOSE_PATH):
		btn.icon = load(ICON_CLOSE_PATH) as Texture2D
	else:
		btn.text = "✕"
		btn.add_theme_font_size_override("font_size", int(btn_size * 0.72))

	var empty_st: StyleBoxEmpty = StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty_st)
	btn.add_theme_stylebox_override("hover", empty_st)
	btn.add_theme_stylebox_override("pressed", empty_st)
	btn.add_theme_stylebox_override("focus", empty_st)
	btn.add_theme_color_override("icon_normal_color", Color(0.94, 0.91, 0.86, 0.94))
	btn.add_theme_color_override("icon_hover_color", Color(1.25, 1.18, 1.04, 1.0))
	btn.add_theme_color_override("icon_pressed_color", Color(0.82, 0.76, 0.64, 0.96))
	btn.add_theme_color_override("font_color", GOLD_ANTIQUE)
	btn.add_theme_color_override("font_hover_color", GOLD_BRIGHT)
	return btn

## Прикріплює хрестик закриття впритул у верхній правий кут будь-якого PanelContainer (поверх вмісту)
static func attach_corner_close_button(
	panel: PanelContainer,
	on_pressed: Callable,
	btn_size: float = 24.0,
	inset_right: float = 10.0,
	inset_top: float = 10.0,
	tooltip: String = "Закрити"
) -> Button:
	var overlay: Control = Control.new()
	overlay.name = "CornerCloseLayer"
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.clip_contents = false
	panel.add_child(overlay)

	var pad_right: float = 24.0
	var pad_top: float = 22.0
	var sb: StyleBox = panel.get_theme_stylebox("panel")
	if sb != null:
		if sb.content_margin_right >= 0.0:
			pad_right = sb.content_margin_right
		if sb.content_margin_top >= 0.0:
			pad_top = sb.content_margin_top

	var btn: Button = create_close_button(btn_size, tooltip)
	btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn.anchor_left = 1.0
	btn.anchor_right = 1.0
	btn.anchor_top = 0.0
	btn.anchor_bottom = 0.0
	# Зміщуємо з внутрішньої області PanelContainer прямо в самий верхній правий кут панелі
	btn.offset_right = pad_right - inset_right
	btn.offset_left = btn.offset_right - btn_size
	btn.offset_top = inset_top - pad_top
	btn.offset_bottom = btn.offset_top + btn_size
	btn.pressed.connect(on_pressed)
	overlay.add_child(btn)
	return btn
