extends CanvasLayer

# --- ГОЛОВНІ КОНТЕЙНЕРИ UI ---
@onready var gameplay_hud: Control = $GameplayHUD as Control
@onready var death_screen: Control = $DeathScreen as Control
@onready var windows: Control = $Windows as Control
@onready var system_menu: Control = $SystemMenu as Control

# --- ЕЛЕМЕНТИ HUD ТА ЕКРАНУ СМЕРТІ ---
@onready var player_unit_frame: Control = get_node_or_null("GameplayHUD/PlayerUnitFrame") as Control
@onready var health_bar: Range = get_node_or_null("GameplayHUD/PlayerUnitFrame/HUDHealthBar") as Range
@onready var hp_label: Label = get_node_or_null("GameplayHUD/PlayerUnitFrame/HUDHealthBar/HPLabel") as Label
@onready var mana_bar: Range = get_node_or_null("GameplayHUD/PlayerUnitFrame/HUDManaBar") as Range
@onready var mp_label: Label = get_node_or_null("GameplayHUD/PlayerUnitFrame/HUDManaBar/MPLabel") as Label
@onready var level_badge_label: Label = get_node_or_null("GameplayHUD/PlayerUnitFrame/LevelBadge/LevelLabel") as Label
@onready var hero_name_label: Label = get_node_or_null("GameplayHUD/PlayerUnitFrame/HeroNameRow/HeroNameLabel") as Label
@onready var stat_points_badge: Label = get_node_or_null("GameplayHUD/PlayerUnitFrame/HeroNameRow/StatPointsBadge") as Label
@onready var hud_buff_bar: HBoxContainer = get_node_or_null("GameplayHUD/PlayerUnitFrame/HeroNameRow/HUDBuffBar") as HBoxContainer
@onready var xp_bar_bottom: ProgressBar = get_node_or_null("GameplayHUD/HUDExperienceBar") as ProgressBar
@onready var hud_icon_bar: Control = get_node_or_null("GameplayHUD/HUDIconBar") as Control
@onready var death_title_label: Label = get_node_or_null("DeathScreen/VBoxContainer/DeathTitle") as Label
@onready var btn_respawn: BaseButton = get_node_or_null("DeathScreen/VBoxContainer/RespawnButton") as BaseButton
@onready var btn_inventory_open: BaseButton = get_node_or_null("GameplayHUD/HUDIconBar/BtnInventoryOpen") as BaseButton
@onready var btn_codex_open: BaseButton = get_node_or_null("GameplayHUD/HUDIconBar/BtnCodexOpen") as BaseButton
@onready var btn_menu_open: BaseButton = get_node_or_null("GameplayHUD/HUDIconBar/BtnMenuOpen") as BaseButton

# --- МЕНЮ ПАУЗИ ---
@onready var pause_menu: Control = $SystemMenu/PauseMenu as Control
@onready var pause_title_label: Label = get_node_or_null("SystemMenu/PauseMenu/VBoxContainer/PauseTitle") as Label
@onready var btn_resume: BaseButton = $SystemMenu/PauseMenu/VBoxContainer/BtnResume as BaseButton
@onready var btn_settings: BaseButton = $SystemMenu/PauseMenu/VBoxContainer/BtnSettings as BaseButton
@onready var btn_quit: BaseButton = $SystemMenu/PauseMenu/VBoxContainer/BtnQuit as BaseButton
@onready var btn_exit_game: BaseButton = get_node_or_null("SystemMenu/PauseMenu/VBoxContainer/BtnExitGame") as BaseButton

## Використовувати виїзне бокове меню праворуч (без паузи). Вимкни, щоб повернути старе центральне меню паузи.
@export var use_side_menu: bool = true

var player_node: Player = null
var game_paused: bool = false
var selected_slot_index: int = -1
var _fps_timer: float = 0.0
var _adaptive_hud_idle_timer: float = 0.0
var _adaptive_hud_dimmed: bool = false
var _adaptive_hud_tween: Tween = null
const ADAPTIVE_HUD_IDLE_DELAY: float = 5.0
const ADAPTIVE_HUD_DIM_ALPHA: float = 0.24

# Нові різьблені золоті іконки HUD на компактних тушевих медальйонах
const ICON_HUD_MENU: String = "res://ui/sprites/icons/icon_menu_gold.png"
const ICON_HUD_INVENTORY: String = "res://ui/sprites/icons/icon_inventory_gold.png"
const ICON_HUD_CODEX: String = "res://ui/sprites/icons/icon_codex_gold.png"
const ICON_HUD_QUESTS: String = "res://ui/sprites/icons/icon_quest_gold.png"
const ICON_HUD_SKILLS: String = "res://ui/sprites/icons/icon_skills_gold.png"
const ICON_HUD_DAILY: String = "res://ui/sprites/icons/icon_daily_gold.png"
const TEX_HUD_ICON_BG_NORMAL: String = "res://ui/sprites/hud_icon_bg_normal.png"
const TEX_HUD_ICON_BG_HOVER: String = "res://ui/sprites/hud_icon_bg_hover.png"
const TEX_HUD_ICON_BG_PRESSED: String = "res://ui/sprites/hud_icon_bg_pressed.png"
const HUD_ICON_WIDTH: float = 48.0
const HUD_ICON_HEIGHT: float = 42.0
const HUD_ICON_PAD_X: float = 11.0
const HUD_ICON_PAD_Y: float = 8.0

# Програмні модулі інтерфейсу
var _btn_daily_open: Button = null
var _btn_skills_open: Button = null
var _btn_quests_open: Button = null
var _hud_icon_style_normal: StyleBoxTexture = null
var _hud_icon_style_hover: StyleBoxTexture = null
var _hud_icon_style_pressed: StyleBoxTexture = null
var _feature_toast_label: Label = null
var _feature_toast_tween: Tween = null
var _world_drop_zone: WorldDropZone = null
var _inventory_dock: HBoxContainer = null
var _character_window: CharacterWindow = null
var _inventory_window: InventoryWindow = null
var _item_action_card: ItemActionCard = null
var _touch_controls: TouchControls = null
var _settings_window: SettingsWindow = null
var _dialogue_window: NpcDialogueWindow = null
var _shop_window: ShopWindow = null
var _blacksmith_window: BlacksmithWindow = null
var _codex_window: CodexWindow = null
var _side_menu_drawer: SideMenuDrawer = null
var _confirm_dialog: ConfirmDialog = null
var _delete_confirm_overlay: Control = null
var _delete_confirm_title: Label = null
var _delete_confirm_desc: Label = null
var _delete_confirm_warn: Label = null
var _delete_qty_box: VBoxContainer = null
var _delete_qty_label: Label = null
var _delete_qty_slider: HSlider = null
var _delete_btn_one: Button = null
var _delete_btn_half: Button = null
var _delete_btn_all: Button = null
var _delete_btn_cancel: Button = null
var _delete_confirm_btn: Button = null
var _pending_delete_indices: Array[int] = []
var _pending_delete_qty: int = 1
var _pending_delete_max_qty: int = 1
var _active_npc: NpcBase = null
var _hud_xp_percent_label: Label = null
var _fps_label: Label = null
var _autosave_label: Label = null

func _ready() -> void:
	add_to_group("GameUI")

	# 1. Ховаємо зайві вікна на старті
	if gameplay_hud != null:
		gameplay_hud.show()
	if death_screen != null:
		death_screen.hide()
	if windows != null:
		windows.hide()
	if system_menu != null:
		system_menu.hide()

	# 2. Гарантуємо перехоплення кліків миші елементами UI (щоб не було випадкових атак)
	for hud_btn: BaseButton in [btn_inventory_open, btn_codex_open, btn_menu_open]:
		if hud_btn != null:
			hud_btn.mouse_filter = Control.MOUSE_FILTER_STOP
			hud_btn.focus_mode = Control.FOCUS_NONE

	# 3. Підключаємо кнопки
	if btn_respawn != null:
		btn_respawn.pressed.connect(_on_respawn_pressed)
	if btn_resume != null:
		btn_resume.pressed.connect(toggle_pause)
	if btn_settings != null:
		btn_settings.pressed.connect(_on_settings_pressed)
	if btn_quit != null:
		btn_quit.pressed.connect(_on_quit_pressed)
	if btn_exit_game != null:
		btn_exit_game.pressed.connect(_on_exit_game_pressed)
		if OS.get_name() == "iOS":
			btn_exit_game.hide()
	if btn_inventory_open != null:
		btn_inventory_open.pressed.connect(toggle_inventory)
	if btn_codex_open != null:
		btn_codex_open.pressed.connect(toggle_codex)
	if btn_menu_open != null:
		btn_menu_open.pressed.connect(_on_menu_button_pressed)

	# 4. Створюємо адаптивні вікна персонажа, інвентарю, сенсорних кнопок та налаштувань
	_center_hud_bar_labels()
	_setup_frameless_hud_icon_bar()
	_setup_dynamic_ui_panels()

	# 5. Підписуємося на глобальні налаштування, ігровий час та збереження
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		settings.settings_changed.connect(_apply_ui_settings)
		settings.hud_hidden_changed.connect(_on_hud_hidden_changed)
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null:
		tm.time_updated.connect(_on_time_updated)
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.game_saved.connect(_on_game_saved)
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)
	_apply_ui_localization()
	_apply_ui_settings()

	# 6. Шукаємо гравця і підключаємо сигнали
	await get_tree().process_frame
	var found_player: Node = get_tree().get_first_node_in_group("Player")
	if found_player is Player:
		player_node = found_player as Player

	if player_node != null and is_instance_valid(player_node):
		player_node.health_changed.connect(_on_health_changed)
		player_node.mana_changed.connect(_on_mana_changed)
		player_node.player_died.connect(_on_player_died)
		player_node.inventory_updated.connect(_on_inventory_or_equipment_changed)
		player_node.equipment_changed.connect(_on_inventory_or_equipment_changed)
		player_node.gold_changed.connect(_on_player_meta_changed)
		player_node.premium_currency_changed.connect(_on_player_meta_changed)
		player_node.level_changed.connect(_on_player_meta_changed)
		player_node.experience_changed.connect(_on_experience_changed)

		if player_node.stats != null:
			player_node.stats.stats_recalculated.connect(_on_stats_changed)
		if player_node.experience != null:
			player_node.experience.stat_points_changed.connect(_on_player_meta_changed)
		if player_node.codex != null:
			player_node.codex.codex_updated.connect(_on_inventory_or_equipment_changed)

		if player_node.stats != null and player_node.health != null and health_bar != null:
			var max_hp_init: float = player_node.stats.get_stat("max_health")
			health_bar.max_value = max_hp_init
			health_bar.value = player_node.health.current_health
			_update_hp_label(player_node.health.current_health, max_hp_init)

		if player_node.stats != null and mana_bar != null:
			var max_mp_init: float = maxf(1.0, player_node.stats.get_stat("max_mana"))
			mana_bar.max_value = max_mp_init
			mana_bar.value = player_node.current_mana
			_update_mp_label(player_node.current_mana, max_mp_init)

		_refresh_all_ui()

func _process(delta: float) -> void:
	if _fps_label != null and _fps_label.visible:
		_fps_timer += delta
		if _fps_timer >= 0.3:
			_fps_timer = 0.0
			_fps_label.text = "FPS: %d" % Engine.get_frames_per_second()

	_update_adaptive_hud(delta)

## Плавне приглушення HUD у спокійній прогулянці (коли увімкнено «Адаптивний HUD»)
func _update_adaptive_hud(delta: float) -> void:
	if gameplay_hud == null:
		return
	var settings: GameSettings = GameSettings.get_instance()
	var enabled: bool = settings != null and settings.adaptive_hud and not settings.hud_hidden
	if not enabled:
		if _adaptive_hud_dimmed or gameplay_hud.modulate.a < 0.99:
			_set_adaptive_hud_dimmed(false)
		_adaptive_hud_idle_timer = 0.0
		return

	var any_ui_open: bool = (
		game_paused
		or (windows != null and windows.visible)
		or (_codex_window != null and _codex_window.visible)
		or (_side_menu_drawer != null and _side_menu_drawer.is_menu_open())
		or (_settings_window != null and _settings_window.visible)
		or _is_any_npc_window_open()
		or get_viewport().gui_get_hovered_control() != null
	)
	var player_busy: bool = (
		player_node != null
		and is_instance_valid(player_node)
		and (player_node.is_attacking or player_node.is_dead)
	)
	if any_ui_open or player_busy:
		_wake_adaptive_hud()
		return

	_adaptive_hud_idle_timer += delta
	if not _adaptive_hud_dimmed and _adaptive_hud_idle_timer >= ADAPTIVE_HUD_IDLE_DELAY:
		_set_adaptive_hud_dimmed(true)

func _wake_adaptive_hud() -> void:
	_adaptive_hud_idle_timer = 0.0
	if _adaptive_hud_dimmed:
		_set_adaptive_hud_dimmed(false)

func _set_adaptive_hud_dimmed(dim: bool) -> void:
	_adaptive_hud_dimmed = dim
	if gameplay_hud == null:
		return
	if _adaptive_hud_tween != null and _adaptive_hud_tween.is_valid():
		_adaptive_hud_tween.kill()
	var target_a: float = ADAPTIVE_HUD_DIM_ALPHA if dim else 1.0
	var dur: float = 0.55 if dim else 0.18
	_adaptive_hud_tween = create_tween()
	_adaptive_hud_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_adaptive_hud_tween.tween_property(gameplay_hud, "modulate:a", target_a, dur)

## Точне вертикальне й горизонтальне центрування цифр на смужках HP і MP у верхньому лівому HUD
func _center_hud_bar_labels() -> void:
	for bar_lbl: Label in [hp_label, mp_label]:
		if bar_lbl == null:
			continue
		bar_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		bar_lbl.anchor_left = 0.0
		bar_lbl.anchor_top = 0.0
		bar_lbl.anchor_right = 1.0
		bar_lbl.anchor_bottom = 1.0
		bar_lbl.offset_left = 0.0
		bar_lbl.offset_right = 0.0
		bar_lbl.offset_top = 0.0
		bar_lbl.offset_bottom = 0.0
		bar_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bar_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

## Переводить нижню праву панель іконок HUD у компактні золоті іконки на круглих тушевих медальйонах
func _setup_frameless_hud_icon_bar() -> void:
	if hud_icon_bar == null:
		return

	_hud_icon_style_normal = _make_hud_medallion_style(TEX_HUD_ICON_BG_NORMAL)
	_hud_icon_style_hover = _make_hud_medallion_style(TEX_HUD_ICON_BG_HOVER)
	_hud_icon_style_pressed = _make_hud_medallion_style(TEX_HUD_ICON_BG_PRESSED)

	hud_icon_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hud_icon_bar.anchor_left = 1.0
	hud_icon_bar.anchor_right = 1.0
	hud_icon_bar.anchor_top = 1.0
	hud_icon_bar.anchor_bottom = 1.0
	hud_icon_bar.offset_left = -360.0
	hud_icon_bar.offset_right = -16.0
	hud_icon_bar.offset_top = -54.0
	hud_icon_bar.offset_bottom = -10.0
	hud_icon_bar.clip_contents = false
	hud_icon_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if hud_icon_bar is HBoxContainer:
		var hbox: HBoxContainer = hud_icon_bar as HBoxContainer
		hbox.alignment = BoxContainer.ALIGNMENT_END
		hbox.add_theme_constant_override("separation", 6)

	# Створюємо 3 нові кнопки-заглушки: Щоденні нагороди, Навички, Квести
	_btn_daily_open = _create_frameless_hud_button("BtnDailyOpen", ICON_HUD_DAILY, func() -> void: _show_coming_soon_toast("SM_DAILY_TITLE"))
	_btn_skills_open = _create_frameless_hud_button("BtnSkillsOpen", ICON_HUD_SKILLS, func() -> void: _show_coming_soon_toast("SM_SKILLS_TITLE"))
	_btn_quests_open = _create_frameless_hud_button("BtnQuestsOpen", ICON_HUD_QUESTS, func() -> void: _show_coming_soon_toast("SM_QUESTS_TITLE"))

	hud_icon_bar.add_child(_btn_daily_open)
	hud_icon_bar.add_child(_btn_skills_open)
	hud_icon_bar.add_child(_btn_quests_open)

	# Переводимо існуючі кнопки Інвентарю, Кодексу та Меню на нові золоті іконки без рамок і фону
	_style_frameless_hud_icon_btn(btn_codex_open, ICON_HUD_CODEX)
	_style_frameless_hud_icon_btn(btn_inventory_open, ICON_HUD_INVENTORY)
	_style_frameless_hud_icon_btn(btn_menu_open, ICON_HUD_MENU)

	# Чіткий порядок зліва направо (Меню завжди в крайньому правому куті)
	var ordered_btns: Array[BaseButton] = [
		_btn_daily_open,
		_btn_skills_open,
		_btn_quests_open,
		btn_codex_open,
		btn_inventory_open,
		btn_menu_open
	]
	var child_idx: int = 0
	for b: BaseButton in ordered_btns:
		if b != null and b.get_parent() == hud_icon_bar:
			hud_icon_bar.move_child(b, child_idx)
			child_idx += 1

func _create_frameless_hud_button(node_name: String, icon_path: String, on_pressed: Callable) -> Button:
	var btn: Button = Button.new()
	btn.name = node_name
	btn.pressed.connect(on_pressed)
	_style_frameless_hud_icon_btn(btn, icon_path)
	return btn

func _make_hud_medallion_style(tex_path: String) -> StyleBoxTexture:
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists(tex_path):
		st.texture = load(tex_path) as Texture2D
	st.content_margin_left = HUD_ICON_PAD_X
	st.content_margin_right = HUD_ICON_PAD_X
	st.content_margin_top = HUD_ICON_PAD_Y
	st.content_margin_bottom = HUD_ICON_PAD_Y
	return st

func _style_frameless_hud_icon_btn(btn: BaseButton, icon_path: String) -> void:
	if btn == null:
		return

	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(HUD_ICON_WIDTH, HUD_ICON_HEIGHT)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.pivot_offset = Vector2(HUD_ICON_WIDTH * 0.5, HUD_ICON_HEIGHT * 0.5)

	btn.add_theme_stylebox_override("normal", _hud_icon_style_normal)
	btn.add_theme_stylebox_override("hover", _hud_icon_style_hover)
	btn.add_theme_stylebox_override("pressed", _hud_icon_style_pressed)
	btn.add_theme_stylebox_override("focus", _hud_icon_style_hover)
	btn.add_theme_stylebox_override("disabled", _hud_icon_style_normal)

	btn.add_theme_color_override("icon_normal_color", Color(1.0, 1.0, 1.0, 0.96))
	btn.add_theme_color_override("icon_hover_color", Color(1.16, 1.10, 1.00, 1.0))
	btn.add_theme_color_override("icon_pressed_color", Color(0.84, 0.78, 0.70, 1.0))

	if btn is Button:
		var regular_btn: Button = btn as Button
		regular_btn.text = ""
		regular_btn.flat = false
		regular_btn.expand_icon = true
		regular_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if ResourceLoader.exists(icon_path):
			regular_btn.icon = load(icon_path) as Texture2D

	if not btn.has_meta("hud_hover_bound"):
		btn.set_meta("hud_hover_bound", true)
		btn.mouse_entered.connect(func() -> void: _animate_hud_icon_scale(btn, 1.10))
		btn.mouse_exited.connect(func() -> void: _animate_hud_icon_scale(btn, 1.0))
		btn.button_down.connect(func() -> void: _animate_hud_icon_scale(btn, 0.93))
		btn.button_up.connect(func() -> void:
			var target: float = 1.10 if btn.is_hovered() else 1.0
			_animate_hud_icon_scale(btn, target)
		)

func _animate_hud_icon_scale(btn: Control, target_scale: float) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	btn.pivot_offset = btn.size * 0.5
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(btn, "scale", Vector2(target_scale, target_scale), 0.10)

## Коротке повідомлення для розділів-заглушок (Квести, Навички, Щоденні нагороди)
func _show_coming_soon_toast(feature_title_key: String) -> void:
	if _feature_toast_label == null:
		return
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.hud_hidden:
		return
	var feature_name: String = LocalizationManager.t(feature_title_key)
	_feature_toast_label.text = LocalizationManager.tf("UI_FEATURE_SOON_FMT", [feature_name])
	if _feature_toast_tween != null and _feature_toast_tween.is_valid():
		_feature_toast_tween.kill()
	_feature_toast_label.modulate.a = 0.0
	_feature_toast_label.show()
	_feature_toast_tween = create_tween()
	_feature_toast_tween.tween_property(_feature_toast_label, "modulate:a", 1.0, 0.16)
	_feature_toast_tween.tween_interval(1.6)
	_feature_toast_tween.tween_property(_feature_toast_label, "modulate:a", 0.0, 0.45)
	_feature_toast_tween.tween_callback(_feature_toast_label.hide)

## Створення об'єднаного вікна Гравця + Інвентарю з Drag & Drop, картки предмета, сенсорних кнопок та налаштувань
func _setup_dynamic_ui_panels() -> void:
	if windows != null:
		# Перший шар: перехоплювач скидання предмета поза вікнами (не блокує кліки атаки поза перетягуванням)
		_world_drop_zone = WorldDropZone.new()
		_world_drop_zone.item_dropped_outside.connect(_on_drop_requested)
		windows.add_child(_world_drop_zone)

		# Об'єднаний правий контейнер: CharacterWindow стикується впритул ліворуч від InventoryWindow
		_inventory_dock = HBoxContainer.new()
		_inventory_dock.name = "InventoryDock"
		_inventory_dock.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		_inventory_dock.anchor_left = 1.0
		_inventory_dock.anchor_right = 1.0
		_inventory_dock.anchor_top = 0.5
		_inventory_dock.anchor_bottom = 0.5
		_inventory_dock.offset_left = -1012.0
		_inventory_dock.offset_right = -28.0
		_inventory_dock.offset_top = -360.0
		_inventory_dock.offset_bottom = 340.0
		_inventory_dock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_inventory_dock.alignment = BoxContainer.ALIGNMENT_END
		_inventory_dock.add_theme_constant_override("separation", 0)
		_inventory_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		windows.add_child(_inventory_dock)

		_character_window = CharacterWindow.new()
		_character_window.mouse_filter = Control.MOUSE_FILTER_STOP
		_character_window.unequip_requested.connect(_on_unequip_requested)
		_character_window.equip_drop_requested.connect(_on_equip_drop_requested)
		_character_window.allocate_stat_requested.connect(_on_allocate_stat_requested)
		_inventory_dock.add_child(_character_window)

		_inventory_window = InventoryWindow.new()
		_inventory_window.mouse_filter = Control.MOUSE_FILTER_STOP
		_inventory_window.slot_selected.connect(_select_inventory_slot)
		_inventory_window.slot_quick_action_requested.connect(_on_slot_quick_action_requested)
		_inventory_window.item_swap_requested.connect(_on_item_swap_requested)
		_inventory_window.unequip_drop_requested.connect(_on_unequip_requested)
		_inventory_window.sort_requested.connect(_on_sort_requested)
		_inventory_window.toggle_character_panel_requested.connect(_on_toggle_character_panel_requested)
		_inventory_window.delete_items_requested.connect(_on_delete_items_requested)
		_inventory_window.close_requested.connect(toggle_inventory)
		_inventory_dock.add_child(_inventory_window)

		_item_action_card = ItemActionCard.new()
		_item_action_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_item_action_card.equip_requested.connect(_on_equip_requested)
		_item_action_card.use_requested.connect(_on_use_requested)
		_item_action_card.drop_requested.connect(_on_drop_requested)
		_item_action_card.card_closed.connect(_on_item_card_closed)
		windows.add_child(_item_action_card)

		# Відновлюємо збережений стан лівої панелі Гравця (відкрита / згорнута)
		var init_settings: GameSettings = GameSettings.get_instance()
		var char_open: bool = init_settings.show_character_panel if init_settings != null else true
		_apply_character_panel_state(char_open)

	if gameplay_hud != null:
		_fps_label = Label.new()
		_fps_label.name = "HUDFpsLabel"
		_fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_fps_label.anchor_left = 1.0
		_fps_label.anchor_right = 1.0
		_fps_label.offset_left = -130.0
		_fps_label.offset_right = -20.0
		_fps_label.offset_top = 16.0
		_fps_label.offset_bottom = 44.0
		_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fps_label.add_theme_font_size_override("font_size", 16)
		_fps_label.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
		_fps_label.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
		_fps_label.add_theme_constant_override("outline_size", 3)
		_fps_label.text = "FPS: 60"
		_fps_label.visible = false
		gameplay_hud.add_child(_fps_label)

		_touch_controls = TouchControls.new()
		_touch_controls.move_axis_changed.connect(_on_touch_move_axis)
		_touch_controls.attack_pressed.connect(_on_touch_attack_pressed)
		gameplay_hud.add_child(_touch_controls)

		# Показник відсотка досвіду в лівому нижньому кутку прямо над 3px шкалою XP (EXP 64.28%)
		_hud_xp_percent_label = Label.new()
		_hud_xp_percent_label.name = "HUDExpPercentLabel"
		_hud_xp_percent_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		_hud_xp_percent_label.anchor_left = 0.0
		_hud_xp_percent_label.anchor_right = 0.0
		_hud_xp_percent_label.anchor_top = 1.0
		_hud_xp_percent_label.anchor_bottom = 1.0
		_hud_xp_percent_label.offset_left = 14.0
		_hud_xp_percent_label.offset_right = 240.0
		_hud_xp_percent_label.offset_top = -31.0
		_hud_xp_percent_label.offset_bottom = -6.0
		_hud_xp_percent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_hud_xp_percent_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_hud_xp_percent_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hud_xp_percent_label.add_theme_font_size_override("font_size", 16)
		_hud_xp_percent_label.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
		_hud_xp_percent_label.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
		_hud_xp_percent_label.add_theme_constant_override("outline_size", 4)
		_hud_xp_percent_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.78))
		_hud_xp_percent_label.add_theme_constant_override("shadow_offset_x", 0)
		_hud_xp_percent_label.add_theme_constant_override("shadow_offset_y", 1)
		_hud_xp_percent_label.text = "EXP 0.00%"
		gameplay_hud.add_child(_hud_xp_percent_label)

		# Ненав'язливий індикатор автозбереження у верхньому лівому/нижньому куті HUD
		_autosave_label = Label.new()
		_autosave_label.name = "HUDAutosaveLabel"
		_autosave_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_autosave_label.anchor_left = 1.0
		_autosave_label.anchor_right = 1.0
		_autosave_label.anchor_top = 0.0
		_autosave_label.anchor_bottom = 0.0
		_autosave_label.offset_left = -240.0
		_autosave_label.offset_right = -20.0
		_autosave_label.offset_top = 46.0
		_autosave_label.offset_bottom = 74.0
		_autosave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_autosave_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_autosave_label.add_theme_font_size_override("font_size", 14)
		_autosave_label.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
		_autosave_label.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
		_autosave_label.add_theme_constant_override("outline_size", 3)
		_autosave_label.text = "Автозбереження ✓"
		_autosave_label.hide()
		gameplay_hud.add_child(_autosave_label)

		# Ненав'язливе повідомлення про розділи в розробці (Квести / Навички / Щоденні нагороди)
		_feature_toast_label = Label.new()
		_feature_toast_label.name = "HUDFeatureToast"
		_feature_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_feature_toast_label.anchor_left = 0.5
		_feature_toast_label.anchor_right = 0.5
		_feature_toast_label.anchor_top = 0.0
		_feature_toast_label.anchor_bottom = 0.0
		_feature_toast_label.offset_left = -260.0
		_feature_toast_label.offset_right = 260.0
		_feature_toast_label.offset_top = 18.0
		_feature_toast_label.offset_bottom = 50.0
		_feature_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_feature_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_feature_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_feature_toast_label.add_theme_font_size_override("font_size", 16)
		_feature_toast_label.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
		_feature_toast_label.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
		_feature_toast_label.add_theme_constant_override("outline_size", 4)
		_feature_toast_label.hide()
		gameplay_hud.add_child(_feature_toast_label)

	_dialogue_window = NpcDialogueWindow.new()
	_dialogue_window.trade_requested.connect(_on_npc_trade_requested)
	_dialogue_window.workshop_requested.connect(_on_npc_workshop_requested)
	_dialogue_window.closed.connect(_on_npc_dialogue_closed)
	add_child(_dialogue_window)

	_shop_window = ShopWindow.new()
	_shop_window.closed.connect(_on_npc_shop_closed)
	add_child(_shop_window)

	_blacksmith_window = BlacksmithWindow.new()
	_blacksmith_window.closed.connect(_on_npc_shop_closed)
	add_child(_blacksmith_window)

	_codex_window = CodexWindow.new()
	_codex_window.closed.connect(_on_codex_closed)
	add_child(_codex_window)

	_side_menu_drawer = SideMenuDrawer.new()
	_side_menu_drawer.inventory_requested.connect(_on_side_menu_inventory_requested)
	_side_menu_drawer.character_requested.connect(_on_side_menu_character_requested)
	_side_menu_drawer.codex_requested.connect(_on_side_menu_codex_requested)
	_side_menu_drawer.coming_soon_requested.connect(_on_side_menu_coming_soon_requested)
	_side_menu_drawer.settings_requested.connect(_on_side_menu_settings_requested)
	_side_menu_drawer.save_game_requested.connect(_on_side_menu_save_requested)
	_side_menu_drawer.main_menu_requested.connect(_on_quit_pressed)
	_side_menu_drawer.exit_game_requested.connect(_on_exit_game_pressed)
	_side_menu_drawer.closed.connect(_sync_touch_controls_state)
	add_child(_side_menu_drawer)

	_settings_window = SettingsWindow.new()
	add_child(_settings_window)

	_confirm_dialog = ConfirmDialog.new()
	add_child(_confirm_dialog)

	_build_delete_confirm_modal()

## Модальне вікно підтвердження видалення одного або кількох предметів через кошик
func _build_delete_confirm_modal() -> void:
	_delete_confirm_overlay = Control.new()
	_delete_confirm_overlay.name = "DeleteConfirmOverlay"
	_delete_confirm_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_delete_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_delete_confirm_overlay.visible = false
	add_child(_delete_confirm_overlay)

	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.035, 0.045, 0.72)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_delete_confirm_overlay.add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_delete_confirm_overlay.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(440.0, 220.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	_delete_confirm_title = Label.new()
	_delete_confirm_title.text = LocalizationManager.t("INV_DEL_TITLE")
	_delete_confirm_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_delete_confirm_title.add_theme_font_size_override("font_size", 21)
	_delete_confirm_title.add_theme_color_override("font_color", Color(0.96, 0.56, 0.46))
	vbox.add_child(_delete_confirm_title)

	vbox.add_child(HSeparator.new())

	_delete_confirm_desc = Label.new()
	_delete_confirm_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_delete_confirm_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_delete_confirm_desc.add_theme_font_size_override("font_size", 15)
	_delete_confirm_desc.add_theme_color_override("font_color", Color(0.86, 0.84, 0.79))
	vbox.add_child(_delete_confirm_desc)

	# Вибір точної кількості при видаленні частини стаку (1, половина, слайдер або всі)
	_delete_qty_box = VBoxContainer.new()
	_delete_qty_box.add_theme_constant_override("separation", 8)
	_delete_qty_box.visible = false
	vbox.add_child(_delete_qty_box)

	_delete_qty_label = Label.new()
	_delete_qty_label.text = "Кількість для видалення: 1 / 1"
	_delete_qty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_delete_qty_label.add_theme_font_size_override("font_size", 14)
	_delete_qty_label.add_theme_color_override("font_color", Color(0.94, 0.84, 0.56))
	_delete_qty_box.add_child(_delete_qty_label)

	var qty_slider_row: HBoxContainer = HBoxContainer.new()
	qty_slider_row.add_theme_constant_override("separation", 8)
	_delete_qty_box.add_child(qty_slider_row)

	var btn_minus: Button = _make_compact_modal_btn("-", 34.0)
	btn_minus.pressed.connect(func() -> void: _set_delete_qty(_pending_delete_qty - 1))
	qty_slider_row.add_child(btn_minus)

	_delete_qty_slider = HSlider.new()
	_delete_qty_slider.min_value = 1.0
	_delete_qty_slider.max_value = 1.0
	_delete_qty_slider.step = 1.0
	_delete_qty_slider.value = 1.0
	_delete_qty_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_delete_qty_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_delete_qty_slider.value_changed.connect(func(v: float) -> void: _set_delete_qty(int(roundf(v))))
	qty_slider_row.add_child(_delete_qty_slider)

	var btn_plus: Button = _make_compact_modal_btn("+", 34.0)
	btn_plus.pressed.connect(func() -> void: _set_delete_qty(_pending_delete_qty + 1))
	qty_slider_row.add_child(btn_plus)

	var presets_row: HBoxContainer = HBoxContainer.new()
	presets_row.alignment = BoxContainer.ALIGNMENT_CENTER
	presets_row.add_theme_constant_override("separation", 8)
	_delete_qty_box.add_child(presets_row)

	_delete_btn_one = _make_compact_modal_btn(LocalizationManager.t("INV_DEL_ONE_PCS"), 72.0)
	_delete_btn_one.pressed.connect(func() -> void: _set_delete_qty(1))
	presets_row.add_child(_delete_btn_one)

	_delete_btn_half = _make_compact_modal_btn(LocalizationManager.t("INV_DEL_HALF"), 96.0)
	_delete_btn_half.pressed.connect(func() -> void: _set_delete_qty(maxi(1, int(floor(float(_pending_delete_max_qty) * 0.5)))))
	presets_row.add_child(_delete_btn_half)

	_delete_btn_all = _make_compact_modal_btn(LocalizationManager.t("UI_ALL"), 76.0)
	_delete_btn_all.pressed.connect(func() -> void: _set_delete_qty(_pending_delete_max_qty))
	presets_row.add_child(_delete_btn_all)

	_delete_confirm_warn = Label.new()
	_delete_confirm_warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_delete_confirm_warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_delete_confirm_warn.add_theme_font_size_override("font_size", 14)
	_delete_confirm_warn.add_theme_color_override("font_color", Color(0.98, 0.72, 0.30))
	_delete_confirm_warn.visible = false
	vbox.add_child(_delete_confirm_warn)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 16)
	vbox.add_child(btn_row)

	_delete_btn_cancel = Button.new()
	_delete_btn_cancel.text = LocalizationManager.t("UI_CANCEL")
	_delete_btn_cancel.custom_minimum_size = Vector2(160.0, 44.0)
	_delete_btn_cancel.focus_mode = Control.FOCUS_NONE
	_delete_btn_cancel.pressed.connect(_close_delete_confirm_modal)
	btn_row.add_child(_delete_btn_cancel)

	_delete_confirm_btn = Button.new()
	_delete_confirm_btn.text = LocalizationManager.t("INV_DEL_BTN_FOREVER")
	_delete_confirm_btn.custom_minimum_size = Vector2(196.0, 44.0)
	_delete_confirm_btn.focus_mode = Control.FOCUS_NONE
	_delete_confirm_btn.add_theme_color_override("font_color", Color(1.0, 0.62, 0.56))
	_delete_confirm_btn.pressed.connect(_on_confirm_delete_items)
	btn_row.add_child(_delete_confirm_btn)

func _make_compact_modal_btn(label_text: String, min_width: float) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(min_width, 32.0)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 13)
	var st_norm: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists("res://ui/sprites/btn_ink_sq_normal.png"):
		st_norm.texture = load("res://ui/sprites/btn_ink_sq_normal.png") as Texture2D
	st_norm.texture_margin_left = 10.0
	st_norm.texture_margin_right = 10.0
	st_norm.texture_margin_top = 8.0
	st_norm.texture_margin_bottom = 8.0
	st_norm.content_margin_left = 8.0
	st_norm.content_margin_right = 8.0
	var st_hov: StyleBoxTexture = StyleBoxTexture.new()
	if ResourceLoader.exists("res://ui/sprites/btn_ink_sq_hover.png"):
		st_hov.texture = load("res://ui/sprites/btn_ink_sq_hover.png") as Texture2D
	st_hov.texture_margin_left = 10.0
	st_hov.texture_margin_right = 10.0
	st_hov.texture_margin_top = 8.0
	st_hov.texture_margin_bottom = 8.0
	st_hov.content_margin_left = 8.0
	st_hov.content_margin_right = 8.0
	btn.add_theme_stylebox_override("normal", st_norm)
	btn.add_theme_stylebox_override("hover", st_hov)
	btn.add_theme_stylebox_override("pressed", st_norm)
	btn.add_theme_stylebox_override("focus", st_hov)
	return btn

func _set_delete_qty(new_qty: int) -> void:
	_pending_delete_qty = clampi(new_qty, 1, maxi(1, _pending_delete_max_qty))
	if _delete_qty_slider != null and not is_equal_approx(_delete_qty_slider.value, float(_pending_delete_qty)):
		_delete_qty_slider.set_value_no_signal(float(_pending_delete_qty))
	if _delete_qty_label != null:
		_delete_qty_label.text = LocalizationManager.tf("INV_DEL_QTY_FMT", [_pending_delete_qty, _pending_delete_max_qty])
	if _delete_confirm_btn != null and _delete_qty_box != null and _delete_qty_box.visible:
		_delete_confirm_btn.text = LocalizationManager.tf("INV_DEL_BTN_QTY", [_pending_delete_qty])

## Застосування всіх перемикачів видимості інтерфейсу з GameSettings
func _apply_ui_settings() -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings == null:
		return

	var hide_all: bool = settings.hud_hidden
	if gameplay_hud != null:
		gameplay_hud.visible = not hide_all
	if hide_all and windows != null:
		windows.hide()
	if hide_all and _side_menu_drawer != null and _side_menu_drawer.is_menu_open():
		_side_menu_drawer.close_menu(true)

	if player_unit_frame != null:
		player_unit_frame.visible = settings.show_hud_health_bar
	elif health_bar != null:
		health_bar.visible = settings.show_hud_health_bar
	if xp_bar_bottom != null:
		xp_bar_bottom.visible = settings.show_hud_info_bar
	if _hud_xp_percent_label != null:
		_hud_xp_percent_label.visible = settings.show_hud_info_bar
	if hud_icon_bar != null:
		hud_icon_bar.visible = settings.show_inventory_button
	elif btn_inventory_open != null:
		btn_inventory_open.visible = settings.show_inventory_button
	if _fps_label != null:
		_fps_label.visible = settings.show_fps_counter
	if _touch_controls != null:
		_touch_controls.set_force_enabled(settings.force_touch_controls)

	_sync_touch_controls_state()

func _on_hud_hidden_changed(_is_hidden: bool) -> void:
	_apply_ui_settings()

func _on_time_updated(_hour: float, _day: int) -> void:
	if _side_menu_drawer != null and _side_menu_drawer.is_menu_open():
		_side_menu_drawer.refresh_clock()

func _on_game_saved(_slot: int, success: bool) -> void:
	if not success or _autosave_label == null:
		return
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.hud_hidden:
		return
	_autosave_label.modulate.a = 1.0
	_autosave_label.show()
	var tween: Tween = create_tween()
	tween.tween_interval(1.2)
	tween.tween_property(_autosave_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(_autosave_label.hide)

func _exit_tree() -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		if settings.settings_changed.is_connected(_apply_ui_settings):
			settings.settings_changed.disconnect(_apply_ui_settings)
		if settings.hud_hidden_changed.is_connected(_on_hud_hidden_changed):
			settings.hud_hidden_changed.disconnect(_on_hud_hidden_changed)
	var tm: TimeManager = TimeManager.get_instance()
	if tm != null and tm.time_updated.is_connected(_on_time_updated):
		tm.time_updated.disconnect(_on_time_updated)
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null and save_mgr.game_saved.is_connected(_on_game_saved):
		save_mgr.game_saved.disconnect(_on_game_saved)
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _on_language_changed(_locale: String) -> void:
	_apply_ui_localization()
	_refresh_all_ui()

func _apply_ui_localization() -> void:
	if _btn_daily_open != null:
		_btn_daily_open.tooltip_text = LocalizationManager.t("HUD_TIP_DAILY")
	if _btn_skills_open != null:
		_btn_skills_open.tooltip_text = LocalizationManager.t("HUD_TIP_SKILLS")
	if _btn_quests_open != null:
		_btn_quests_open.tooltip_text = LocalizationManager.t("HUD_TIP_QUESTS")
	if btn_inventory_open != null:
		btn_inventory_open.tooltip_text = LocalizationManager.t("HUD_TIP_INVENTORY")
	if btn_codex_open != null:
		btn_codex_open.tooltip_text = LocalizationManager.t("HUD_TIP_CODEX")
	if btn_menu_open != null:
		btn_menu_open.tooltip_text = LocalizationManager.t("HUD_TIP_MENU")
	if _autosave_label != null:
		_autosave_label.text = LocalizationManager.t("HUD_AUTOSAVE_OK")
	if death_title_label != null:
		death_title_label.text = LocalizationManager.t("HUD_DEATH_TITLE")
	if btn_respawn != null:
		btn_respawn.text = LocalizationManager.t("HUD_DEATH_RESPAWN")
	if pause_title_label != null:
		pause_title_label.text = LocalizationManager.t("HUD_PAUSE_TITLE")
	if btn_resume != null:
		btn_resume.text = LocalizationManager.t("MENU_CONTINUE")
	if btn_settings != null:
		btn_settings.text = LocalizationManager.t("MENU_SETTINGS")
	if btn_quit != null:
		btn_quit.text = LocalizationManager.t("MENU_MAIN_MENU")
	if btn_exit_game != null:
		btn_exit_game.text = LocalizationManager.t("MENU_EXIT_GAME")
	if _delete_confirm_title != null:
		_delete_confirm_title.text = LocalizationManager.t("INV_DEL_TITLE")
	if _delete_btn_one != null:
		_delete_btn_one.text = LocalizationManager.t("INV_DEL_ONE_PCS")
	if _delete_btn_half != null:
		_delete_btn_half.text = LocalizationManager.t("INV_DEL_HALF")
	if _delete_btn_all != null:
		_delete_btn_all.text = LocalizationManager.t("UI_ALL")
	if _delete_btn_cancel != null:
		_delete_btn_cancel.text = LocalizationManager.t("UI_CANCEL")
	if _delete_confirm_btn != null and (_delete_qty_box == null or not _delete_qty_box.visible):
		_delete_confirm_btn.text = LocalizationManager.t("INV_DEL_BTN_FOREVER")

## Примусове увімкнення/вимкнення мобільних кнопок (для тесту на ПК з Адмін-панелі)
func set_touch_controls_override(enabled: bool) -> void:
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		settings.force_touch_controls = enabled
		settings.save_settings()
		settings.settings_changed.emit()
	elif _touch_controls != null:
		_touch_controls.set_force_enabled(enabled)

func _on_touch_move_axis(axis: float) -> void:
	if player_node != null and is_instance_valid(player_node):
		player_node.set_touch_move_axis(axis)

func _on_touch_attack_pressed() -> void:
	if player_node != null and is_instance_valid(player_node):
		player_node.perform_attack()

func _sync_touch_controls_state() -> void:
	if _touch_controls == null:
		return
	var settings: GameSettings = GameSettings.get_instance()
	var hide_all: bool = settings != null and settings.hud_hidden
	var inv_open: bool = windows != null and windows.visible
	var dead_open: bool = death_screen != null and death_screen.visible
	var settings_open: bool = _settings_window != null and _settings_window.visible
	var npc_ui_open: bool = _is_any_npc_window_open()
	var codex_open: bool = _codex_window != null and _codex_window.visible
	var side_menu_open: bool = _side_menu_drawer != null and _side_menu_drawer.is_menu_open()
	_touch_controls.set_gameplay_active(not hide_all and not inv_open and not game_paused and not dead_open and not settings_open and not npc_ui_open and not codex_open and not side_menu_open)

func _is_any_npc_window_open() -> bool:
	return (
		(_dialogue_window != null and _dialogue_window.visible)
		or (_shop_window != null and _shop_window.visible)
		or (_blacksmith_window != null and _blacksmith_window.visible)
	)

## Відкриття вікна діалогу з NPC (викликається з NpcBase по клавіші E)
func open_npc_dialogue(npc: NpcBase) -> void:
	if npc == null or not is_instance_valid(npc) or game_paused:
		return
	if _side_menu_drawer != null and _side_menu_drawer.is_menu_open():
		_side_menu_drawer.close_menu(true)
	if windows != null and windows.visible:
		toggle_inventory()
	_active_npc = npc
	if _dialogue_window != null:
		_dialogue_window.open_dialogue(npc)
	_sync_touch_controls_state()

## Закриття діалогу, крамниці та кузні NPC із завершенням стану взаємодії
func close_npc_windows() -> void:
	if _dialogue_window != null and _dialogue_window.visible:
		_dialogue_window.hide()
	if _shop_window != null and _shop_window.visible:
		_shop_window.hide()
	if _blacksmith_window != null and _blacksmith_window.visible:
		_blacksmith_window.hide()
	if _active_npc != null and is_instance_valid(_active_npc):
		_active_npc.end_interaction()
	_active_npc = null
	_sync_touch_controls_state()

func _on_npc_trade_requested(npc: NpcBase) -> void:
	if _shop_window != null and player_node != null and is_instance_valid(player_node):
		_active_npc = npc
		_shop_window.open_shop(npc, player_node)
	_sync_touch_controls_state()

func _on_npc_workshop_requested(npc: NpcBase) -> void:
	if _blacksmith_window != null and player_node != null and is_instance_valid(player_node):
		_active_npc = npc
		_blacksmith_window.open_workshop(npc, player_node)
	_sync_touch_controls_state()

func _on_npc_dialogue_closed() -> void:
	if (_shop_window != null and _shop_window.visible) or (_blacksmith_window != null and _blacksmith_window.visible):
		return
	if _active_npc != null and is_instance_valid(_active_npc):
		_active_npc.end_interaction()
	_active_npc = null
	_sync_touch_controls_state()

func _on_npc_shop_closed() -> void:
	if _active_npc != null and is_instance_valid(_active_npc):
		_active_npc.end_interaction()
	_active_npc = null
	_sync_touch_controls_state()

## Відкриття або закриття вікна Кодексу / Колекції (клавіша K або кнопка у вікні Персонажа)
func toggle_codex() -> void:
	if _codex_window == null or player_node == null or not is_instance_valid(player_node):
		return
	if _codex_window.visible:
		_codex_window.close_codex()
	else:
		var settings: GameSettings = GameSettings.get_instance()
		if settings != null and settings.hud_hidden:
			settings.toggle_hud_hidden()
		if _side_menu_drawer != null and _side_menu_drawer.is_menu_open():
			_side_menu_drawer.close_menu(true)
		if windows != null and windows.visible:
			toggle_inventory()
		close_npc_windows()
		_codex_window.open_codex(player_node)
		_sync_touch_controls_state()

func _on_codex_closed() -> void:
	_sync_touch_controls_state()

## Вибір слота інвентарю з відкриттям touch-friendly картки дій
func _select_inventory_slot(slot_index: int) -> void:
	if player_node == null or not is_instance_valid(player_node):
		return

	if slot_index < 0 or slot_index >= player_node.inventory.size():
		selected_slot_index = -1
		if _item_action_card != null:
			_item_action_card.close_card()
		update_inventory_visuals()
		return

	selected_slot_index = slot_index
	if _item_action_card != null:
		var sel_item: ItemData = player_node.inventory[slot_index]
		var eq_cmp: EquipmentData = player_node.get_equipped_for_comparison(sel_item as EquipmentData) if sel_item is EquipmentData else null
		_item_action_card.show_item(slot_index, sel_item, eq_cmp)
	update_inventory_visuals()

## Оновлення відображення всіх слотів інвентарю (8 колонок, пошук, фільтри, підсвітка вибору)
func update_inventory_visuals() -> void:
	if _inventory_window == null or player_node == null or not is_instance_valid(player_node):
		return

	var items: Array[ItemData] = player_node.inventory
	if selected_slot_index >= items.size():
		selected_slot_index = -1
		if _item_action_card != null:
			_item_action_card.close_card()
	elif selected_slot_index >= 0 and _item_action_card != null and _item_action_card.visible:
		var cur_item: ItemData = items[selected_slot_index]
		var eq_cmp: EquipmentData = player_node.get_equipped_for_comparison(cur_item as EquipmentData) if cur_item is EquipmentData else null
		_item_action_card.show_item(selected_slot_index, cur_item, eq_cmp)

	_inventory_window.refresh_from_player(player_node, selected_slot_index)

func _update_hp_label(cur_hp: float, max_hp: float) -> void:
	if hp_label != null:
		hp_label.text = "%s / %s" % [
			InventoryWindow.format_number(maxi(0, int(roundf(cur_hp)))),
			InventoryWindow.format_number(maxi(1, int(roundf(max_hp))))
		]

func _update_mp_label(cur_mp: float, max_mp: float) -> void:
	if mp_label != null:
		mp_label.text = "%s / %s" % [
			InventoryWindow.format_number(maxi(0, int(roundf(cur_mp)))),
			InventoryWindow.format_number(maxi(1, int(roundf(max_mp))))
		]

## Оновлення верхнього лівого фрейму героя (рівень у шестикутнику, ім'я, очки) та нижньої 3px шкали XP
func _refresh_hud_info() -> void:
	if player_node == null or not is_instance_valid(player_node):
		return
	var lvl: int = player_node.experience.current_level if player_node.experience != null else 1
	var xp_cur: int = player_node.experience.current_xp if player_node.experience != null else 0
	var xp_next: int = player_node.experience.get_xp_for_next_level() if player_node.experience != null else 100
	var free_pts: int = player_node.experience.unspent_stat_points if player_node.experience != null else 0

	if level_badge_label != null:
		level_badge_label.text = str(lvl)
	if hero_name_label != null:
		var is_default_hero: bool = player_node.hero_name.is_empty() or player_node.hero_name == "Герой"
		hero_name_label.text = LocalizationManager.t("HUD_HERO_DEFAULT") if is_default_hero else player_node.hero_name
	if stat_points_badge != null:
		stat_points_badge.visible = free_pts > 0
		if free_pts > 0:
			stat_points_badge.text = "(+%d)" % free_pts

	if xp_bar_bottom != null:
		if xp_next > 0:
			xp_bar_bottom.max_value = float(xp_next)
			xp_bar_bottom.value = float(xp_cur)
		else:
			xp_bar_bottom.max_value = 100.0
			xp_bar_bottom.value = 100.0
	if _hud_xp_percent_label != null:
		if xp_next > 0:
			var xp_pct: float = clampf((float(xp_cur) / float(xp_next)) * 100.0, 0.0, 99.99)
			_hud_xp_percent_label.text = "EXP %.2f%%" % xp_pct
		else:
			_hud_xp_percent_label.text = "EXP MAX"

## Перемикання відкритості лівої панелі Гравця зі збереженням стану в GameSettings
func _on_toggle_character_panel_requested() -> void:
	var new_state: bool = not (_character_window != null and _character_window.visible)
	_apply_character_panel_state(new_state)

	var settings: GameSettings = GameSettings.get_instance()
	if settings != null:
		settings.show_character_panel = new_state
		settings.save_settings()

func _apply_character_panel_state(is_open: bool) -> void:
	if _character_window != null:
		_character_window.visible = is_open
	if _inventory_window != null:
		_inventory_window.set_character_panel_open(is_open)
	_position_item_action_card(is_open)

## Розташовує картку обраного предмета (та парне порівняння) ліворуч від об'єднаного вікна
func _position_item_action_card(char_panel_open: bool) -> void:
	if _item_action_card == null:
		return
	_item_action_card.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_item_action_card.anchor_left = 1.0
	_item_action_card.anchor_right = 1.0
	_item_action_card.anchor_top = 0.5
	_item_action_card.anchor_bottom = 0.5
	var right_edge: float = -1024.0 if char_panel_open else -560.0
	_item_action_card.offset_left = right_edge - 620.0
	_item_action_card.offset_right = right_edge
	_item_action_card.offset_top = -270.0
	_item_action_card.offset_bottom = 270.0

func _refresh_all_ui() -> void:
	update_inventory_visuals()
	_refresh_hud_info()
	if _character_window != null and player_node != null:
		_character_window.refresh_from_player(player_node)
	if _side_menu_drawer != null and _side_menu_drawer.is_menu_open() and player_node != null:
		_side_menu_drawer.refresh_from_player(player_node)

# --- ОБРОБНИКИ ДІЙ ІЗ ПРЕДМЕТАМИ ТА ХАРАКТЕРИСТИКАМИ ---
func _on_slot_quick_action_requested(slot_index: int) -> void:
	if player_node == null or not is_instance_valid(player_node):
		return
	if slot_index < 0 or slot_index >= player_node.inventory.size():
		return
	var item: ItemData = player_node.inventory[slot_index]
	if item == null:
		return
	if item is EquipmentData:
		_on_equip_requested(slot_index)
	elif item.type == ItemData.ItemType.CONSUMABLE:
		_on_use_requested(slot_index)

func _on_equip_requested(slot_index: int) -> void:
	if player_node != null and is_instance_valid(player_node):
		if player_node.equip_from_inventory(slot_index):
			selected_slot_index = -1
			if _item_action_card != null:
				_item_action_card.close_card()
			_refresh_all_ui()

func _on_use_requested(slot_index: int) -> void:
	if player_node != null and is_instance_valid(player_node):
		player_node.use_consumable_from_inventory(slot_index)
		_refresh_all_ui()

func _on_drop_requested(slot_index: int) -> void:
	if player_node != null and is_instance_valid(player_node):
		if player_node.drop_from_inventory(slot_index):
			selected_slot_index = -1
			if _item_action_card != null:
				_item_action_card.close_card()
			_refresh_all_ui()

func _on_item_card_closed() -> void:
	selected_slot_index = -1
	update_inventory_visuals()

func _on_equip_drop_requested(slot_index: int, target_slot: int) -> void:
	if player_node != null and is_instance_valid(player_node):
		if player_node.equip_from_inventory_to_slot(slot_index, target_slot):
			selected_slot_index = -1
			if _item_action_card != null:
				_item_action_card.close_card()
			_refresh_all_ui()

func _on_item_swap_requested(from_index: int, to_index: int) -> void:
	if player_node != null and is_instance_valid(player_node):
		if player_node.swap_inventory_items(from_index, to_index):
			selected_slot_index = -1
			if _item_action_card != null:
				_item_action_card.close_card()
			_refresh_all_ui()

func _on_delete_items_requested(indices: Array[int]) -> void:
	if player_node == null or not is_instance_valid(player_node) or _delete_confirm_overlay == null:
		return
	var valid: Array[int] = []
	var names: Array[String] = []
	var has_valuable: bool = false
	for idx: int in indices:
		if idx >= 0 and idx < player_node.inventory.size() and not valid.has(idx):
			valid.append(idx)
			var item: ItemData = player_node.inventory[idx]
			if item != null:
				var title_str: String = (item as EquipmentData).get_display_name() if item is EquipmentData else item.get_localized_name()
				if item.quantity > 1:
					title_str += " x%d" % item.quantity
				names.append(title_str)
				if int(item.rarity) >= int(ItemData.Rarity.RARE):
					has_valuable = true

	if valid.is_empty():
		return
	_pending_delete_indices = valid

	var preview_lines: Array[String] = []
	var max_preview: int = mini(5, names.size())
	for i: int in range(max_preview):
		preview_lines.append("• " + names[i])
	if names.size() > max_preview:
		preview_lines.append(LocalizationManager.tf("INV_DEL_AND_MORE", [names.size() - max_preview]))

	var single_stack_item: ItemData = null
	if valid.size() == 1:
		var only_item: ItemData = player_node.inventory[valid[0]]
		if only_item != null and only_item.quantity > 1:
			single_stack_item = only_item

	if single_stack_item != null:
		_pending_delete_max_qty = single_stack_item.quantity
		_delete_qty_slider.max_value = float(_pending_delete_max_qty)
		_delete_qty_box.visible = true
		_set_delete_qty(1)
		_delete_confirm_desc.text = LocalizationManager.tf("INV_DEL_STACK_DESC", [
			single_stack_item.get_localized_name(),
			single_stack_item.quantity
		])
	else:
		_pending_delete_max_qty = 1
		_pending_delete_qty = 1
		if _delete_qty_box != null:
			_delete_qty_box.visible = false
		if _delete_confirm_btn != null:
			_delete_confirm_btn.text = LocalizationManager.t("INV_DEL_BTN_FOREVER")
		if valid.size() == 1:
			_delete_confirm_desc.text = LocalizationManager.tf("INV_DEL_SINGLE_DESC", [preview_lines[0]])
		else:
			_delete_confirm_desc.text = LocalizationManager.tf("INV_DEL_MULTI_DESC", [
				valid.size(),
				"\n".join(preview_lines)
			])

	_delete_confirm_warn.visible = has_valuable
	if has_valuable:
		_delete_confirm_warn.text = LocalizationManager.t("INV_DEL_VALUABLE_WARN")

	_delete_confirm_overlay.show()

func _close_delete_confirm_modal() -> void:
	_pending_delete_indices.clear()
	_pending_delete_qty = 1
	_pending_delete_max_qty = 1
	if _delete_confirm_overlay != null:
		_delete_confirm_overlay.hide()

func _on_confirm_delete_items() -> void:
	if player_node != null and is_instance_valid(player_node) and not _pending_delete_indices.is_empty():
		if _delete_qty_box != null and _delete_qty_box.visible and _pending_delete_indices.size() == 1:
			player_node.delete_inventory_item_quantity(_pending_delete_indices[0], _pending_delete_qty)
		else:
			player_node.delete_inventory_items(_pending_delete_indices)
		selected_slot_index = -1
		if _item_action_card != null:
			_item_action_card.close_card()
		if _inventory_window != null:
			_inventory_window.clear_trash_selection()
		_refresh_all_ui()
	_close_delete_confirm_modal()

func _on_sort_requested(sort_mode: int, descending: bool) -> void:
	if player_node != null and is_instance_valid(player_node):
		selected_slot_index = -1
		if _item_action_card != null:
			_item_action_card.close_card()
		player_node.sort_inventory(sort_mode, descending)
		_refresh_all_ui()

func _on_unequip_requested(slot_type: int) -> void:
	if player_node != null and is_instance_valid(player_node):
		player_node.unequip_to_inventory(slot_type)
		_refresh_all_ui()

func _on_allocate_stat_requested(stat_name: String) -> void:
	if player_node != null and is_instance_valid(player_node) and player_node.experience != null:
		player_node.experience.allocate_stat_point(stat_name, 1)
		_refresh_all_ui()

# --- ОБРОБКА ВВОДУ ---
func _input(event: InputEvent) -> void:
	if player_node == null or not is_instance_valid(player_node) or player_node.is_dead:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().gui_release_focus()
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("ui_cancel"):
		if _confirm_dialog != null and _confirm_dialog.visible:
			_confirm_dialog.close_dialog()
			get_viewport().set_input_as_handled()
			return
		if _delete_confirm_overlay != null and _delete_confirm_overlay.visible:
			_close_delete_confirm_modal()
			get_viewport().set_input_as_handled()
			return
		if _settings_window != null and _settings_window.visible:
			_settings_window.handle_cancel_input()
			get_viewport().set_input_as_handled()
			return
		if _codex_window != null and _codex_window.visible:
			if not _codex_window.handle_cancel_input():
				_codex_window.close_codex()
			get_viewport().set_input_as_handled()
			return
		if _blacksmith_window != null and _blacksmith_window.visible and _blacksmith_window.handle_cancel_input():
			get_viewport().set_input_as_handled()
			return
		if _is_any_npc_window_open():
			close_npc_windows()
			get_viewport().set_input_as_handled()
			return
		if windows != null and windows.visible:
			toggle_inventory()
		elif use_side_menu and _side_menu_drawer != null:
			toggle_side_menu()
		else:
			toggle_pause()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("codex"):
		if not game_paused and (_settings_window == null or not _settings_window.visible):
			toggle_codex()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("inventory"):
		var codex_open: bool = _codex_window != null and _codex_window.visible
		if not game_paused and not _is_any_npc_window_open() and not codex_open and (_settings_window == null or not _settings_window.visible):
			toggle_inventory()
			get_viewport().set_input_as_handled()

func toggle_inventory() -> void:
	if windows == null:
		return
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.hud_hidden:
		settings.toggle_hud_hidden()

	windows.visible = not windows.visible
	if windows.visible:
		if _side_menu_drawer != null and _side_menu_drawer.is_menu_open():
			_side_menu_drawer.close_menu(true)
		_refresh_all_ui()
	else:
		selected_slot_index = -1
		if _inventory_window != null:
			_inventory_window.reset_search_focus()
			_inventory_window.clear_trash_selection()
		if _item_action_card != null:
			_item_action_card.close_card()
		_close_delete_confirm_modal()
	_sync_touch_controls_state()

func toggle_pause() -> void:
	game_paused = not game_paused
	get_tree().paused = game_paused
	if system_menu != null:
		system_menu.visible = game_paused
	if not game_paused and _settings_window != null:
		_settings_window.close_settings()
	_sync_touch_controls_state()

# --- РЕАКЦІЇ НА СТАН ГРАВЦЯ ---
func _on_health_changed(new_health: float) -> void:
	_wake_adaptive_hud()
	if health_bar != null:
		var max_hp_now: float = health_bar.max_value
		if player_node != null and is_instance_valid(player_node) and player_node.stats != null:
			max_hp_now = player_node.stats.get_stat("max_health")
			health_bar.max_value = max_hp_now
		health_bar.value = new_health
		_update_hp_label(new_health, max_hp_now)
	if _character_window != null and windows != null and windows.visible and player_node != null:
		_character_window.refresh_from_player(player_node)

func _on_mana_changed(new_mana: float, max_mp: float) -> void:
	if mana_bar != null:
		mana_bar.max_value = maxf(1.0, max_mp)
		mana_bar.value = clampf(new_mana, 0.0, mana_bar.max_value)
		_update_mp_label(new_mana, max_mp)

func _on_inventory_or_equipment_changed() -> void:
	_refresh_all_ui()

func _on_player_meta_changed(_value: int) -> void:
	_refresh_all_ui()

func _on_experience_changed(_cur_xp: int, _next_xp: int) -> void:
	_wake_adaptive_hud()
	_refresh_hud_info()
	if _character_window != null and windows != null and windows.visible and player_node != null:
		_character_window.refresh_from_player(player_node)

func _on_stats_changed() -> void:
	if _character_window != null and windows != null and windows.visible and player_node != null:
		_character_window.refresh_from_player(player_node)

func _on_player_died() -> void:
	selected_slot_index = -1
	close_npc_windows()
	if _codex_window != null and _codex_window.visible:
		_codex_window.close_codex()
	if _item_action_card != null:
		_item_action_card.close_card()
	if _settings_window != null:
		_settings_window.close_settings()
	if _side_menu_drawer != null and _side_menu_drawer.is_menu_open():
		_side_menu_drawer.close_menu(true)
	if windows != null:
		windows.hide()
	if system_menu != null:
		system_menu.hide()
	if death_screen != null:
		death_screen.show()
	_sync_touch_controls_state()

## Перемикання виїзного бокового меню (без паузи світу)
func toggle_side_menu() -> void:
	if _side_menu_drawer == null:
		return
	if _side_menu_drawer.is_menu_open():
		_side_menu_drawer.close_menu()
		_sync_touch_controls_state()
		return

	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.hud_hidden:
		settings.toggle_hud_hidden()
	if windows != null and windows.visible:
		toggle_inventory()
	if _codex_window != null and _codex_window.visible:
		_codex_window.close_codex()
	if _is_any_npc_window_open():
		close_npc_windows()

	_side_menu_drawer.open_menu(player_node)
	_sync_touch_controls_state()

func _on_side_menu_inventory_requested() -> void:
	if _side_menu_drawer != null:
		_side_menu_drawer.close_menu(true)
	if windows != null and not windows.visible:
		toggle_inventory()

func _on_side_menu_character_requested() -> void:
	if _side_menu_drawer != null:
		_side_menu_drawer.close_menu(true)
	_apply_character_panel_state(true)
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and not settings.show_character_panel:
		settings.show_character_panel = true
		settings.save_settings()
	if windows != null and not windows.visible:
		toggle_inventory()

func _on_side_menu_codex_requested() -> void:
	if _side_menu_drawer != null:
		_side_menu_drawer.close_menu(true)
	toggle_codex()

func _on_side_menu_coming_soon_requested(feature_title_key: String) -> void:
	if _side_menu_drawer != null:
		_side_menu_drawer.close_menu(true)
	_show_coming_soon_toast(feature_title_key)

func _on_side_menu_settings_requested() -> void:
	if _side_menu_drawer != null:
		_side_menu_drawer.close_menu(true)
	_on_settings_pressed()

func _on_side_menu_save_requested() -> void:
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		if save_mgr.save_game(save_mgr.active_slot) and _side_menu_drawer != null:
			_side_menu_drawer.show_save_feedback()

# --- ОБРОБНИКИ КНОПОК ---
func _on_menu_button_pressed() -> void:
	if player_node == null or not is_instance_valid(player_node) or player_node.is_dead:
		return
	if use_side_menu and _side_menu_drawer != null:
		toggle_side_menu()
		return
	# Закриваємо поверхневі вікна, щоб класичне меню паузи відкривалось чисто поверх гри
	if _codex_window != null and _codex_window.visible:
		_codex_window.close_codex()
	if _is_any_npc_window_open():
		close_npc_windows()
	toggle_pause()

func _on_settings_pressed() -> void:
	if _settings_window != null:
		_settings_window.open_settings()
	_sync_touch_controls_state()

func _on_respawn_pressed() -> void:
	if death_screen != null:
		death_screen.hide()
	if player_node != null and is_instance_valid(player_node):
		player_node.respawn()
	_sync_touch_controls_state()

func _on_quit_pressed() -> void:
	if _confirm_dialog != null:
		_confirm_dialog.open_confirm(
			LocalizationManager.t("MENU_QUIT_TO_MAIN_TITLE"),
			LocalizationManager.t("MENU_QUIT_TO_MAIN_BODY"),
			LocalizationManager.t("MENU_QUIT_TO_MAIN_BTN"),
			_execute_quit_to_menu,
			LocalizationManager.t("UI_CANCEL"),
			false
		)
		return
	_execute_quit_to_menu()

func _execute_quit_to_menu() -> void:
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave(true)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://ui/MainMenu.tscn")

func _on_exit_game_pressed() -> void:
	if _confirm_dialog != null:
		_confirm_dialog.open_confirm(
			LocalizationManager.t("MENU_EXIT_TITLE"),
			LocalizationManager.t("MENU_EXIT_DESKTOP_BODY"),
			LocalizationManager.t("MENU_EXIT_DESKTOP_BTN"),
			_execute_exit_game,
			LocalizationManager.t("UI_CANCEL"),
			true
		)
		return
	_execute_exit_game()

func _execute_exit_game() -> void:
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.request_autosave(true)
	get_tree().paused = false
	get_tree().quit()
