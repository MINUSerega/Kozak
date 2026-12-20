extends Control
class_name CreditsWindow

## Сигнал закриття вікна «Автори»
signal closed

const SCENE_PATH: String = "res://ui/credits_window.tscn"
const TEX_SUBPANEL: String = "res://ui/sprites/subpanel_ink.png"

const CREDIT_ROWS: Array[Dictionary] = [
	{"role": "CREDITS_ROLE_CREATOR", "name": "CREDITS_NAME_CREATOR", "role_node": "%RoleCreator", "name_node": "%NameCreator"},
	{"role": "CREDITS_ROLE_TECH",    "name": "CREDITS_NAME_TECH",    "role_node": "%RoleTech",    "name_node": "%NameTech"},
	{"role": "CREDITS_ROLE_ENGINE",  "name": "CREDITS_NAME_ENGINE",  "role_node": "%RoleEngine",  "name_node": "%NameEngine"},
	{"role": "CREDITS_ROLE_FONT",    "name": "CREDITS_NAME_FONT",    "role_node": "%RoleFont",    "name_node": "%NameFont"}
]

var _title_label: Label = null
var _footer_label: Label = null
var _version_label: Label = null
var _btn_close: Button = null
var _btn_corner_close: Button = null
var _row_nodes: Array[Dictionary] = []

## Створює екземпляр вікна зі сцени .tscn (із резервом на програмне створення)
static func instantiate_scene() -> CreditsWindow:
	if ResourceLoader.exists(SCENE_PATH):
		var packed: PackedScene = load(SCENE_PATH) as PackedScene
		if packed != null:
			return packed.instantiate() as CreditsWindow
	return CreditsWindow.new()

func _ready() -> void:
	name = "CreditsWindow"
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not _bind_scene_nodes():
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		_build_ui()
	apply_localization()

	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)
	hide()

func _bind_scene_nodes() -> bool:
	_title_label = get_node_or_null("%TitleLabel") as Label
	_footer_label = get_node_or_null("%FooterLabel") as Label
	_version_label = get_node_or_null("%VersionLabel") as Label
	_btn_close = get_node_or_null("%BtnClose") as Button
	_btn_corner_close = get_node_or_null("%BtnCornerClose") as Button
	if _title_label == null or _btn_close == null:
		return false
	_row_nodes.clear()
	for row_def: Dictionary in CREDIT_ROWS:
		var r_lbl: Label = get_node_or_null(str(row_def["role_node"])) as Label
		var n_lbl: Label = get_node_or_null(str(row_def["name_node"])) as Label
		if r_lbl != null and n_lbl != null:
			_row_nodes.append({
				"role_lbl": r_lbl,
				"name_lbl": n_lbl,
				"role_key": str(row_def["role"]),
				"name_key": str(row_def["name"])
			})
	if not _btn_close.pressed.is_connected(close_credits):
		_btn_close.pressed.connect(close_credits)
	if _btn_corner_close != null and not _btn_corner_close.pressed.is_connected(close_credits):
		_btn_corner_close.pressed.connect(close_credits)
	return true

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)

func _on_language_changed(_locale: String) -> void:
	apply_localization()

func open_credits() -> void:
	apply_localization()
	move_to_front()
	show()

func close_credits() -> void:
	hide()
	closed.emit()

func apply_localization() -> void:
	if _title_label != null:
		_title_label.text = LocalizationManager.t("CREDITS_TITLE")
	if _footer_label != null:
		_footer_label.text = LocalizationManager.t("CREDITS_FOOTER_NOTE")
	if _btn_close != null:
		_btn_close.text = LocalizationManager.t("SET_BACK")
	if _btn_corner_close != null:
		_btn_corner_close.tooltip_text = LocalizationManager.t("UI_CLOSE_ESC")
	if _version_label != null:
		var ver: String = str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
		_version_label.text = LocalizationManager.tf("UI_VERSION_FMT", [ver], "версія: %s")
	for entry: Dictionary in _row_nodes:
		var r_lbl: Label = entry["role_lbl"] as Label
		var n_lbl: Label = entry["name_lbl"] as Label
		if r_lbl != null:
			r_lbl.text = LocalizationManager.t(str(entry["role_key"]))
		if n_lbl != null:
			n_lbl.text = LocalizationManager.t(str(entry["name_key"]))

func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(UIPalette.INK_DEEP, 0.82)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(600.0, 440.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIPalette.style_window_title(_title_label)
	vbox.add_child(_title_label)

	vbox.add_child(HSeparator.new())

	for row_def: Dictionary in CREDIT_ROWS:
		var box: PanelContainer = PanelContainer.new()
		var st: StyleBoxTexture = StyleBoxTexture.new()
		if ResourceLoader.exists(TEX_SUBPANEL):
			st.texture = load(TEX_SUBPANEL) as Texture2D
		st.texture_margin_left = 14.0
		st.texture_margin_right = 14.0
		st.texture_margin_top = 10.0
		st.texture_margin_bottom = 10.0
		st.content_margin_left = 14.0
		st.content_margin_right = 14.0
		st.content_margin_top = 8.0
		st.content_margin_bottom = 8.0
		st.modulate_color = Color(0.92, 0.90, 0.86, 0.56)
		box.add_theme_stylebox_override("panel", st)
		vbox.add_child(box)

		var row_vbox: VBoxContainer = VBoxContainer.new()
		row_vbox.add_theme_constant_override("separation", 2)
		box.add_child(row_vbox)

		var r_lbl: Label = Label.new()
		r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r_lbl.add_theme_font_size_override("font_size", 14)
		r_lbl.add_theme_color_override("font_color", UIPalette.GOLD_ANTIQUE)
		row_vbox.add_child(r_lbl)

		var n_lbl: Label = Label.new()
		n_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n_lbl.add_theme_font_size_override("font_size", 16)
		n_lbl.add_theme_color_override("font_color", UIPalette.TEXT_PRIMARY)
		row_vbox.add_child(n_lbl)

		_row_nodes.append({
			"role_lbl": r_lbl,
			"name_lbl": n_lbl,
			"role_key": str(row_def["role"]),
			"name_key": str(row_def["name"])
		})

	_footer_label = Label.new()
	_footer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer_label.add_theme_font_size_override("font_size", 14)
	_footer_label.add_theme_color_override("font_color", UIPalette.TEXT_SECONDARY)
	vbox.add_child(_footer_label)

	_version_label = Label.new()
	_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_version_label.add_theme_font_size_override("font_size", 14)
	_version_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	vbox.add_child(_version_label)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(btn_row)

	_btn_close = Button.new()
	_btn_close.custom_minimum_size = Vector2(180.0, 44.0)
	_btn_close.focus_mode = Control.FOCUS_NONE
	_btn_close.pressed.connect(close_credits)
	btn_row.add_child(_btn_close)

	_btn_corner_close = UIPalette.attach_corner_close_button(panel, close_credits, 24.0, 10.0, 10.0, "Закрити [Esc]")
