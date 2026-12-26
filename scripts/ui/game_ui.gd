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
@onready var hud_loot_feed: VBoxContainer = get_node_or_null("GameplayHUD/HUDLootFeed") as VBoxContainer
@onready var hud_hotbar: HotbarPanel = get_node_or_null("HUDHotbar") as HotbarPanel
@onready var hud_icon_bar: Control = get_node_or_null("GameplayHUD/HUDIconBar") as Control
@onready var target_unit_frame: Control = get_node_or_null("GameplayHUD/TargetUnitFrame") as Control
@onready var target_level_label: Label = get_node_or_null("GameplayHUD/TargetUnitFrame/TargetHeaderRow/TargetLevelLabel") as Label
@onready var target_name_label: Label = get_node_or_null("GameplayHUD/TargetUnitFrame/TargetHeaderRow/TargetNameLabel") as Label
@onready var target_health_bar: Range = get_node_or_null("GameplayHUD/TargetUnitFrame/TargetBarContainer/TargetBarTrough/TargetHealthBar") as Range
@onready var target_hp_label: Label = get_node_or_null("GameplayHUD/TargetUnitFrame/TargetBarContainer/TargetHPLabel") as Label
@onready var btn_target_close: BaseButton = get_node_or_null("GameplayHUD/TargetUnitFrame/BtnTargetClose") as BaseButton
@onready var btn_target_drop_info: BaseButton = get_node_or_null("GameplayHUD/TargetUnitFrame/BtnTargetDropInfo") as BaseButton
@onready var target_drop_panel: PanelContainer = get_node_or_null("GameplayHUD/TargetUnitFrame/TargetDropPanel") as PanelContainer
@onready var target_drop_title: Label = get_node_or_null("GameplayHUD/TargetUnitFrame/TargetDropPanel/DropVBox/DropHeaderRow/DropTitleLabel") as Label
@onready var btn_target_drop_close: BaseButton = get_node_or_null("GameplayHUD/TargetUnitFrame/TargetDropPanel/DropCornerCloseLayer/BtnDropClose") as BaseButton
@onready var target_drop_scroll: ScrollContainer = get_node_or_null("GameplayHUD/TargetUnitFrame/TargetDropPanel/DropVBox/DropScroll") as ScrollContainer
@onready var target_drop_list: VBoxContainer = get_node_or_null("GameplayHUD/TargetUnitFrame/TargetDropPanel/DropVBox/DropScroll/DropListVBox") as VBoxContainer
@onready var death_title_label: Label = get_node_or_null("DeathScreen/VBoxContainer/DeathTitle") as Label
@onready var btn_respawn: BaseButton = get_node_or_null("DeathScreen/VBoxContainer/RespawnButton") as BaseButton
@onready var btn_inventory_open: BaseButton = get_node_or_null("GameplayHUD/HUDIconBar/BtnInventoryOpen") as BaseButton
@onready var btn_codex_open: BaseButton = get_node_or_null("GameplayHUD/HUDIconBar/BtnCodexOpen") as BaseButton
@onready var btn_menu_open: BaseButton = get_node_or_null("GameplayHUD/HUDIconBar/BtnMenuOpen") as BaseButton
@onready var _btn_daily_open: Button = get_node_or_null("GameplayHUD/HUDIconBar/BtnDailyOpen") as Button
@onready var _btn_skills_open: Button = get_node_or_null("GameplayHUD/HUDIconBar/BtnSkillsOpen") as Button
@onready var _btn_quests_open: Button = get_node_or_null("GameplayHUD/HUDIconBar/BtnQuestsOpen") as Button

# --- МЕНЮ ПАУЗИ ---
@onready var pause_menu: Control = $SystemMenu/PauseMenu as Control
@onready var pause_title_label: Label = get_node_or_null("SystemMenu/PauseMenu/VBoxContainer/PauseTitle") as Label
@onready var btn_resume: BaseButton = $SystemMenu/PauseMenu/VBoxContainer/BtnResume as BaseButton
@onready var btn_settings: BaseButton = $SystemMenu/PauseMenu/VBoxContainer/BtnSettings as BaseButton
@onready var btn_quit: BaseButton = $SystemMenu/PauseMenu/VBoxContainer/BtnQuit as BaseButton
@onready var btn_exit_game: BaseButton = get_node_or_null("SystemMenu/PauseMenu/VBoxContainer/BtnExitGame") as BaseButton

## Використовувати виїзне бокове меню праворуч (без паузи). Вимкни, щоб повернути старе центральне меню паузи.
@export var use_side_menu: bool = true

@export_group("Розташування вікон інвентарю")
## Відступ вікна Інвентарю від правого краю екрана (у пікселях базового полотна 1920x1080)
@export var inventory_right_margin: float = 6.0:
	set(value):
		inventory_right_margin = value
		_apply_inventory_dock_layout()
## Відступ між сусідніми вікнами (Порівняння ↔ Картка предмета ↔ Гравець ↔ Інвентар).
## Невелике від'ємне значення (-6) компенсує прозорий рваний край текстури panel_ink.png.
@export var inventory_window_gap: int = -6:
	set(value):
		inventory_window_gap = value
		_apply_inventory_dock_layout()

var player_node: Player = null
var game_paused: bool = false
var selected_slot_index: int = -1
var _fps_timer: float = 0.0
var _adaptive_hud_idle_timer: float = 0.0
var _adaptive_hud_dimmed: bool = false
var _adaptive_hud_tween: Tween = null
const ADAPTIVE_HUD_IDLE_DELAY: float = 5.0
const ADAPTIVE_HUD_DIM_ALPHA: float = 0.24

# Програмні модулі інтерфейсу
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
var _quest_window: QuestWindow = null
var _achievement_window: AchievementWindow = null
var _daily_rewards_window: DailyRewardsWindow = null
var _skills_window: SkillsWindow = null
var _daily_badge_dot: Panel = null
var _buff_bar_timer: float = 0.0
var _ach_banner_panel: PanelContainer = null
var _ach_banner_header: Label = null
var _ach_banner_title: Label = null
var _ach_banner_reward: Label = null
var _ach_banner_queue: Array[AchievementData] = []
var _ach_banner_playing: bool = false
var _ach_banner_tween: Tween = null
var _level_up_banner: LevelUpBanner = null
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
var _autosave_icon: TextureRect = null
var _autosave_tween: Tween = null
var _target_enemy: Enemy = null
var _target_fade_tween: Tween = null
var _target_dist_timer: float = 0.0
const TARGET_MAX_DISTANCE: float = 1800.0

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
	for hud_btn: BaseButton in [btn_inventory_open, btn_codex_open, btn_menu_open, _btn_daily_open, _btn_skills_open, _btn_quests_open, btn_target_close, btn_target_drop_info, btn_target_drop_close]:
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
	if _btn_daily_open != null:
		_btn_daily_open.pressed.connect(toggle_daily_rewards)
		_setup_daily_badge_dot()
	if _btn_skills_open != null:
		_btn_skills_open.pressed.connect(toggle_skills)
	if _btn_quests_open != null:
		_btn_quests_open.pressed.connect(toggle_quests)
	if btn_target_close != null:
		btn_target_close.pressed.connect(func() -> void: set_target_enemy(null))
	if btn_target_drop_info != null:
		btn_target_drop_info.pressed.connect(_on_toggle_target_drop_panel)
	if btn_target_drop_close != null:
		btn_target_drop_close.pressed.connect(_close_target_drop_panel)
	if target_drop_panel != null:
		target_drop_panel.hide()

	# 4. Створюємо адаптивні вікна персонажа, інвентарю, сенсорних кнопок та налаштувань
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

	# 6. Прив'язуємо гравця (WorldManager викликає bind_player синхронно до першого кадру; deferred — резерв для тестових сцен)
	call_deferred("_auto_bind_player_fallback")

func _auto_bind_player_fallback() -> void:
	if player_node != null and is_instance_valid(player_node):
		return
	var found_player: Node = get_tree().get_first_node_in_group("Player")
	if found_player is Player:
		bind_player(found_player as Player)

## Синхронна прив'язка HUD до гравця без однокадрового миготіння дефолтних значень
func bind_player(target_player: Player) -> void:
	if target_player == null or not is_instance_valid(target_player):
		return
	if player_node == target_player:
		_refresh_all_ui()
		return
	player_node = target_player

	if not player_node.health_changed.is_connected(_on_health_changed):
		player_node.health_changed.connect(_on_health_changed)
	if not player_node.mana_changed.is_connected(_on_mana_changed):
		player_node.mana_changed.connect(_on_mana_changed)
	if not player_node.player_died.is_connected(_on_player_died):
		player_node.player_died.connect(_on_player_died)
	if not player_node.inventory_updated.is_connected(_on_inventory_or_equipment_changed):
		player_node.inventory_updated.connect(_on_inventory_or_equipment_changed)
	if not player_node.equipment_changed.is_connected(_on_inventory_or_equipment_changed):
		player_node.equipment_changed.connect(_on_inventory_or_equipment_changed)
	if not player_node.gold_changed.is_connected(_on_player_meta_changed):
		player_node.gold_changed.connect(_on_player_meta_changed)
	if not player_node.premium_currency_changed.is_connected(_on_player_meta_changed):
		player_node.premium_currency_changed.connect(_on_player_meta_changed)
	if not player_node.level_changed.is_connected(_on_player_meta_changed):
		player_node.level_changed.connect(_on_player_meta_changed)
	if not player_node.level_up_celebration.is_connected(_on_player_level_up_celebration):
		player_node.level_up_celebration.connect(_on_player_level_up_celebration)
	if not player_node.experience_changed.is_connected(_on_experience_changed):
		player_node.experience_changed.connect(_on_experience_changed)

	if player_node.stats != null and not player_node.stats.stats_recalculated.is_connected(_on_stats_changed):
		player_node.stats.stats_recalculated.connect(_on_stats_changed)
	if player_node.experience != null and not player_node.experience.stat_points_changed.is_connected(_on_player_meta_changed):
		player_node.experience.stat_points_changed.connect(_on_player_meta_changed)
	if player_node.codex != null and not player_node.codex.codex_updated.is_connected(_on_inventory_or_equipment_changed):
		player_node.codex.codex_updated.connect(_on_inventory_or_equipment_changed)
	if player_node.quests != null and not player_node.quests.quests_updated.is_connected(_on_quests_updated):
		player_node.quests.quests_updated.connect(_on_quests_updated)
	if player_node.achievements != null:
		if not player_node.achievements.achievement_unlocked.is_connected(_on_achievement_unlocked):
			player_node.achievements.achievement_unlocked.connect(_on_achievement_unlocked)
		if not player_node.achievements.stats_updated.is_connected(_on_achievements_stats_updated):
			player_node.achievements.stats_updated.connect(_on_achievements_stats_updated)
	if player_node.daily_rewards != null and not player_node.daily_rewards.daily_state_changed.is_connected(_on_daily_state_changed):
		player_node.daily_rewards.daily_state_changed.connect(_on_daily_state_changed)
	if player_node.skills != null:
		if not player_node.skills.skills_updated.is_connected(_on_skills_updated):
			player_node.skills.skills_updated.connect(_on_skills_updated)
		if not player_node.skills.buffs_updated.is_connected(_refresh_hud_buff_bar):
			player_node.skills.buffs_updated.connect(_refresh_hud_buff_bar)
	if player_node.buffs != null and not player_node.buffs.buffs_updated.is_connected(_refresh_hud_buff_bar):
		player_node.buffs.buffs_updated.connect(_refresh_hud_buff_bar)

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

	if hud_hotbar != null:
		hud_hotbar.bind_player(player_node)

	_refresh_all_npc_quest_markers()
	_refresh_all_ui()

func _process(delta: float) -> void:
	if _fps_label != null and _fps_label.visible:
		_fps_timer += delta
		if _fps_timer >= 0.3:
			_fps_timer = 0.0
			_fps_label.text = "FPS: %d" % Engine.get_frames_per_second()

	_update_adaptive_hud(delta)
	_update_target_tracking(delta)

	var has_any_buff: bool = (
		player_node != null
		and is_instance_valid(player_node)
		and ((player_node.skills != null and player_node.skills.has_active_buffs()) or (player_node.buffs != null and player_node.buffs.has_active_buffs()))
	)
	if has_any_buff:
		_buff_bar_timer += delta
		if _buff_bar_timer >= 0.25:
			_buff_bar_timer = 0.0
			_refresh_hud_buff_bar()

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
		or (_quest_window != null and _quest_window.visible)
		or (_achievement_window != null and _achievement_window.visible)
		or (_daily_rewards_window != null and _daily_rewards_window.visible)
		or (_skills_window != null and _skills_window.visible)
		or (_side_menu_drawer != null and _side_menu_drawer.is_menu_open())
		or (_settings_window != null and _settings_window.visible)
		or _is_any_npc_window_open()
		or get_viewport().gui_get_hovered_control() != null
	)
	var player_busy: bool = (
		(player_node != null
		and is_instance_valid(player_node)
		and (player_node.is_attacking or player_node.is_dead))
		or (_target_enemy != null and is_instance_valid(_target_enemy))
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
	_adaptive_hud_tween.set_parallel(true)
	_adaptive_hud_tween.tween_property(gameplay_hud, "modulate:a", target_a, dur)
	if hud_hotbar != null:
		_adaptive_hud_tween.tween_property(hud_hotbar, "modulate:a", target_a, dur)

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

## Спливаюче повідомлення піднятого луту без рамки з іконкою й кількістю (3 сек, попередні плавно згасають)
func show_loot_pickup_toast(item: ItemData, quantity: int = 1) -> void:
	if hud_loot_feed == null or item == null:
		return
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.hud_hidden:
		return

	# Плавно приглушуємо попередні повідомлення та гасимо зайві, щоб фід завжди був чистим і компактним
	_dim_previous_feed_pills()

	var pill: PanelContainer = PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

	var empty_st: StyleBoxEmpty = StyleBoxEmpty.new()
	empty_st.content_margin_left = 2.0
	empty_st.content_margin_top = 2.0
	empty_st.content_margin_right = 4.0
	empty_st.content_margin_bottom = 2.0
	pill.add_theme_stylebox_override("panel", empty_st)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(row)

	# 1. Іконка піднятого предмета у своїй клітинці рідкісності (24x24)
	var slot_bg: TextureRect = TextureRect.new()
	slot_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	slot_bg.stretch_mode = TextureRect.STRETCH_SCALE
	slot_bg.custom_minimum_size = Vector2(24.0, 24.0)
	slot_bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_bg.texture = ItemData.get_rarity_slot_texture(item.rarity)
	row.add_child(slot_bg)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.texture = item.get_icon()
	slot_bg.add_child(icon_rect)

	# 2. Назва предмета (у кольорі рідкісності з чіткою темною обводкою)
	var item_title: String = (item as EquipmentData).get_display_name() if item is EquipmentData else item.get_localized_name()
	var name_lbl: Label = Label.new()
	name_lbl.text = "+ " + item_title
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.add_theme_font_size_override("font_size", 15)
	name_lbl.add_theme_color_override("font_color", ItemData.get_rarity_text_color(item.rarity))
	name_lbl.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
	name_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.78))
	name_lbl.add_theme_constant_override("outline_size", 4)
	name_lbl.add_theme_constant_override("shadow_offset_y", 1)
	row.add_child(name_lbl)

	# 3. Кількість піднятого
	var qty_lbl: Label = Label.new()
	qty_lbl.text = "×%d" % maxi(1, quantity)
	qty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	qty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qty_lbl.add_theme_font_size_override("font_size", 15)
	qty_lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	qty_lbl.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
	qty_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.78))
	qty_lbl.add_theme_constant_override("outline_size", 4)
	qty_lbl.add_theme_constant_override("shadow_offset_y", 1)
	row.add_child(qty_lbl)

	pill.modulate.a = 0.0
	hud_loot_feed.add_child(pill)
	UIPalette.apply_current_text_scale(pill)
	_wake_adaptive_hud()

	var life_tw: Tween = pill.create_tween()
	life_tw.tween_property(pill, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	life_tw.tween_interval(3.0)
	life_tw.tween_callback(func() -> void:
		if is_instance_valid(pill):
			pill.set_meta("fading_out", true)
	)
	life_tw.tween_property(pill, "modulate:a", 0.0, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	life_tw.tween_callback(pill.queue_free)

## Плавно приглушує попередні повідомлення фіду та гасить зайві (фід лишається чистим і компактним)
func _dim_previous_feed_pills() -> void:
	if hud_loot_feed == null:
		return
	var existing_pills: Array[Node] = hud_loot_feed.get_children()
	for i: int in range(existing_pills.size()):
		var prev_node: Control = existing_pills[i] as Control
		if prev_node == null or prev_node.get_meta("fading_out", false):
			continue
		var age_rank: int = existing_pills.size() - i
		if age_rank >= 3:
			prev_node.set_meta("fading_out", true)
			var fast_tw: Tween = prev_node.create_tween()
			fast_tw.tween_property(prev_node, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			fast_tw.tween_callback(prev_node.queue_free)
		else:
			var dim_tw: Tween = prev_node.create_tween()
			dim_tw.tween_property(prev_node, "modulate:a", 0.65 if age_rank == 1 else 0.40, 0.18)

## Спливаюче повідомлення «Сумка повна» у тому самому безрамковому фіді (червоний текст, 3 сек, без дублікатів)
func show_inventory_full_notice() -> void:
	if hud_loot_feed == null:
		return
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.hud_hidden:
		return

	# Не плодимо дублікати: попереднє повідомлення про повну сумку прибираємо одразу
	for old_node: Node in hud_loot_feed.get_children():
		if old_node.get_meta("inventory_full_notice", false):
			hud_loot_feed.remove_child(old_node)
			old_node.queue_free()
	_dim_previous_feed_pills()

	var pill: PanelContainer = PanelContainer.new()
	pill.set_meta("inventory_full_notice", true)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var empty_st: StyleBoxEmpty = StyleBoxEmpty.new()
	empty_st.content_margin_left = 2.0
	empty_st.content_margin_top = 2.0
	empty_st.content_margin_right = 4.0
	empty_st.content_margin_bottom = 2.0
	pill.add_theme_stylebox_override("panel", empty_st)

	var notice_lbl: Label = Label.new()
	notice_lbl.text = LocalizationManager.t("INV_FULL_NOTICE")
	notice_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notice_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_lbl.add_theme_font_size_override("font_size", 15)
	notice_lbl.add_theme_color_override("font_color", UIPalette.STAT_NEGATIVE)
	notice_lbl.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
	notice_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.78))
	notice_lbl.add_theme_constant_override("outline_size", 4)
	notice_lbl.add_theme_constant_override("shadow_offset_y", 1)
	pill.add_child(notice_lbl)

	pill.modulate.a = 0.0
	hud_loot_feed.add_child(pill)
	UIPalette.apply_current_text_scale(pill)
	_wake_adaptive_hud()

	var life_tw: Tween = pill.create_tween()
	life_tw.tween_property(pill, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	life_tw.tween_interval(3.0)
	life_tw.tween_callback(func() -> void:
		if is_instance_valid(pill):
			pill.set_meta("fading_out", true)
	)
	life_tw.tween_property(pill, "modulate:a", 0.0, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	life_tw.tween_callback(pill.queue_free)

## Прив'язка всіх вікон зі сцени game_ui.tscn (із резервним створенням через .tscn, якщо вузол відсутній)
func _setup_dynamic_ui_panels() -> void:
	if windows != null:
		_world_drop_zone = windows.get_node_or_null("WorldDropZone") as WorldDropZone
		if _world_drop_zone == null:
			_world_drop_zone = WorldDropZone.new()
			windows.add_child(_world_drop_zone)
		if not _world_drop_zone.item_dropped_outside.is_connected(_on_drop_requested):
			_world_drop_zone.item_dropped_outside.connect(_on_drop_requested)

		_inventory_dock = windows.get_node_or_null("InventoryDock") as HBoxContainer
		if _inventory_dock == null:
			_inventory_dock = HBoxContainer.new()
			_inventory_dock.name = "InventoryDock"
			_inventory_dock.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
			_inventory_dock.anchor_left = 1.0
			_inventory_dock.anchor_right = 1.0
			_inventory_dock.anchor_top = 0.5
			_inventory_dock.anchor_bottom = 0.5
			_inventory_dock.offset_top = -360.0
			_inventory_dock.offset_bottom = 340.0
			_inventory_dock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			_inventory_dock.alignment = BoxContainer.ALIGNMENT_END
			_inventory_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
			windows.add_child(_inventory_dock)

		_item_action_card = _inventory_dock.get_node_or_null("ItemActionCard") as ItemActionCard
		if _item_action_card == null:
			_item_action_card = ItemActionCard.instantiate_scene()
			_inventory_dock.add_child(_item_action_card)
		_item_action_card.equip_requested.connect(_on_equip_requested)
		_item_action_card.use_requested.connect(_on_use_requested)
		_item_action_card.hotbar_assign_requested.connect(_on_hotbar_assign_requested)
		_item_action_card.drop_requested.connect(_on_drop_requested)
		_item_action_card.card_closed.connect(_on_item_card_closed)

		_character_window = _inventory_dock.get_node_or_null("CharacterWindow") as CharacterWindow
		if _character_window == null:
			_character_window = CharacterWindow.instantiate_scene()
			_inventory_dock.add_child(_character_window)
		_character_window.unequip_requested.connect(_on_unequip_requested)
		_character_window.equip_drop_requested.connect(_on_equip_drop_requested)
		_character_window.allocate_stat_requested.connect(_on_allocate_stat_requested)
		_character_window.deallocate_stat_requested.connect(_on_deallocate_stat_requested)

		_inventory_window = _inventory_dock.get_node_or_null("InventoryWindow") as InventoryWindow
		if _inventory_window == null:
			_inventory_window = InventoryWindow.instantiate_scene()
			_inventory_dock.add_child(_inventory_window)
		_inventory_window.slot_selected.connect(_select_inventory_slot)
		_inventory_window.slot_quick_action_requested.connect(_on_slot_quick_action_requested)
		_inventory_window.item_swap_requested.connect(_on_item_swap_requested)
		_inventory_window.unequip_drop_requested.connect(_on_unequip_requested)
		_inventory_window.sort_requested.connect(_on_sort_requested)
		_inventory_window.toggle_character_panel_requested.connect(_on_toggle_character_panel_requested)
		_inventory_window.delete_items_requested.connect(_on_delete_items_requested)
		_inventory_window.close_requested.connect(toggle_inventory)

		_apply_inventory_dock_layout()

		# Відновлюємо збережений стан лівої панелі Гравця (відкрита / згорнута)
		var init_settings: GameSettings = GameSettings.get_instance()
		var char_open: bool = init_settings.show_character_panel if init_settings != null else true
		_apply_character_panel_state(char_open)

	if gameplay_hud != null:
		_fps_label = gameplay_hud.get_node_or_null("HUDFpsLabel") as Label
		if _fps_label == null:
			_fps_label = Label.new()
			_fps_label.name = "HUDFpsLabel"
			_fps_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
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

		_hud_xp_percent_label = gameplay_hud.get_node_or_null("HUDExpPercentLabel") as Label
		if _hud_xp_percent_label == null:
			_hud_xp_percent_label = Label.new()
			_hud_xp_percent_label.name = "HUDExpPercentLabel"
			_hud_xp_percent_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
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
			_hud_xp_percent_label.text = "EXP 0.00%"
			gameplay_hud.add_child(_hud_xp_percent_label)

		_autosave_icon = gameplay_hud.get_node_or_null("HUDAutosaveIcon") as TextureRect
		if _autosave_icon == null:
			_autosave_icon = TextureRect.new()
			_autosave_icon.name = "HUDAutosaveIcon"
			_autosave_icon.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			_autosave_icon.offset_left = -48.0
			_autosave_icon.offset_right = -18.0
			_autosave_icon.offset_top = 48.0
			_autosave_icon.offset_bottom = 78.0
			_autosave_icon.pivot_offset = Vector2(15.0, 15.0)
			_autosave_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_autosave_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_autosave_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			const AUTOSAVE_ICON_PATH: String = "res://ui/sprites/icons/icon_autosave.svg"
			if ResourceLoader.exists(AUTOSAVE_ICON_PATH):
				_autosave_icon.texture = load(AUTOSAVE_ICON_PATH) as Texture2D
			_autosave_icon.hide()
			gameplay_hud.add_child(_autosave_icon)

		_feature_toast_label = gameplay_hud.get_node_or_null("HUDFeatureToast") as Label
		if _feature_toast_label == null:
			_feature_toast_label = Label.new()
			_feature_toast_label.name = "HUDFeatureToast"
			_feature_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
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

	_dialogue_window = get_node_or_null("NpcDialogueWindow") as NpcDialogueWindow
	if _dialogue_window == null:
		_dialogue_window = NpcDialogueWindow.instantiate_scene()
		add_child(_dialogue_window)
	_dialogue_window.trade_requested.connect(_on_npc_trade_requested)
	_dialogue_window.workshop_requested.connect(_on_npc_workshop_requested)
	_dialogue_window.closed.connect(_on_npc_dialogue_closed)
	_dialogue_window.quests_changed.connect(_on_quests_updated)

	_shop_window = get_node_or_null("ShopWindow") as ShopWindow
	if _shop_window == null:
		_shop_window = ShopWindow.instantiate_scene()
		add_child(_shop_window)
	_shop_window.closed.connect(_on_npc_shop_closed)

	_blacksmith_window = get_node_or_null("BlacksmithWindow") as BlacksmithWindow
	if _blacksmith_window == null:
		_blacksmith_window = BlacksmithWindow.instantiate_scene()
		add_child(_blacksmith_window)
	_blacksmith_window.closed.connect(_on_npc_shop_closed)

	_codex_window = get_node_or_null("CodexWindow") as CodexWindow
	if _codex_window == null:
		_codex_window = CodexWindow.instantiate_scene()
		add_child(_codex_window)
	_codex_window.closed.connect(_on_codex_closed)

	_quest_window = get_node_or_null("QuestWindow") as QuestWindow
	if _quest_window == null:
		_quest_window = QuestWindow.instantiate_scene()
		add_child(_quest_window)
	_quest_window.closed.connect(_on_quests_closed)

	_achievement_window = get_node_or_null("AchievementWindow") as AchievementWindow
	if _achievement_window == null:
		_achievement_window = AchievementWindow.instantiate_scene()
		add_child(_achievement_window)
	_achievement_window.closed.connect(_on_achievements_closed)

	_daily_rewards_window = get_node_or_null("DailyRewardsWindow") as DailyRewardsWindow
	if _daily_rewards_window == null:
		_daily_rewards_window = DailyRewardsWindow.instantiate_scene()
		add_child(_daily_rewards_window)
	_daily_rewards_window.closed.connect(_on_daily_rewards_closed)

	_skills_window = get_node_or_null("SkillsWindow") as SkillsWindow
	if _skills_window == null:
		_skills_window = SkillsWindow.instantiate_scene()
		add_child(_skills_window)
		# Тримаємо HUDHotbar поверх SkillsWindow, щоб іконки скілів вільно перетягувалися на панель 1–6
		if hud_hotbar != null and hud_hotbar.get_parent() == self:
			move_child(_skills_window, hud_hotbar.get_index())
	_skills_window.closed.connect(_on_skills_closed)

	_build_achievement_banner()

	if gameplay_hud != null:
		_level_up_banner = gameplay_hud.get_node_or_null("LevelUpBanner") as LevelUpBanner
		if _level_up_banner == null:
			_level_up_banner = LevelUpBanner.instantiate_scene()
			gameplay_hud.add_child(_level_up_banner)

	_side_menu_drawer = get_node_or_null("SideMenuDrawer") as SideMenuDrawer
	if _side_menu_drawer == null:
		_side_menu_drawer = SideMenuDrawer.instantiate_scene()
		add_child(_side_menu_drawer)
	_side_menu_drawer.inventory_requested.connect(_on_side_menu_inventory_requested)
	_side_menu_drawer.character_requested.connect(_on_side_menu_character_requested)
	_side_menu_drawer.codex_requested.connect(_on_side_menu_codex_requested)
	_side_menu_drawer.pet_requested.connect(_on_side_menu_pet_requested)
	_side_menu_drawer.achievements_requested.connect(_on_side_menu_achievements_requested)
	_side_menu_drawer.daily_requested.connect(_on_side_menu_daily_requested)
	_side_menu_drawer.skills_requested.connect(_on_side_menu_skills_requested)
	_side_menu_drawer.coming_soon_requested.connect(_on_side_menu_coming_soon_requested)
	_side_menu_drawer.settings_requested.connect(_on_side_menu_settings_requested)
	_side_menu_drawer.main_menu_requested.connect(_on_quit_pressed)
	_side_menu_drawer.exit_game_requested.connect(_on_exit_game_pressed)
	_side_menu_drawer.closed.connect(_sync_touch_controls_state)

	_settings_window = get_node_or_null("SettingsWindow") as SettingsWindow
	if _settings_window == null:
		_settings_window = SettingsWindow.instantiate_scene()
		add_child(_settings_window)

	_confirm_dialog = get_node_or_null("ConfirmDialog") as ConfirmDialog
	if _confirm_dialog == null:
		_confirm_dialog = ConfirmDialog.instantiate_scene()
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
	UIPalette.style_window_title(_delete_confirm_title, UIPalette.STAT_NEGATIVE)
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
	btn.add_theme_font_size_override("font_size", 15)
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
	if hud_hotbar != null:
		hud_hotbar.visible = not hide_all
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

	# Фіксовані компактні цифри всередині 16 px смужок HP/MP і ромба рівня лишаємо в точних межах фрейму
	if hp_label != null:
		hp_label.set_meta("ignore_text_scale", true)
	if mp_label != null:
		mp_label.set_meta("ignore_text_scale", true)
	if level_badge_label != null:
		level_badge_label.set_meta("ignore_text_scale", true)
	if target_hp_label != null:
		target_hp_label.set_meta("ignore_text_scale", true)
	if target_unit_frame != null:
		target_unit_frame.visible = (not hide_all and _target_enemy != null and is_instance_valid(_target_enemy) and not _target_enemy.is_dead)
	UIPalette.apply_current_text_scale(self)

	_sync_touch_controls_state()

func _on_hud_hidden_changed(_is_hidden: bool) -> void:
	_apply_ui_settings()

func _on_time_updated(_hour: float, _day: int) -> void:
	if _side_menu_drawer != null and _side_menu_drawer.is_menu_open():
		_side_menu_drawer.refresh_clock()

func _on_game_saved(_slot: int, success: bool) -> void:
	if not success or _autosave_icon == null:
		return
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.hud_hidden:
		return
	if _autosave_tween != null and _autosave_tween.is_valid():
		_autosave_tween.kill()
	_autosave_icon.pivot_offset = _autosave_icon.size * 0.5
	_autosave_icon.rotation = 0.0
	_autosave_icon.modulate.a = 0.0
	_autosave_icon.show()
	_autosave_tween = create_tween()
	_autosave_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_autosave_tween.set_parallel(true)
	_autosave_tween.tween_property(_autosave_icon, "modulate:a", 0.92, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_autosave_tween.tween_property(_autosave_icon, "rotation", TAU, 1.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_autosave_tween.chain().tween_property(_autosave_icon, "modulate:a", 0.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_autosave_tween.chain().tween_callback(_autosave_icon.hide)

func _exit_tree() -> void:
	_disconnect_target_signals()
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
	if btn_target_close != null:
		btn_target_close.tooltip_text = LocalizationManager.t("UI_CLOSE", "Закрити")
	if btn_target_drop_info != null:
		btn_target_drop_info.tooltip_text = LocalizationManager.t("HUD_TIP_DROP_LIST", "Дроп-лист")
	if target_drop_title != null:
		target_drop_title.text = LocalizationManager.t("TARGET_DROP_TITLE", "ДРОП-ЛИСТ")
	if btn_target_drop_close != null:
		btn_target_drop_close.tooltip_text = LocalizationManager.t("UI_CLOSE", "Закрити")
	_refresh_target_header()
	if target_drop_panel != null and target_drop_panel.visible:
		_populate_target_drop_list()

# --- ТАРГЕТ-БАР ВОРОГА ---
## Встановлює або знімає поточного ворога для відображення в верхньому центральному таргет-барі
func set_target_enemy(enemy: Enemy) -> void:
	if _target_fade_tween != null and _target_fade_tween.is_valid():
		_target_fade_tween.kill()
		_target_fade_tween = null

	if enemy == null or not is_instance_valid(enemy) or enemy.is_dead:
		_close_target_drop_panel()
		_disconnect_target_signals()
		_target_enemy = null
		if target_unit_frame != null:
			target_unit_frame.hide()
		return

	if _target_enemy != enemy:
		_disconnect_target_signals()
		_target_enemy = enemy
		if _target_enemy.health != null:
			if not _target_enemy.health.health_changed.is_connected(_on_target_health_changed):
				_target_enemy.health.health_changed.connect(_on_target_health_changed)
			if not _target_enemy.health.died.is_connected(_on_target_enemy_died):
				_target_enemy.health.died.connect(_on_target_enemy_died)
		if not _target_enemy.tree_exiting.is_connected(_on_target_enemy_exiting):
			_target_enemy.tree_exiting.connect(_on_target_enemy_exiting)

	_target_dist_timer = 0.0
	_refresh_target_header()
	var max_hp: float = _target_enemy.stats.get_stat("max_health") if _target_enemy.stats != null else 100.0
	var cur_hp: float = _target_enemy.health.current_health if _target_enemy.health != null else max_hp
	_update_target_hp_visuals(cur_hp, max_hp)

	var settings: GameSettings = GameSettings.get_instance()
	var hide_all: bool = settings != null and settings.hud_hidden
	if target_unit_frame != null:
		target_unit_frame.modulate.a = 1.0
		target_unit_frame.visible = not hide_all
	if target_drop_panel != null and target_drop_panel.visible:
		_populate_target_drop_list()
	_wake_adaptive_hud()

func _disconnect_target_signals() -> void:
	if _target_enemy == null or not is_instance_valid(_target_enemy):
		return
	if _target_enemy.health != null:
		if _target_enemy.health.health_changed.is_connected(_on_target_health_changed):
			_target_enemy.health.health_changed.disconnect(_on_target_health_changed)
		if _target_enemy.health.died.is_connected(_on_target_enemy_died):
			_target_enemy.health.died.disconnect(_on_target_enemy_died)
	if _target_enemy.tree_exiting.is_connected(_on_target_enemy_exiting):
		_target_enemy.tree_exiting.disconnect(_on_target_enemy_exiting)

func _refresh_target_header() -> void:
	if _target_enemy == null or not is_instance_valid(_target_enemy):
		return
	if target_level_label != null:
		var lv_str: String = LocalizationManager.tf("HUD_LV_SHORT", [_target_enemy.mob_level], "Lv.%d")
		target_level_label.text = ("☠ %s %s" % [LocalizationManager.t("BOSS_TAG"), lv_str]) if _target_enemy.is_boss else lv_str
	if target_name_label != null:
		target_name_label.text = LocalizationManager.mob_name(_target_enemy.monster_id, _target_enemy.mob_raw_name)
		target_name_label.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT if _target_enemy.is_boss else UIPalette.TEXT_PRIMARY)

func _update_target_hp_visuals(current_hp: float, max_hp: float) -> void:
	var safe_max: float = maxf(1.0, max_hp)
	var safe_cur: float = clampf(current_hp, 0.0, safe_max)
	if target_health_bar != null:
		target_health_bar.max_value = safe_max
		target_health_bar.value = safe_cur
	if target_hp_label != null:
		target_hp_label.text = "%s / %s" % [
			InventoryWindow.format_number(maxi(0, int(roundf(safe_cur)))),
			InventoryWindow.format_number(maxi(1, int(roundf(safe_max))))
		]

func _on_target_health_changed(current_hp: float, max_hp: float) -> void:
	_update_target_hp_visuals(current_hp, max_hp)

func _on_target_enemy_died() -> void:
	_close_target_drop_panel()
	var max_hp: float = 100.0
	if _target_enemy != null and is_instance_valid(_target_enemy) and _target_enemy.stats != null:
		max_hp = _target_enemy.stats.get_stat("max_health")
	_update_target_hp_visuals(0.0, max_hp)
	_disconnect_target_signals()
	_target_enemy = null

	if target_unit_frame == null or not target_unit_frame.visible:
		return
	if _target_fade_tween != null and _target_fade_tween.is_valid():
		_target_fade_tween.kill()
	_target_fade_tween = create_tween()
	_target_fade_tween.tween_interval(0.55)
	_target_fade_tween.tween_property(target_unit_frame, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_target_fade_tween.tween_callback(func() -> void:
		if is_instance_valid(target_unit_frame):
			target_unit_frame.hide()
			target_unit_frame.modulate.a = 1.0
	)

func _on_target_enemy_exiting() -> void:
	set_target_enemy(null)

func _update_target_tracking(delta: float) -> void:
	if _target_enemy == null:
		return
	_target_dist_timer += delta
	if _target_dist_timer < 0.25:
		return
	_target_dist_timer = 0.0
	if not is_instance_valid(_target_enemy) or _target_enemy.is_dead or not _target_enemy.visible:
		set_target_enemy(null)
		return
	if player_node != null and is_instance_valid(player_node):
		if absf(_target_enemy.global_position.x - player_node.global_position.x) > TARGET_MAX_DISTANCE:
			set_target_enemy(null)

## Перемикає вікно дроп-листа обраного ворога
func _on_toggle_target_drop_panel() -> void:
	if target_drop_panel == null:
		return
	if target_drop_panel.visible:
		_close_target_drop_panel()
		return
	if _target_enemy == null or not is_instance_valid(_target_enemy) or _target_enemy.is_dead:
		return
	_populate_target_drop_list()
	target_drop_panel.show()
	_wake_adaptive_hud()

func _close_target_drop_panel() -> void:
	if target_drop_panel != null:
		target_drop_panel.hide()

## Наповнює список дропу обраного ворога (іконка в клітинці рідкісності → назва → шанс %)
func _populate_target_drop_list() -> void:
	if target_drop_list == null:
		return
	for child: Node in target_drop_list.get_children():
		target_drop_list.remove_child(child)
		child.queue_free()

	if _target_enemy == null or not is_instance_valid(_target_enemy) or GameDB.monsters == null:
		return

	var mob: MonsterData = GameDB.monsters.get_monster(_target_enemy.monster_id)
	var entries: Array[MonsterDropEntry] = []
	if mob != null:
		for drop_entry: MonsterDropEntry in mob.drops:
			if drop_entry != null and not drop_entry.item_id.is_empty() and drop_entry.chance > 0.0:
				entries.append(drop_entry)

	# Сортуємо від найбільшого шансу до найрідкіснішого (зручно читати як у класичних MMORPG)
	entries.sort_custom(func(a: MonsterDropEntry, b: MonsterDropEntry) -> bool:
		return a.chance > b.chance
	)

	var row_count: int = 0
	for entry: MonsterDropEntry in entries:
		var tmpl: ItemData = GameDB.items.get_template(entry.item_id) if GameDB.items != null else null
		if tmpl == null:
			continue
		target_drop_list.add_child(_create_target_drop_row(tmpl, entry))
		row_count += 1

	if row_count == 0:
		var empty_lbl: Label = Label.new()
		empty_lbl.text = LocalizationManager.t("TARGET_DROP_EMPTY", "З цього ворога нічого не випадає.")
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_lbl.custom_minimum_size = Vector2(0.0, 38.0)
		empty_lbl.add_theme_font_size_override("font_size", 14)
		empty_lbl.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
		target_drop_list.add_child(empty_lbl)

	if target_drop_scroll != null:
		var desired_h: float = 38.0 if row_count == 0 else minf(240.0, float(row_count) * 40.0 - 2.0)
		target_drop_scroll.custom_minimum_size.y = desired_h
	if target_drop_panel != null:
		var saved_pos: Vector2 = target_drop_panel.position
		target_drop_panel.reset_size()
		target_drop_panel.position = saved_pos
		UIPalette.apply_current_text_scale(target_drop_panel)

func _create_target_drop_row(item: ItemData, entry: MonsterDropEntry) -> PanelContainer:
	var row_panel: PanelContainer = PanelContainer.new()
	row_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var row_st: StyleBoxFlat = StyleBoxFlat.new()
	row_st.bg_color = Color(UIPalette.INK_SUBPANEL, 0.78)
	row_st.border_color = Color(UIPalette.BRONZE_MUTED, 0.42)
	row_st.border_width_left = 1
	row_st.border_width_top = 1
	row_st.border_width_right = 1
	row_st.border_width_bottom = 1
	row_st.corner_radius_top_left = 4
	row_st.corner_radius_top_right = 4
	row_st.corner_radius_bottom_right = 4
	row_st.corner_radius_bottom_left = 4
	row_st.content_margin_left = 6.0
	row_st.content_margin_top = 3.0
	row_st.content_margin_right = 10.0
	row_st.content_margin_bottom = 3.0
	row_panel.add_theme_stylebox_override("panel", row_st)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_panel.add_child(hbox)

	# 1. Іконка предмета всередині його клітинки рідкісності (28x28)
	var slot_bg: TextureRect = TextureRect.new()
	slot_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	slot_bg.stretch_mode = TextureRect.STRETCH_SCALE
	slot_bg.custom_minimum_size = Vector2(28.0, 28.0)
	slot_bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_bg.texture = ItemData.get_rarity_slot_texture(item.rarity)
	hbox.add_child(slot_bg)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.texture = item.get_icon()
	slot_bg.add_child(icon_rect)

	# 2. Чиста назва предмета (у кольорі рідкісності)
	var name_lbl: Label = Label.new()
	name_lbl.text = item.get_localized_name()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", ItemData.get_rarity_text_color(item.rarity))
	hbox.add_child(name_lbl)

	# 3. Окрема колонка кількості (1 або 1-5) рівно в стовпчик
	var qty_text: String = str(entry.min_quantity) if entry.min_quantity == entry.max_quantity else "%d-%d" % [entry.min_quantity, entry.max_quantity]
	var qty_lbl: Label = Label.new()
	qty_lbl.text = qty_text
	qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	qty_lbl.custom_minimum_size = Vector2(54.0, 0.0)
	qty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qty_lbl.add_theme_font_size_override("font_size", 14)
	qty_lbl.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	hbox.add_child(qty_lbl)

	# 4. Окрема колонка шансу випадіння (у форматі 100.00%, 25.68%) праворуч
	var chance_lbl: Label = Label.new()
	chance_lbl.text = _format_drop_chance(entry.chance)
	chance_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	chance_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chance_lbl.custom_minimum_size = Vector2(68.0, 0.0)
	chance_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chance_lbl.add_theme_font_size_override("font_size", 14)
	var chance_color: Color = UIPalette.GOLD_BRIGHT if entry.chance >= 0.5 else (UIPalette.GOLD_ANTIQUE if entry.chance >= 0.1 else UIPalette.TEXT_SECONDARY)
	chance_lbl.add_theme_color_override("font_color", chance_color)
	hbox.add_child(chance_lbl)

	return row_panel

func _format_drop_chance(chance: float) -> String:
	var pct: float = clampf(chance * 100.0, 0.0, 100.0)
	return "%.2f%%" % pct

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
	var quests_open: bool = _quest_window != null and _quest_window.visible
	var ach_open: bool = _achievement_window != null and _achievement_window.visible
	var daily_open: bool = _daily_rewards_window != null and _daily_rewards_window.visible
	var skills_open: bool = _skills_window != null and _skills_window.visible
	var side_menu_open: bool = _side_menu_drawer != null and _side_menu_drawer.is_menu_open()
	_touch_controls.set_gameplay_active(not hide_all and not inv_open and not game_paused and not dead_open and not settings_open and not npc_ui_open and not codex_open and not quests_open and not ach_open and not daily_open and not skills_open and not side_menu_open)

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
		_dialogue_window.open_dialogue(npc, player_node)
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
		if _quest_window != null and _quest_window.visible:
			_quest_window.close_quests()
		if _achievement_window != null and _achievement_window.visible:
			_achievement_window.close_achievements()
		if _daily_rewards_window != null and _daily_rewards_window.visible:
			_daily_rewards_window.close_daily()
		if _skills_window != null and _skills_window.visible:
			_skills_window.close_skills()
		close_npc_windows()
		_codex_window.open_codex(player_node)
		_sync_touch_controls_state()

func _on_codex_closed() -> void:
	_sync_touch_controls_state()

## Відкриття або закриття Журналу квестів (клавіша J, кнопка на HUD або у Боковому меню)
func toggle_quests() -> void:
	if _quest_window == null or player_node == null or not is_instance_valid(player_node):
		return
	if _quest_window.visible:
		_quest_window.close_quests()
	else:
		var settings: GameSettings = GameSettings.get_instance()
		if settings != null and settings.hud_hidden:
			settings.toggle_hud_hidden()
		if _side_menu_drawer != null and _side_menu_drawer.is_menu_open():
			_side_menu_drawer.close_menu(true)
		if windows != null and windows.visible:
			toggle_inventory()
		if _codex_window != null and _codex_window.visible:
			_codex_window.close_codex()
		if _achievement_window != null and _achievement_window.visible:
			_achievement_window.close_achievements()
		if _daily_rewards_window != null and _daily_rewards_window.visible:
			_daily_rewards_window.close_daily()
		if _skills_window != null and _skills_window.visible:
			_skills_window.close_skills()
		close_npc_windows()
		_quest_window.open_quests(player_node)
		_sync_touch_controls_state()

func _on_quests_closed() -> void:
	_sync_touch_controls_state()

## Відкриття або закриття вікна Досягнень та Статистики (клавіша Y або плитка Бокового меню)
func toggle_achievements() -> void:
	if _achievement_window == null or player_node == null or not is_instance_valid(player_node):
		return
	if _achievement_window.visible:
		_achievement_window.close_achievements()
	else:
		var settings: GameSettings = GameSettings.get_instance()
		if settings != null and settings.hud_hidden:
			settings.toggle_hud_hidden()
		if _side_menu_drawer != null and _side_menu_drawer.is_menu_open():
			_side_menu_drawer.close_menu(true)
		if windows != null and windows.visible:
			toggle_inventory()
		if _codex_window != null and _codex_window.visible:
			_codex_window.close_codex()
		if _quest_window != null and _quest_window.visible:
			_quest_window.close_quests()
		if _daily_rewards_window != null and _daily_rewards_window.visible:
			_daily_rewards_window.close_daily()
		if _skills_window != null and _skills_window.visible:
			_skills_window.close_skills()
		close_npc_windows()
		_achievement_window.open_achievements(player_node)
		_sync_touch_controls_state()

func _on_achievements_closed() -> void:
	_sync_touch_controls_state()

## Відкриття або закриття вікна Щоденних нагород за вхід (іконка подарунка на HUD або Бокове меню)
func toggle_daily_rewards() -> void:
	if _daily_rewards_window == null or player_node == null or not is_instance_valid(player_node):
		return
	if _daily_rewards_window.visible:
		_daily_rewards_window.close_daily()
	else:
		var settings: GameSettings = GameSettings.get_instance()
		if settings != null and settings.hud_hidden:
			settings.toggle_hud_hidden()
		if _side_menu_drawer != null and _side_menu_drawer.is_menu_open():
			_side_menu_drawer.close_menu(true)
		if windows != null and windows.visible:
			toggle_inventory()
		if _codex_window != null and _codex_window.visible:
			_codex_window.close_codex()
		if _quest_window != null and _quest_window.visible:
			_quest_window.close_quests()
		if _achievement_window != null and _achievement_window.visible:
			_achievement_window.close_achievements()
		if _skills_window != null and _skills_window.visible:
			_skills_window.close_skills()
		close_npc_windows()
		_daily_rewards_window.open_daily(player_node)
		_sync_touch_controls_state()

func _on_daily_rewards_closed() -> void:
	_sync_touch_controls_state()

## Відкриття або закриття вікна Навичок і Володіння зброєю (клавіша U, кнопка на HUD або Бокове меню)
func toggle_skills() -> void:
	if _skills_window == null or player_node == null or not is_instance_valid(player_node):
		return
	if _skills_window.visible:
		_skills_window.close_skills()
	else:
		var settings: GameSettings = GameSettings.get_instance()
		if settings != null and settings.hud_hidden:
			settings.toggle_hud_hidden()
		if _side_menu_drawer != null and _side_menu_drawer.is_menu_open():
			_side_menu_drawer.close_menu(true)
		if windows != null and windows.visible:
			toggle_inventory()
		if _codex_window != null and _codex_window.visible:
			_codex_window.close_codex()
		if _quest_window != null and _quest_window.visible:
			_quest_window.close_quests()
		if _achievement_window != null and _achievement_window.visible:
			_achievement_window.close_achievements()
		if _daily_rewards_window != null and _daily_rewards_window.visible:
			_daily_rewards_window.close_daily()
		close_npc_windows()
		_skills_window.open_skills(player_node)
		_sync_touch_controls_state()

func _on_skills_closed() -> void:
	_sync_touch_controls_state()

func _on_skills_updated() -> void:
	if _skills_window != null and _skills_window.visible:
		_skills_window.refresh_all()
	if hud_hotbar != null:
		hud_hotbar.refresh_slots()

## Оновлює панель активних бафів (HUDBuffBar під ім'ям героя) іконками та таймером (навички + їжа + еліксири)
func _refresh_hud_buff_bar() -> void:
	if hud_buff_bar == null:
		return
	for child: Node in hud_buff_bar.get_children():
		hud_buff_bar.remove_child(child)
		child.queue_free()
	if player_node == null or not is_instance_valid(player_node):
		return

	var combined_buffs: Array[Dictionary] = []
	if player_node.skills != null:
		combined_buffs.append_array(player_node.skills.get_active_buffs())
	if player_node.buffs != null:
		combined_buffs.append_array(player_node.buffs.get_active_buffs())

	for b: Dictionary in combined_buffs:
		var rem_sec: float = float(b.get("remaining", 0.0))
		if rem_sec <= 0.0:
			continue
		var sec_i: int = int(ceilf(rem_sec))
		var time_str: String = ("%dm%02d" % [sec_i / 60, sec_i % 60]) if sec_i >= 60 else ("%ds" % sec_i)
		var accent_col: Color = b.get("accent", UIPalette.GOLD_BRIGHT) as Color
		var summary_key: String = str(b.get("summary_key", ""))
		var tip_text: String = "%s (%s)" % [str(b.get("title", "")), time_str]
		if not summary_key.is_empty():
			tip_text += "\n" + LocalizationManager.t(summary_key)

		var chip: PanelContainer = PanelContainer.new()
		chip.custom_minimum_size = Vector2(46.0, 22.0)
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		chip.tooltip_text = tip_text
		var st: StyleBoxFlat = StyleBoxFlat.new()
		st.bg_color = Color(0.11, 0.095, 0.065, 0.90)
		st.border_color = accent_col
		st.set_border_width_all(1)
		st.set_corner_radius_all(3)
		st.content_margin_left = 4.0
		st.content_margin_right = 5.0
		st.content_margin_top = 1.0
		st.content_margin_bottom = 1.0
		chip.add_theme_stylebox_override("panel", st)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(row)

		var icon_p: String = str(b.get("icon_path", ""))
		if not icon_p.is_empty() and ResourceLoader.exists(icon_p):
			var ico: TextureRect = TextureRect.new()
			ico.custom_minimum_size = Vector2(15.0, 15.0)
			ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ico.texture = load(icon_p) as Texture2D
			ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(ico)

		var t_lbl: Label = Label.new()
		t_lbl.text = time_str
		t_lbl.set_meta("ignore_text_scale", true)
		t_lbl.add_theme_font_size_override("font_size", 12)
		t_lbl.add_theme_color_override("font_color", accent_col)
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(t_lbl)

		hud_buff_bar.add_child(chip)

func _on_daily_state_changed() -> void:
	_refresh_daily_badge()
	if _daily_rewards_window != null and _daily_rewards_window.visible:
		_daily_rewards_window.refresh_all()

## Невелика червоно-золота крапка-індикатор на іконці подарунка, коли є незабрані щоденні нагороди
func _setup_daily_badge_dot() -> void:
	if _btn_daily_open == null:
		return
	_daily_badge_dot = Panel.new()
	_daily_badge_dot.name = "DailyBadgeDot"
	_daily_badge_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_daily_badge_dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_daily_badge_dot.offset_left = -12.0
	_daily_badge_dot.offset_right = -2.0
	_daily_badge_dot.offset_top = 2.0
	_daily_badge_dot.offset_bottom = 12.0
	var dot_st: StyleBoxFlat = StyleBoxFlat.new()
	dot_st.bg_color = Color(0.92, 0.24, 0.20, 1.0)
	dot_st.border_color = UIPalette.GOLD_BRIGHT
	dot_st.border_width_left = 1
	dot_st.border_width_top = 1
	dot_st.border_width_right = 1
	dot_st.border_width_bottom = 1
	dot_st.corner_radius_top_left = 6
	dot_st.corner_radius_top_right = 6
	dot_st.corner_radius_bottom_right = 6
	dot_st.corner_radius_bottom_left = 6
	_daily_badge_dot.add_theme_stylebox_override("panel", dot_st)
	_daily_badge_dot.visible = false
	_btn_daily_open.add_child(_daily_badge_dot)

func _refresh_daily_badge() -> void:
	if _daily_badge_dot == null:
		return
	var has_unclaimed: bool = (
		player_node != null
		and is_instance_valid(player_node)
		and player_node.daily_rewards != null
		and player_node.daily_rewards.has_unclaimed_rewards()
	)
	_daily_badge_dot.visible = has_unclaimed

func _on_achievements_stats_updated() -> void:
	if _achievement_window != null and _achievement_window.visible:
		_achievement_window.refresh_all()

func _on_achievement_unlocked(ach: AchievementData) -> void:
	if ach == null:
		return
	_ach_banner_queue.append(ach)
	if not _ach_banner_playing:
		_play_next_achievement_banner()
	if _achievement_window != null and _achievement_window.visible:
		_achievement_window.refresh_all()

## Створює святковий Ink-Wash банер «✦ Досягнення розблоковано!» поверх HUD
func _build_achievement_banner() -> void:
	if gameplay_hud == null:
		return
	_ach_banner_panel = PanelContainer.new()
	_ach_banner_panel.name = "HUDAchievementBanner"
	_ach_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_ach_banner_panel.anchor_left = 0.5
	_ach_banner_panel.anchor_right = 0.5
	_ach_banner_panel.offset_left = -225.0
	_ach_banner_panel.offset_right = 225.0
	_ach_banner_panel.offset_top = -96.0
	_ach_banner_panel.offset_bottom = -8.0
	_ach_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ach_banner_panel.hide()

	var st: StyleBoxTexture = StyleBoxTexture.new()
	const SUBPANEL_TEX: String = "res://ui/sprites/subpanel_ink.png"
	if ResourceLoader.exists(SUBPANEL_TEX):
		st.texture = load(SUBPANEL_TEX) as Texture2D
	st.texture_margin_left = 18.0
	st.texture_margin_right = 18.0
	st.texture_margin_top = 14.0
	st.texture_margin_bottom = 14.0
	st.content_margin_left = 16.0
	st.content_margin_right = 18.0
	st.content_margin_top = 10.0
	st.content_margin_bottom = 10.0
	st.modulate_color = Color(1.08, 1.00, 0.86, 0.96)
	_ach_banner_panel.add_theme_stylebox_override("panel", st)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ach_banner_panel.add_child(hbox)

	var icon_box: TextureRect = TextureRect.new()
	icon_box.custom_minimum_size = Vector2(42.0, 42.0)
	icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_box.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_box.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	const ACH_ICON: String = "res://ui/sprites/icons/icon_medal_gold.png"
	if ResourceLoader.exists(ACH_ICON):
		icon_box.texture = load(ACH_ICON) as Texture2D
	hbox.add_child(icon_box)

	var text_col: VBoxContainer = VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_col.add_theme_constant_override("separation", 2)
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(text_col)

	_ach_banner_header = Label.new()
	_ach_banner_header.text = LocalizationManager.t("ACH_BANNER_HEADER")
	_ach_banner_header.add_theme_font_size_override("font_size", 13)
	_ach_banner_header.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
	_ach_banner_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_ach_banner_header)

	_ach_banner_title = Label.new()
	_ach_banner_title.add_theme_font_size_override("font_size", 18)
	_ach_banner_title.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT)
	_ach_banner_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_ach_banner_title)

	_ach_banner_reward = Label.new()
	_ach_banner_reward.add_theme_font_size_override("font_size", 13)
	_ach_banner_reward.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE)
	_ach_banner_reward.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_child(_ach_banner_reward)

	gameplay_hud.add_child(_ach_banner_panel)

func _play_next_achievement_banner() -> void:
	if _ach_banner_queue.is_empty() or _ach_banner_panel == null:
		_ach_banner_playing = false
		return
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.hud_hidden:
		_ach_banner_queue.clear()
		_ach_banner_playing = false
		return

	_ach_banner_playing = true
	var ach: AchievementData = _ach_banner_queue.pop_front() as AchievementData
	if _ach_banner_header != null:
		_ach_banner_header.text = LocalizationManager.t("ACH_BANNER_HEADER")
	if _ach_banner_title != null:
		_ach_banner_title.text = ach.title
	if _ach_banner_reward != null:
		var rew_str: String = ach.get_reward_summary()
		_ach_banner_reward.visible = not rew_str.is_empty()
		_ach_banner_reward.text = rew_str

	var target_top: float = 114.0 if (target_unit_frame != null and target_unit_frame.visible) else 22.0
	var banner_h: float = 84.0
	_ach_banner_panel.offset_top = target_top - 44.0
	_ach_banner_panel.offset_bottom = target_top - 44.0 + banner_h
	_ach_banner_panel.modulate.a = 0.0
	_ach_banner_panel.show()
	UIPalette.apply_current_text_scale(_ach_banner_panel)
	_wake_adaptive_hud()

	if _ach_banner_tween != null and _ach_banner_tween.is_valid():
		_ach_banner_tween.kill()

	_ach_banner_tween = create_tween()
	_ach_banner_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_ach_banner_tween.set_parallel(true)
	_ach_banner_tween.tween_property(_ach_banner_panel, "offset_top", target_top, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ach_banner_tween.tween_property(_ach_banner_panel, "offset_bottom", target_top + banner_h, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ach_banner_tween.tween_property(_ach_banner_panel, "modulate:a", 1.0, 0.24)
	_ach_banner_tween.chain().tween_interval(3.4)
	_ach_banner_tween.chain().tween_property(_ach_banner_panel, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_ach_banner_tween.chain().tween_callback(func() -> void:
		if is_instance_valid(_ach_banner_panel):
			_ach_banner_panel.hide()
		_play_next_achievement_banner()
	)

func _on_quests_updated() -> void:
	_refresh_all_npc_quest_markers()
	if _quest_window != null and _quest_window.visible:
		_quest_window.refresh_quests()
	_refresh_all_ui()

func _refresh_all_npc_quest_markers() -> void:
	if player_node == null or not is_instance_valid(player_node) or get_tree() == null:
		return
	for node: Node in get_tree().get_nodes_in_group("NPC"):
		if node is NpcBase and is_instance_valid(node):
			(node as NpcBase).refresh_quest_marker_from_player(player_node)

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

## Застосовує правий відступ і єдину відстань між усіма вікнами інвентарної групи
func _apply_inventory_dock_layout() -> void:
	if _inventory_dock != null:
		_inventory_dock.offset_right = -inventory_right_margin
		_inventory_dock.offset_left = -inventory_right_margin - 1760.0
		_inventory_dock.add_theme_constant_override("separation", inventory_window_gap)
	if _item_action_card != null:
		_item_action_card.set_card_gap(inventory_window_gap)

func _refresh_all_ui() -> void:
	update_inventory_visuals()
	_refresh_hud_info()
	_refresh_daily_badge()
	_refresh_hud_buff_bar()
	_refresh_all_npc_quest_markers()
	if hud_hotbar != null:
		hud_hotbar.refresh_slots()
	if _quest_window != null and _quest_window.visible:
		_quest_window.refresh_quests()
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

func _on_hotbar_assign_requested(slot_index: int) -> void:
	if player_node == null or not is_instance_valid(player_node):
		return
	if slot_index < 0 or slot_index >= player_node.inventory.size():
		return
	var item: ItemData = player_node.inventory[slot_index]
	if item == null or item.type != ItemData.ItemType.CONSUMABLE:
		return
	var assigned_slot: int = player_node.assign_item_to_first_free_hotbar_slot(item.id)
	if assigned_slot >= 0 and hud_hotbar != null:
		hud_hotbar.refresh_slots()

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

func _on_deallocate_stat_requested(stat_name: String) -> void:
	if player_node != null and is_instance_valid(player_node) and player_node.experience != null:
		player_node.experience.deallocate_stat_point(stat_name, 1)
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
		if _quest_window != null and _quest_window.visible:
			_quest_window.close_quests()
			get_viewport().set_input_as_handled()
			return
		if _achievement_window != null and _achievement_window.visible:
			_achievement_window.close_achievements()
			get_viewport().set_input_as_handled()
			return
		if _daily_rewards_window != null and _daily_rewards_window.visible:
			_daily_rewards_window.close_daily()
			get_viewport().set_input_as_handled()
			return
		if _skills_window != null and _skills_window.visible:
			_skills_window.close_skills()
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
		elif _side_menu_drawer != null and _side_menu_drawer.is_menu_open():
			toggle_side_menu()
		elif game_paused:
			toggle_pause()
		elif target_drop_panel != null and target_drop_panel.visible:
			_close_target_drop_panel()
		elif (_target_enemy != null and is_instance_valid(_target_enemy)) or (target_unit_frame != null and target_unit_frame.visible):
			set_target_enemy(null)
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

	# Гарячі клавіші 1–6 панелі швидкого доступу, J (Журнал квестів) та P (Виклик/відкликання пета-лутера)
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo and not kev.ctrl_pressed and not kev.alt_pressed:
			if kev.physical_keycode == KEY_J:
				if not game_paused and (_settings_window == null or not _settings_window.visible):
					toggle_quests()
					get_viewport().set_input_as_handled()
					return
			if kev.physical_keycode == KEY_P:
				if not game_paused and (_settings_window == null or not _settings_window.visible) and not _is_any_npc_window_open():
					toggle_pet()
					get_viewport().set_input_as_handled()
					return
			if kev.physical_keycode == KEY_Y:
				if not game_paused and (_settings_window == null or not _settings_window.visible):
					toggle_achievements()
					get_viewport().set_input_as_handled()
					return
			if kev.physical_keycode == KEY_U:
				if not game_paused and (_settings_window == null or not _settings_window.visible):
					toggle_skills()
					get_viewport().set_input_as_handled()
					return
			var modal_blocking: bool = (
				game_paused
				or (_settings_window != null and _settings_window.visible)
				or (_codex_window != null and _codex_window.visible)
				or (_quest_window != null and _quest_window.visible)
				or (_achievement_window != null and _achievement_window.visible)
				or (_daily_rewards_window != null and _daily_rewards_window.visible)
				or (_skills_window != null and _skills_window.visible)
				or _is_any_npc_window_open()
			)
			if not modal_blocking and hud_hotbar != null:
				var hb_idx: int = -1
				match kev.physical_keycode:
					KEY_1, KEY_KP_1: hb_idx = 0
					KEY_2, KEY_KP_2: hb_idx = 1
					KEY_3, KEY_KP_3: hb_idx = 2
					KEY_4, KEY_KP_4: hb_idx = 3
					KEY_5, KEY_KP_5: hb_idx = 4
					KEY_6, KEY_KP_6: hb_idx = 5
				if hb_idx >= 0:
					hud_hotbar.trigger_slot(hb_idx)
					_wake_adaptive_hud()
					get_viewport().set_input_as_handled()
					return

	if event.is_action_pressed("inventory"):
		var overlay_open: bool = (
			(_codex_window != null and _codex_window.visible)
			or (_quest_window != null and _quest_window.visible)
			or (_achievement_window != null and _achievement_window.visible)
			or (_daily_rewards_window != null and _daily_rewards_window.visible)
			or (_skills_window != null and _skills_window.visible)
		)
		if not game_paused and not _is_any_npc_window_open() and not overlay_open and (_settings_window == null or not _settings_window.visible):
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
		if _codex_window != null and _codex_window.visible:
			_codex_window.close_codex()
		if _quest_window != null and _quest_window.visible:
			_quest_window.close_quests()
		if _achievement_window != null and _achievement_window.visible:
			_achievement_window.close_achievements()
		if _daily_rewards_window != null and _daily_rewards_window.visible:
			_daily_rewards_window.close_daily()
		if _skills_window != null and _skills_window.visible:
			_skills_window.close_skills()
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

func _on_player_level_up_celebration(new_level: int, gains: Dictionary) -> void:
	if _level_up_banner == null or not is_instance_valid(_level_up_banner):
		return
	var has_target: bool = target_unit_frame != null and target_unit_frame.visible
	_level_up_banner.play_level_up(new_level, gains, has_target)
	_wake_adaptive_hud()

func _on_experience_changed(_cur_xp: int, _next_xp: int) -> void:
	_wake_adaptive_hud()
	_refresh_hud_info()
	if _character_window != null and windows != null and windows.visible and player_node != null:
		_character_window.refresh_from_player(player_node)

func _on_stats_changed() -> void:
	if _character_window != null and windows != null and windows.visible and player_node != null:
		_character_window.refresh_from_player(player_node)

func _on_player_died() -> void:
	set_target_enemy(null)
	selected_slot_index = -1
	close_npc_windows()
	if _codex_window != null and _codex_window.visible:
		_codex_window.close_codex()
	if _quest_window != null and _quest_window.visible:
		_quest_window.close_quests()
	if _achievement_window != null and _achievement_window.visible:
		_achievement_window.close_achievements()
	if _daily_rewards_window != null and _daily_rewards_window.visible:
		_daily_rewards_window.close_daily()
	if _skills_window != null and _skills_window.visible:
		_skills_window.close_skills()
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
	if _quest_window != null and _quest_window.visible:
		_quest_window.close_quests()
	if _achievement_window != null and _achievement_window.visible:
		_achievement_window.close_achievements()
	if _daily_rewards_window != null and _daily_rewards_window.visible:
		_daily_rewards_window.close_daily()
	if _skills_window != null and _skills_window.visible:
		_skills_window.close_skills()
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

func _on_side_menu_pet_requested() -> void:
	if _side_menu_drawer != null:
		_side_menu_drawer.close_menu(true)
	toggle_pet()

func _on_side_menu_achievements_requested() -> void:
	if _side_menu_drawer != null:
		_side_menu_drawer.close_menu(true)
	toggle_achievements()

func _on_side_menu_daily_requested() -> void:
	if _side_menu_drawer != null:
		_side_menu_drawer.close_menu(true)
	toggle_daily_rewards()

func _on_side_menu_skills_requested() -> void:
	if _side_menu_drawer != null:
		_side_menu_drawer.close_menu(true)
	toggle_skills()

## Виклик або відкликання супутника-лутера (клавіша P або плитка в Боковому меню)
func toggle_pet() -> void:
	if player_node == null or not is_instance_valid(player_node) or player_node.is_dead:
		return
	var summoned: bool = player_node.toggle_pet()
	var msg: String = LocalizationManager.t("PET_SUMMONED_MSG") if summoned else LocalizationManager.t("PET_DISMISSED_MSG")
	show_feed_notice(msg, UIPalette.GOLD_BRIGHT if summoned else UIPalette.TEXT_SECONDARY)

## Коротке безрамкове повідомлення у нижньому лівому фіді (3 сек)
func show_feed_notice(text_msg: String, text_color: Color = UIPalette.GOLD_BRIGHT) -> void:
	if hud_loot_feed == null or text_msg.is_empty():
		return
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.hud_hidden:
		return
	_dim_previous_feed_pills()
	var pill: PanelContainer = PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var empty_st: StyleBoxEmpty = StyleBoxEmpty.new()
	empty_st.content_margin_left = 2.0
	empty_st.content_margin_top = 2.0
	empty_st.content_margin_right = 4.0
	empty_st.content_margin_bottom = 2.0
	pill.add_theme_stylebox_override("panel", empty_st)

	var lbl: Label = Label.new()
	lbl.text = text_msg
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", text_color)
	lbl.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.78))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	pill.add_child(lbl)

	pill.modulate.a = 0.0
	hud_loot_feed.add_child(pill)
	UIPalette.apply_current_text_scale(pill)
	_wake_adaptive_hud()

	var life_tw: Tween = pill.create_tween()
	life_tw.tween_property(pill, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	life_tw.tween_interval(2.6)
	life_tw.tween_callback(func() -> void:
		if is_instance_valid(pill):
			pill.set_meta("fading_out", true)
	)
	life_tw.tween_property(pill, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	life_tw.tween_callback(pill.queue_free)

func _on_side_menu_coming_soon_requested(feature_title_key: String) -> void:
	if _side_menu_drawer != null:
		_side_menu_drawer.close_menu(true)
	if feature_title_key == "SM_QUESTS_TITLE":
		toggle_quests()
		return
	_show_coming_soon_toast(feature_title_key)

func _on_side_menu_settings_requested() -> void:
	if _side_menu_drawer != null:
		_side_menu_drawer.close_menu(true)
	_on_settings_pressed()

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
	if _quest_window != null and _quest_window.visible:
		_quest_window.close_quests()
	if _achievement_window != null and _achievement_window.visible:
		_achievement_window.close_achievements()
	if _daily_rewards_window != null and _daily_rewards_window.visible:
		_daily_rewards_window.close_daily()
	if _skills_window != null and _skills_window.visible:
		_skills_window.close_skills()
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
	get_tree().change_scene_to_file("res://ui/main_menu.tscn")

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
