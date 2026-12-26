extends RefCounted
class_name UIPalette

## ЄДИНА ЗАФІКСОВАНА КОЛІРНА ПАЛІТРА UI (Стиль: Dark Ink-Wash / Aged Charcoal Parchment)
## Усі скрипти інтерфейсу мають брати кольори звідси, щоб не було розбіжностей між вікнами.

# --- БАЗОВІ ПОВЕРХНІ ТА ТУШ ---
const INK_DEEP: Color        = Color("#121110") # Глибока вугільна основа (Налаштування, Бокове меню)
const INK_SURFACE: Color     = Color("#181614") # Основна тепла туш (вікна, кнопки, банер HP/MP, фони іконок HUD)
const INK_SUBPANEL: Color    = Color("#1F1D1A") # Внутрішні блоки (бонуси, слоти, поля вводу)
const INK_WARM_GLOW: Color   = Color("#4A3520") # Теплий димчасто-бронзовий відблиск (шапки вікон, наведення)

# --- БРОНЗА, ЗОЛОТО ТА АКЦЕНТИ (Рівно 2 бронзи + 2 золота на всю гру) ---
const BRONZE_MUTED: Color    = Color("#4A3F32") # Спокійні потерті контури та роздільники
const BRONZE_WARM: Color     = Color("#7A6141") # Активна антична бронза (наведення, бейджі)
const GOLD_ANTIQUE: Color    = Color("#C9AC77") # Античне золото (лічильники, XP, золоті монети, ключові акценти)
const GOLD_BRIGHT: Color     = Color("#E8D3A2") # Світле золото (виділення, активна вкладка, EXP %, імена NPC)

# --- ТЕКСТ ---
const TEXT_PRIMARY: Color    = Color("#EAE0CD") # Теплий пергаментно-кремовий (заголовки, значення)
const TEXT_SECONDARY: Color  = Color("#B5AB9A") # Спокійний сіро-бежевий (підписи характеристик)
const TEXT_MUTED: Color      = Color("#7D7568") # Приглушений текст (підказки, неактивні елементи)
const TEXT_OUTLINE: Color    = Color("#080706") # М'яка темна обводка тексту на HUD

# --- ПІДПИСИ У СВІТІ (Єдиний стиль над головою) ---
const WORLD_ENEMY_NAME: Color = Color("#F5F3EE") # Чистий світло-білий для всіх ворогів
const WORLD_NPC_NAME: Color   = GOLD_BRIGHT      # Псевдонім світлого золота для NPC
const WORLD_LABEL_FONT_SIZE: int = 14

# --- ШКАЛИ HUD ---
const HP_LIGHT: Color        = Color("#EB2A20") # Яскравий насичений червоний (верх HP)
const HP_DARK: Color         = Color("#9E130F") # Глибокий рубіновий (низ HP)
const MP_LIGHT: Color        = Color("#4E7299") # Матовий сланцево-синій (верх MP)
const MP_DARK: Color         = Color("#304B6B") # Глибокий сталево-синій (низ MP)
const XP_GOLD: Color         = GOLD_ANTIQUE     # Псевдонім античного золота для 3 px смужки XP

# --- СЕМАНТИКА СТАТІВ ТА ДІЙ ---
const STAT_POSITIVE: Color   = Color("#5FD478") # Кращий показник / активний бонус / успіх
const STAT_NEGATIVE: Color   = Color("#E0524C") # Єдиний червоний попереджень, помилок і небезпечних меж
const DANGER_BG: Color       = Color("#3B1615") # Фон небезпечних дій (кошик, видалення)
const DANGER_BORDER: Color   = STAT_NEGATIVE    # Псевдонім єдиного червоного небезпеки
const CURRENCY_GOLD: Color   = GOLD_ANTIQUE     # Псевдонім античного золота для монет
const CURRENCY_PREM: Color   = Color("#77B8F2") # Преміум-монети

# --- ГРАДАЦІЯ РІДКІСНОСТІ ПРЕДМЕТІВ (6 тирів) ---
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

const RARITY_UNIQUE_BORDER: Color    = Color("#C93A3A") # Унікальне (глибокий рубіново-червоний)
const RARITY_UNIQUE_BG: Color        = Color("#4F1619")
const RARITY_UNIQUE_TEXT: Color      = Color("#F26863")

# --- ЄДИНА ТИПОГРАФІКА ЗАГОЛОВКІВ UI ---
const FONT_BOLD_PATH: String = "res://ui/fonts/main_bold.ttf"
const FONT_WINDOW_TITLE: int = 16  # Єдиний розмір усіх заголовків вікон (Інвентар, Гравець, Кодекс, Налаштування тощо)
const FONT_SECTION_TITLE: int = 16 # Єдиний розмір заголовків секцій (Характеристики, Бонуси, Атрибути тощо)
static var _bold_font_variation: FontVariation = null

# --- СПІЛЬНИЙ КОМПОНЕНТ КНОПКИ ЗАКРИТТЯ ТА КОВАНИХ КНОПОК +/- ---
const ICON_CLOSE_PATH: String = "res://ui/sprites/icons/icon_close_ink.png"
const ICON_PLUS_PATH: String = "res://ui/sprites/icons/icon_plus_ink.png"
const ICON_MINUS_PATH: String = "res://ui/sprites/icons/icon_minus_ink.png"
const TEX_HUD_BAR_TRACK: String = "res://ui/sprites/hud_bar_track_ink.png"
const TEX_HUD_HP_FILL: String = "res://ui/sprites/hud_hp_bar_ink.png"

# Єдиний екранний розмір ХП-бару над головою для Гравця, Ворогів і Ресурсів (тонкий, як на деревах/камінні)
const OVERHEAD_HP_SCREEN_WIDTH: float = 86.0
const OVERHEAD_HP_SCREEN_HEIGHT: float = 7.0

## Повертає жирний шрифт із рівними повновисотними цифрами (OpenType lnum=1, onum=0, як у game_theme.tres)
static func get_bold_font() -> Font:
	if _bold_font_variation != null:
		return _bold_font_variation
	if not ResourceLoader.exists(FONT_BOLD_PATH):
		return null
	var base: Font = load(FONT_BOLD_PATH) as Font
	if base == null:
		return null
	var fv: FontVariation = FontVariation.new()
	fv.base_font = base
	fv.opentype_features = {
		1819178349: 1,
		1869509997: 0
	}
	_bold_font_variation = fv
	return _bold_font_variation

## Застосовує єдиний стиль головного заголовка вікна (16 px, Bold, античне золото)
static func style_window_title(lbl: Label, color: Color = GOLD_ANTIQUE) -> void:
	if lbl == null:
		return
	var bold_f: Font = get_bold_font()
	if bold_f != null:
		lbl.add_theme_font_override("font", bold_f)
	lbl.add_theme_font_size_override("font_size", FONT_WINDOW_TITLE)
	lbl.add_theme_color_override("font_color", color)

## Застосовує єдиний стиль підзаголовка внутрішньої секції (16 px, Bold, античне золото)
static func style_section_title(lbl: Label, color: Color = GOLD_ANTIQUE) -> void:
	if lbl == null:
		return
	var bold_f: Font = get_bold_font()
	if bold_f != null:
		lbl.add_theme_font_override("font", bold_f)
	lbl.add_theme_font_size_override("font_size", FONT_SECTION_TITLE)
	lbl.add_theme_color_override("font_color", color)

## Створює безрамкову ковану бронзову іконкову кнопку (у єдиному стилі хрестика закриття ✕, для +, − тощо)
static func create_forged_icon_button(
	icon_path: String,
	fallback_text: String,
	btn_size: float = 20.0,
	tooltip: String = ""
) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(btn_size, btn_size)
	btn.size = Vector2(btn_size, btn_size)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.expand_icon = true
	btn.tooltip_text = tooltip
	if ResourceLoader.exists(icon_path):
		btn.icon = load(icon_path) as Texture2D
	else:
		btn.text = fallback_text
		btn.add_theme_font_size_override("font_size", int(btn_size * 0.78))

	var empty_st: StyleBoxEmpty = StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty_st)
	btn.add_theme_stylebox_override("hover", empty_st)
	btn.add_theme_stylebox_override("pressed", empty_st)
	btn.add_theme_stylebox_override("focus", empty_st)
	btn.add_theme_stylebox_override("disabled", empty_st)
	btn.add_theme_color_override("icon_normal_color", Color(0.94, 0.91, 0.86, 0.94))
	btn.add_theme_color_override("icon_hover_color", Color(1.25, 1.18, 1.04, 1.0))
	btn.add_theme_color_override("icon_pressed_color", Color(0.82, 0.76, 0.64, 0.96))
	btn.add_theme_color_override("icon_disabled_color", Color(0.55, 0.50, 0.44, 0.28))
	btn.add_theme_color_override("font_color", GOLD_ANTIQUE)
	btn.add_theme_color_override("font_hover_color", GOLD_BRIGHT)
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.50, 0.44, 0.35))
	return btn

## Створює безрамкову кнопку закриття з мальованим кованим бронзовим хрестиком
static func create_close_button(btn_size: float = 24.0, tooltip: String = "Закрити") -> Button:
	var btn: Button = create_forged_icon_button(ICON_CLOSE_PATH, "✕", btn_size, tooltip)
	btn.name = "BtnCornerClose"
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

## Єдина стилізація ХП-бару над головою (1-в-1 із зафіксованим HUD ХП-баром у лівому верхньому кутку)
## Компенсує масштаб батьківського вузла, щоб розмір на екрані завжди був однаковим для Гравця і всіх Ворогів
static func style_overhead_hp_bar(
	bar: Range,
	parent_scale: Vector2,
	local_top_y: float,
	screen_width: float = OVERHEAD_HP_SCREEN_WIDTH,
	screen_height: float = OVERHEAD_HP_SCREEN_HEIGHT
) -> void:
	if bar == null:
		return

	var sx: float = maxf(0.05, absf(parent_scale.x))
	var sy: float = maxf(0.05, absf(parent_scale.y))

	# Внутрішня роздільність 2x для чіткості рваних країв текстури
	var base_w: float = screen_width * 2.0
	var base_h: float = screen_height * 2.0

	if bar is TextureProgressBar:
		var tbar: TextureProgressBar = bar as TextureProgressBar
		if ResourceLoader.exists(TEX_HUD_BAR_TRACK):
			tbar.texture_under = load(TEX_HUD_BAR_TRACK) as Texture2D
		if ResourceLoader.exists(TEX_HUD_HP_FILL):
			tbar.texture_progress = load(TEX_HUD_HP_FILL) as Texture2D
		tbar.nine_patch_stretch = true
		tbar.stretch_margin_left = 10
		tbar.stretch_margin_right = 10
		tbar.stretch_margin_top = 2
		tbar.stretch_margin_bottom = 2
		tbar.tint_under = Color.WHITE
		tbar.tint_progress = Color.WHITE
	elif bar is ProgressBar:
		var pbar: ProgressBar = bar as ProgressBar
		pbar.show_percentage = false
		var bg_st: StyleBoxTexture = StyleBoxTexture.new()
		if ResourceLoader.exists(TEX_HUD_BAR_TRACK):
			bg_st.texture = load(TEX_HUD_BAR_TRACK) as Texture2D
		bg_st.texture_margin_left = 10.0
		bg_st.texture_margin_right = 10.0
		bg_st.texture_margin_top = 2.0
		bg_st.texture_margin_bottom = 2.0
		var fill_st: StyleBoxTexture = StyleBoxTexture.new()
		if ResourceLoader.exists(TEX_HUD_HP_FILL):
			fill_st.texture = load(TEX_HUD_HP_FILL) as Texture2D
		fill_st.texture_margin_left = 10.0
		fill_st.texture_margin_right = 10.0
		fill_st.texture_margin_top = 2.0
		fill_st.texture_margin_bottom = 2.0
		pbar.add_theme_stylebox_override("background", bg_st)
		pbar.add_theme_stylebox_override("fill", fill_st)

	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.custom_minimum_size = Vector2(base_w, base_h)
	bar.size = Vector2(base_w, base_h)
	bar.pivot_offset = Vector2.ZERO
	bar.scale = Vector2(0.5 / sx, 0.5 / sy)
	bar.offset_left = -(screen_width * 0.5) / sx
	bar.offset_right = bar.offset_left + base_w
	bar.offset_top = local_top_y
	bar.offset_bottom = local_top_y + base_h

	# Вимикаємо вплив нічного затемнення/ліхтарів, щоб колір ХП завжди збігався з HUD
	var unshaded: CanvasItemMaterial = CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	bar.material = unshaded

## Єдина стилізація підписів над головою у світі (Вороги, NPC, Ресурси)
## Компенсує масштаб батьківського вузла та гарантує однаковий шрифт і читабельність удень і вночі
static func style_world_label(
	lbl: Label,
	text_color: Color,
	parent_scale: Vector2 = Vector2.ONE,
	font_size: int = WORLD_LABEL_FONT_SIZE
) -> void:
	if lbl == null:
		return

	var sx: float = maxf(0.05, absf(parent_scale.x))
	var sy: float = maxf(0.05, absf(parent_scale.y))

	lbl.label_settings = null
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.modulate = Color.WHITE
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", text_color)
	lbl.add_theme_color_override("font_outline_color", TEXT_OUTLINE)
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.65))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	lbl.pivot_offset = Vector2.ZERO
	lbl.scale = Vector2(1.0 / sx, 1.0 / sy)

	var unshaded: CanvasItemMaterial = CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	lbl.material = unshaded

## Створює акуратне прев'ю перетягування предмета (рівно 50x50, разом із його клітинкою рідкісності)
static func create_item_drag_preview(item: ItemData, slot_size: float = 50.0) -> Control:
	var preview: Control = Control.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if item == null:
		return preview

	var half: float = slot_size * 0.5
	var slot_bg: TextureRect = TextureRect.new()
	# ВАЖЛИВО: спочатку expand_mode = EXPAND_IGNORE_SIZE, і лише потім texture/size,
	# інакше Godot 4 розтягне TextureRect до нативного розміру PNG (256x256).
	slot_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	slot_bg.stretch_mode = TextureRect.STRETCH_SCALE
	slot_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_bg.texture = ItemData.get_rarity_slot_texture(item.rarity)
	slot_bg.custom_minimum_size = Vector2(slot_size, slot_size)
	slot_bg.size = Vector2(slot_size, slot_size)
	slot_bg.position = Vector2(-half, -half)
	slot_bg.modulate = Color(1.0, 1.0, 1.0, 0.94)
	preview.add_child(slot_bg)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.texture = item.get_icon()
	icon_rect.position = Vector2(2.0, 2.0)
	icon_rect.size = Vector2(slot_size - 4.0, slot_size - 4.0)
	icon_rect.custom_minimum_size = Vector2(slot_size - 4.0, slot_size - 4.0)
	slot_bg.add_child(icon_rect)

	if item is EquipmentData and (item as EquipmentData).enchant_level > 0:
		var ench_lbl: Label = Label.new()
		ench_lbl.text = "+%d" % (item as EquipmentData).enchant_level
		ench_lbl.position = Vector2(4.0, 1.0)
		ench_lbl.size = Vector2(36.0, 18.0)
		ench_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ench_lbl.add_theme_font_size_override("font_size", 13)
		ench_lbl.add_theme_color_override("font_color", GOLD_BRIGHT)
		ench_lbl.add_theme_color_override("font_outline_color", TEXT_OUTLINE)
		ench_lbl.add_theme_constant_override("outline_size", 3)
		slot_bg.add_child(ench_lbl)

	if item.quantity > 1:
		var qty_lbl: Label = Label.new()
		qty_lbl.text = str(item.quantity)
		qty_lbl.position = Vector2(3.0, slot_size - 18.0)
		qty_lbl.size = Vector2(slot_size - 6.0, 17.0)
		qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		qty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		qty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		qty_lbl.add_theme_font_size_override("font_size", 12)
		qty_lbl.add_theme_color_override("font_color", TEXT_PRIMARY)
		qty_lbl.add_theme_color_override("font_outline_color", TEXT_OUTLINE)
		qty_lbl.add_theme_constant_override("outline_size", 3)
		slot_bg.add_child(qty_lbl)

	return preview

## Застосовує активний масштаб шрифту з GameSettings (100% або +15%) до всього дерева UI
static func apply_current_text_scale(root: Node) -> void:
	var settings: GameSettings = GameSettings.get_instance()
	var mult: float = settings.get_text_scale_multiplier() if settings != null else 1.0
	apply_text_scale_to_tree(root, mult)

## Масштабує шрифти всіх UI-вузлів без накопичення похибки (запам'ятовує базовий розмір у meta)
static func apply_text_scale_to_tree(root: Node, scale_mult: float) -> void:
	if root == null or not is_instance_valid(root):
		return
	if bool(root.get_meta("ignore_text_scale", false)):
		return

	if root is Label or root is Button or root is LineEdit or root is OptionButton or root is CheckButton or root is TabContainer:
		var ctrl: Control = root as Control
		if ctrl is Label and (ctrl as Label).label_settings != null:
			var lbl: Label = ctrl as Label
			if not lbl.has_meta("_base_ls_font_size"):
				lbl.label_settings = lbl.label_settings.duplicate() as LabelSettings
				lbl.set_meta("_base_ls_font_size", lbl.label_settings.font_size)
			var base_ls: int = int(lbl.get_meta("_base_ls_font_size"))
			lbl.label_settings.font_size = maxi(10, int(roundf(float(base_ls) * scale_mult)))
		else:
			if not ctrl.has_meta("_base_font_size"):
				ctrl.set_meta("_has_base_font_override", ctrl.has_theme_font_size_override("font_size"))
				ctrl.set_meta("_base_font_size", ctrl.get_theme_font_size("font_size"))
			var base_sz: int = int(ctrl.get_meta("_base_font_size"))
			var had_override: bool = bool(ctrl.get_meta("_has_base_font_override"))
			if absf(scale_mult - 1.0) < 0.01:
				if had_override:
					ctrl.add_theme_font_size_override("font_size", base_sz)
				else:
					ctrl.remove_theme_font_size_override("font_size")
			else:
				ctrl.add_theme_font_size_override("font_size", maxi(10, int(roundf(float(base_sz) * scale_mult))))

	for child: Node in root.get_children():
		apply_text_scale_to_tree(child, scale_mult)

## Плавна ААА мікро-анімація відкриття UI-вікна (м'який fade + легкий scale без зсуву верстки .tscn)
static func animate_window_open(root: Control, scale_target: Control = null, duration: float = 0.14) -> void:
	if root == null or not is_instance_valid(root):
		return
	var prev: Variant = root.get_meta("_open_tween", null)
	if prev is Tween and (prev as Tween).is_valid():
		(prev as Tween).kill()

	root.modulate.a = 0.0
	var tw: Tween = root.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(root, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var anim_ctrl: Control = scale_target
	if anim_ctrl == null:
		# Якщо передали окрему не-повноекранну панель — масштабуємо її саму; інакше шукаємо головну внутрішню панель
		var vp: Viewport = root.get_viewport()
		var vp_w: float = vp.get_visible_rect().size.x if vp != null else 1920.0
		if root.size.x > 16.0 and root.size.x < vp_w * 0.92:
			anim_ctrl = root
		else:
			for child: Node in root.get_children():
				if child is PanelContainer or child is CenterContainer:
					var c_ctrl: Control = child as Control
					if c_ctrl.size.x > 16.0 and c_ctrl.size.y > 16.0:
						anim_ctrl = c_ctrl
						break

	if anim_ctrl != null and is_instance_valid(anim_ctrl) and anim_ctrl.size.x > 16.0 and anim_ctrl.size.y > 16.0:
		anim_ctrl.pivot_offset = anim_ctrl.size * 0.5
		anim_ctrl.scale = Vector2(0.968, 0.968)
		tw.tween_property(anim_ctrl, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	root.set_meta("_open_tween", tw)

## Створює компактну охайну крапку-бейдж сповіщення у правому верхньому куті HUD-кнопки
static func attach_notification_dot(
	parent_btn: Control,
	dot_name: String = "NotifyBadgeDot",
	fill_color: Color = Color(0.92, 0.24, 0.20, 1.0)
) -> Panel:
	if parent_btn == null or not is_instance_valid(parent_btn):
		return null
	var existing: Panel = parent_btn.get_node_or_null(dot_name) as Panel
	if existing != null:
		return existing

	var dot: Panel = Panel.new()
	dot.name = dot_name
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dot.offset_left = -12.0
	dot.offset_right = -2.0
	dot.offset_top = 2.0
	dot.offset_bottom = 12.0

	var dot_st: StyleBoxFlat = StyleBoxFlat.new()
	dot_st.bg_color = fill_color
	dot_st.border_color = GOLD_BRIGHT
	dot_st.border_width_left = 1
	dot_st.border_width_top = 1
	dot_st.border_width_right = 1
	dot_st.border_width_bottom = 1
	dot_st.corner_radius_top_left = 6
	dot_st.corner_radius_top_right = 6
	dot_st.corner_radius_bottom_right = 6
	dot_st.corner_radius_bottom_left = 6
	dot.add_theme_stylebox_override("panel", dot_st)
	dot.visible = false
	parent_btn.add_child(dot)
	return dot
