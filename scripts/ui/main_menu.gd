extends Control

@onready var menu_vbox: VBoxContainer = $VBoxContainer as VBoxContainer
@onready var btn_play: Button = $VBoxContainer/BtnPlay as Button
@onready var btn_settings: Button = $VBoxContainer/BtnSettings as Button
@onready var btn_exit: Button = $VBoxContainer/BtnExit as Button

var _btn_continue: Button = null
var _btn_credits: Button = null
var _version_label: Label = null
var _settings_window: SettingsWindow = null
var _credits_window: CreditsWindow = null
var _confirm_dialog: ConfirmDialog = null
var _has_save: bool = false

func _ready() -> void:
	if btn_play != null:
		btn_play.pressed.connect(_on_play_pressed)
	if btn_settings != null:
		btn_settings.pressed.connect(_on_settings_pressed)
	if btn_exit != null:
		btn_exit.pressed.connect(_on_exit_pressed)

	_setup_continue_button()
	_setup_credits_button()
	_setup_version_label()

	_settings_window = SettingsWindow.instantiate_scene()
	add_child(_settings_window)

	_credits_window = CreditsWindow.instantiate_scene()
	add_child(_credits_window)

	_confirm_dialog = ConfirmDialog.instantiate_scene()
	add_child(_confirm_dialog)

	_apply_localization()
	_apply_text_scale()
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and not lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.connect(_on_language_changed)
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and not settings.settings_changed.is_connected(_apply_text_scale):
		settings.settings_changed.connect(_apply_text_scale)
	var am: AudioManager = AudioManager.get_instance()
	if am != null:
		am.enter_menu_music()
	var trans: SceneTransition = SceneTransition.get_instance()
	if trans != null and not SceneTransition.is_busy():
		trans.play_initial_fade_in(0.38)

func _exit_tree() -> void:
	var lm: LocalizationManager = LocalizationManager.get_instance()
	if lm != null and lm.language_changed.is_connected(_on_language_changed):
		lm.language_changed.disconnect(_on_language_changed)
	var settings: GameSettings = GameSettings.get_instance()
	if settings != null and settings.settings_changed.is_connected(_apply_text_scale):
		settings.settings_changed.disconnect(_apply_text_scale)

func _apply_text_scale() -> void:
	UIPalette.apply_current_text_scale(self)

func _on_language_changed(_locale: String) -> void:
	_apply_localization()

func _apply_localization() -> void:
	if _btn_continue != null:
		_btn_continue.text = LocalizationManager.t("MENU_CONTINUE")
	if btn_play != null:
		btn_play.text = LocalizationManager.t("MENU_NEW_GAME") if _has_save else LocalizationManager.t("MENU_PLAY")
	if btn_settings != null:
		btn_settings.text = LocalizationManager.t("MENU_SETTINGS")
	if _btn_credits != null:
		_btn_credits.text = LocalizationManager.t("MENU_CREDITS")
	if btn_exit != null:
		btn_exit.text = LocalizationManager.t("MENU_EXIT")
	if _version_label != null:
		var ver: String = str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
		_version_label.text = LocalizationManager.tf("UI_VERSION_FMT", [ver], "версія: %s")

func _setup_credits_button() -> void:
	if menu_vbox == null or btn_exit == null:
		return
	_btn_credits = Button.new()
	_btn_credits.name = "BtnCredits"
	_btn_credits.custom_minimum_size = Vector2(360.0, 56.0)
	_btn_credits.focus_mode = Control.FOCUS_NONE
	_btn_credits.text = LocalizationManager.t("MENU_CREDITS")
	_btn_credits.pressed.connect(_on_credits_pressed)
	menu_vbox.add_child(_btn_credits)
	var exit_idx: int = btn_exit.get_index()
	menu_vbox.move_child(_btn_credits, exit_idx)

func _setup_version_label() -> void:
	_version_label = Label.new()
	_version_label.name = "VersionLabel"
	_version_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_version_label.anchor_left = 1.0
	_version_label.anchor_right = 1.0
	_version_label.anchor_top = 1.0
	_version_label.anchor_bottom = 1.0
	_version_label.offset_left = -220.0
	_version_label.offset_right = -20.0
	_version_label.offset_top = -34.0
	_version_label.offset_bottom = -12.0
	_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_version_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_version_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_version_label.add_theme_font_size_override("font_size", 15)
	_version_label.add_theme_color_override("font_color", UIPalette.TEXT_MUTED)
	_version_label.add_theme_color_override("font_outline_color", UIPalette.TEXT_OUTLINE)
	_version_label.add_theme_constant_override("outline_size", 2)
	add_child(_version_label)

## Додає чисту кнопку «ПРОДОВЖИТИ» над «НОВА ГРА», якщо існує збереження
func _setup_continue_button() -> void:
	var save_mgr: SaveManager = SaveManager.get_instance()
	_has_save = (save_mgr != null and save_mgr.has_save(1))
	if not _has_save or menu_vbox == null:
		return

	_btn_continue = Button.new()
	_btn_continue.name = "BtnContinue"
	_btn_continue.custom_minimum_size = Vector2(360.0, 56.0)
	_btn_continue.focus_mode = Control.FOCUS_NONE
	_btn_continue.text = LocalizationManager.t("MENU_CONTINUE")
	_btn_continue.pressed.connect(_on_continue_pressed)
	menu_vbox.add_child(_btn_continue)
	menu_vbox.move_child(_btn_continue, 0)

func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _confirm_dialog != null and _confirm_dialog.visible:
		_confirm_dialog.close_dialog()
		get_viewport().set_input_as_handled()
		return
	if _credits_window != null and _credits_window.visible:
		_credits_window.close_credits()
		get_viewport().set_input_as_handled()
		return
	if _settings_window != null and _settings_window.visible:
		_settings_window.handle_cancel_input()
		get_viewport().set_input_as_handled()

func _on_continue_pressed() -> void:
	if SceneTransition.is_busy():
		return
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null and save_mgr.continue_saved_game(1):
		return
	SceneTransition.transition_to("res://scenes/world/world.tscn")

func _on_play_pressed() -> void:
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null and save_mgr.has_save(1) and _confirm_dialog != null:
		_confirm_dialog.open_confirm(
			LocalizationManager.t("MENU_NEW_GAME_TITLE"),
			LocalizationManager.t("MENU_NEW_GAME_BODY"),
			LocalizationManager.t("MENU_NEW_GAME_BTN"),
			_start_new_game_confirmed,
			LocalizationManager.t("UI_CANCEL"),
			true,
			LocalizationManager.t("MENU_NEW_GAME_WARN")
		)
		return
	_start_new_game_confirmed()

func _start_new_game_confirmed() -> void:
	if SceneTransition.is_busy():
		return
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.start_new_game()
	else:
		SceneTransition.transition_to("res://scenes/world/world.tscn")

func _on_settings_pressed() -> void:
	if _settings_window != null:
		_settings_window.open_settings()

func _on_credits_pressed() -> void:
	if _credits_window != null:
		_credits_window.open_credits()

func _on_exit_pressed() -> void:
	if _confirm_dialog != null:
		_confirm_dialog.open_confirm(
			LocalizationManager.t("MENU_EXIT_TITLE"),
			LocalizationManager.t("MENU_EXIT_BODY"),
			LocalizationManager.t("MENU_EXIT_BTN"),
			func() -> void: get_tree().quit(),
			LocalizationManager.t("UI_CANCEL"),
			false
		)
		return
	get_tree().quit()
