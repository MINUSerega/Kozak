extends Control
class_name SkillsWindow

signal closed

const SCENE_PATH: String = "res://ui/skills_window.tscn"
const TEX_SUBPANEL: String = "res://ui/sprites/subpanel_ink.png"
const ICON_LOCK: String = "res://ui/sprites/icons/icon_lock.svg"

var _player: Player = null
var _title_label: Label = null
var _skill_points_label: Label = null
var _mastery_title_label: Label = null
var _mastery_bonus_label: Label = null
var _mastery_bar: ProgressBar = null
var _mastery_hint_label: Label = null
var _skills_list: VBoxContainer = null
var _btn_corner_close: Button = null

var _subpanel_tex: Texture2D = null
var _lock_tex: Texture2D = null

static func instantiate_scene() -> SkillsWindow:
	if ResourceLoader.exists(SCENE_PATH):
		var packed: PackedScene = load(SCENE_PATH) as PackedScene
		if packed != null:
			return packed.instantiate() as SkillsWindow
	return SkillsWindow.new()

func _ready() -> void:
	name = "SkillsWindow"
	if ResourceLoader.exists(TEX_SUBPANEL):
		_subpanel_tex = load(TEX_SUBPANEL) as Texture2D
	if ResourceLoader.exists(ICON_LOCK):
		_lock_tex = load(ICON_LOCK) as Texture2D
	_bind_scene_nodes()
	apply_localization()
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)
	hide()

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _bind_scene_nodes() -> void:
	_title_label = get_node_or_null("%TitleLabel") as Label
	_skill_points_label = get_node_or_null("%SkillPointsLabel") as Label
	_mastery_title_label = get_node_or_null("%MasteryTitleLabel") as Label
	_mastery_bonus_label = get_node_or_null("%MasteryBonusLabel") as Label
	_mastery_bar = get_node_or_null("%MasteryBar") as ProgressBar
	_mastery_hint_label = get_node_or_null("%MasteryHintLabel") as Label
	_skills_list = get_node_or_null("%SkillsList") as VBoxContainer
	_btn_corner_close = get_node_or_null("%BtnCornerClose") as Button
	if _btn_corner_close != null and not _btn_corner_close.pressed.is_connected(close_skills):
		_btn_corner_close.pressed.connect(close_skills)

func _on_language_changed(_locale: String) -> void:
	apply_localization()
	if visible:
		refresh_all()

func apply_localization() -> void:
	if _title_label != null:
		_title_label.text = LocalizationManager.t("SKILL_WINDOW_TITLE")
	if _btn_corner_close != null:
		_btn_corner_close.tooltip_text = LocalizationManager.t("UI_CLOSE")

func open_skills(player: Player) -> void:
	if player == null or not is_instance_valid(player):
		return
	_player = player
	apply_localization()
	refresh_all()
	show()
	UIPalette.animate_window_open(self)

func close_skills() -> void:
	hide()
	closed.emit()

func refresh_all() -> void:
	if _player == null or not is_instance_valid(_player) or _player.skills == null:
		return
	var sc: SkillComponent = _player.skills
	var db: SkillDB = GameDB.skills
	if db == null:
		return

	var branch: String = SkillComponent.DEFAULT_BRANCH
	var m_lvl: int = sc.get_mastery_level(branch)
	var m_xp: int = sc.get_mastery_xp(branch)
	var m_next: int = sc.get_mastery_xp_for_next(branch)
	var m_bonus: int = int(roundf(sc.get_mastery_bonus_damage(branch)))

	if _skill_points_label != null:
		_skill_points_label.text = LocalizationManager.tf("SKILL_POINTS_FMT", [sc.skill_points])
		_skill_points_label.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE if sc.skill_points > 0 else UIPalette.TEXT_MUTED)
	if _mastery_title_label != null:
		_mastery_title_label.text = LocalizationManager.tf("SKILL_MASTERY_BLADE_FMT", [m_lvl])
	if _mastery_bonus_label != null:
		_mastery_bonus_label.text = LocalizationManager.tf("SKILL_MASTERY_BONUS_FMT", [m_bonus])
	if _mastery_bar != null:
		if m_next > 0:
			_mastery_bar.max_value = float(m_next)
			_mastery_bar.value = float(m_xp)
		else:
			_mastery_bar.max_value = 100.0
			_mastery_bar.value = 100.0
	if _mastery_hint_label != null:
		var xp_text: String = ("%d / %d" % [m_xp, m_next]) if m_next > 0 else "MAX"
		_mastery_hint_label.text = LocalizationManager.tf("SKILL_MASTERY_HINT_FMT", [xp_text])

	_clear_children(_skills_list)
	var cdr: float = _player.stats.get_stat("cooldown_reduction") if _player.stats != null else 0.0
	for skill: SkillData in db.get_all_skills():
		_skills_list.add_child(_build_skill_card(skill, sc, cdr))

	UIPalette.apply_current_text_scale(self)

func _build_skill_card(skill: SkillData, sc: SkillComponent, cdr: float) -> PanelContainer:
	var unlocked: bool = sc.is_skill_unlocked(skill.id)
	var rank: int = maxi(1, sc.get_skill_rank(skill.id))

	var card: PanelContainer = PanelContainer.new()
	var st: StyleBoxTexture = StyleBoxTexture.new()
	if _subpanel_tex != null:
		st.texture = _subpanel_tex
	st.texture_margin_left = 14.0
	st.texture_margin_right = 14.0
	st.texture_margin_top = 10.0
	st.texture_margin_bottom = 10.0
	st.content_margin_left = 14.0
	st.content_margin_right = 14.0
	st.content_margin_top = 12.0
	st.content_margin_bottom = 12.0
	st.modulate_color = Color(1.02, 0.98, 0.90, 0.90) if unlocked else Color(0.86, 0.84, 0.82, 0.74)
	card.add_theme_stylebox_override("panel", st)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	card.add_child(hbox)

	# 1. Перетягувана іконка навички (можна прямо перетягти на Hotbar 1–6!)
	var drag_slot: _DraggableSkillIcon = _DraggableSkillIcon.new()
	drag_slot.setup(skill, unlocked, _lock_tex)
	hbox.add_child(drag_slot)

	# 2. Назва, ранг, опис та бойові параметри
	var info_vbox: VBoxContainer = VBoxContainer.new()
	info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vbox.add_theme_constant_override("separation", 4)
	hbox.add_child(info_vbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	info_vbox.add_child(top_row)

	var name_lbl: Label = Label.new()
	name_lbl.text = skill.get_localized_title()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 17)
	name_lbl.add_theme_color_override("font_color", UIPalette.GOLD_BRIGHT if unlocked else UIPalette.TEXT_MUTED)
	top_row.add_child(name_lbl)

	var badge_lbl: Label = Label.new()
	badge_lbl.add_theme_font_size_override("font_size", 13)
	if unlocked:
		badge_lbl.text = LocalizationManager.tf("SKILL_RANK_FMT", [rank, skill.max_rank])
		badge_lbl.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE)
	else:
		badge_lbl.text = LocalizationManager.tf("SKILL_REQ_MASTERY_FMT", [skill.required_mastery])
		badge_lbl.add_theme_color_override("font_color", UIPalette.STAT_NEGATIVE)
	top_row.add_child(badge_lbl)

	var desc_lbl: Label = Label.new()
	desc_lbl.text = skill.get_localized_description()
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 14)
	desc_lbl.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY if unlocked else UIPalette.TEXT_MUTED)
	info_vbox.add_child(desc_lbl)

	# Параметри навички (шкода / ефект, MP, відкат)
	var eff_cd: float = skill.get_effective_cooldown(rank, cdr)
	var stat_parts: Array[String] = []
	if skill.skill_type == SkillData.SkillType.BUFF:
		var pct: int = int(roundf(skill.get_scaled_buff_value(rank) * 100.0))
		stat_parts.append(LocalizationManager.tf("SKILL_STAT_BUFF_FMT", [pct, int(roundf(skill.duration_sec))]))
	else:
		var dmg_pct: int = int(roundf(skill.get_scaled_damage_mult(rank) * 100.0))
		stat_parts.append(LocalizationManager.tf("SKILL_STAT_DMG_FMT", [dmg_pct]))
	stat_parts.append(LocalizationManager.tf("SKILL_STAT_MP_FMT", [int(roundf(skill.mana_cost))]))
	stat_parts.append(LocalizationManager.tf("SKILL_STAT_CD_FMT", [eff_cd]))

	var meta_lbl: Label = Label.new()
	meta_lbl.text = "  •  ".join(stat_parts)
	meta_lbl.add_theme_font_size_override("font_size", 13)
	meta_lbl.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE if unlocked else UIPalette.TEXT_MUTED)
	info_vbox.add_child(meta_lbl)

	# 3. Кнопки праворуч (Покращити + На панель 1–6)
	var actions_col: VBoxContainer = VBoxContainer.new()
	actions_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	actions_col.add_theme_constant_override("separation", 6)
	hbox.add_child(actions_col)

	var btn_hotbar: Button = Button.new()
	btn_hotbar.text = LocalizationManager.t("CARD_BTN_HOTBAR")
	btn_hotbar.custom_minimum_size = Vector2(154.0, 34.0)
	btn_hotbar.focus_mode = Control.FOCUS_NONE
	btn_hotbar.disabled = not unlocked
	btn_hotbar.pressed.connect(_on_assign_hotbar_pressed.bind(skill.id))
	actions_col.add_child(btn_hotbar)

	var can_upgrade: bool = unlocked and rank < skill.max_rank and sc.skill_points > 0
	var btn_upgrade: Button = Button.new()
	btn_upgrade.text = LocalizationManager.t("SKILL_BTN_MAX") if (unlocked and rank >= skill.max_rank) else LocalizationManager.t("SKILL_BTN_UPGRADE")
	btn_upgrade.custom_minimum_size = Vector2(154.0, 34.0)
	btn_upgrade.focus_mode = Control.FOCUS_NONE
	btn_upgrade.disabled = not can_upgrade
	if can_upgrade:
		btn_upgrade.add_theme_color_override("font_color", UIPalette.STAT_POSITIVE)
	btn_upgrade.pressed.connect(_on_upgrade_pressed.bind(skill.id))
	actions_col.add_child(btn_upgrade)

	return card

func _on_assign_hotbar_pressed(skill_id: String) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var slot_idx: int = _player.assign_skill_to_first_free_hotbar_slot(skill_id)
	if slot_idx >= 0 and GameDB.skills != null:
		var s: SkillData = GameDB.skills.get_skill(skill_id)
		var tree: SceneTree = get_tree()
		if s != null and tree != null:
			var ui_node: Node = tree.get_first_node_in_group("GameUI")
			if ui_node != null and ui_node.has_method("show_feed_notice"):
				ui_node.call("show_feed_notice", LocalizationManager.tf("SKILL_ASSIGNED_HOTBAR_MSG", [s.get_localized_title(), HotbarSlotUI.get_key_number(slot_idx)]), UIPalette.GOLD_BRIGHT)

func _on_upgrade_pressed(skill_id: String) -> void:
	if _player == null or not is_instance_valid(_player) or _player.skills == null:
		return
	if _player.skills.upgrade_skill(skill_id):
		refresh_all()

func _clear_children(container: Node) -> void:
	if container == null:
		return
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


## Перетягувана іконка навички для Drag & Drop прямо на панель швидкого доступу 1–6
class _DraggableSkillIcon extends TextureRect:
	var _skill: SkillData = null
	var _unlocked: bool = false

	func setup(skill: SkillData, unlocked: bool, lock_tex: Texture2D) -> void:
		_skill = skill
		_unlocked = unlocked
		custom_minimum_size = Vector2(58.0, 58.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stretch_mode = TextureRect.STRETCH_SCALE
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_DRAG if unlocked else Control.CURSOR_ARROW

		var frame_tex: Texture2D = ItemData.get_rarity_slot_texture(ItemData.Rarity.RARE if unlocked else ItemData.Rarity.COMMON)
		if frame_tex != null:
			texture = frame_tex

		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_rect.texture = skill.get_icon()
		icon_rect.modulate = Color.WHITE if unlocked else Color(0.45, 0.45, 0.48, 0.65)
		add_child(icon_rect)

		if not unlocked and lock_tex != null:
			var lock_img: TextureRect = TextureRect.new()
			lock_img.texture = lock_tex
			lock_img.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			lock_img.offset_left = -20.0
			lock_img.offset_right = -4.0
			lock_img.offset_top = 4.0
			lock_img.offset_bottom = 20.0
			lock_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			lock_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			lock_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(lock_img)

	func _get_drag_data(_at_position: Vector2) -> Variant:
		if not _unlocked or _skill == null:
			return null
		var preview: TextureRect = TextureRect.new()
		preview.texture = _skill.get_icon()
		preview.custom_minimum_size = Vector2(48.0, 48.0)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		set_drag_preview(preview)
		return {
			"source": "skill",
			"skill_id": _skill.id
		}
