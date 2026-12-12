extends Control

@onready var menu_vbox: VBoxContainer = $VBoxContainer as VBoxContainer
@onready var btn_play: Button = $VBoxContainer/BtnPlay as Button
@onready var btn_settings: Button = $VBoxContainer/BtnSettings as Button
@onready var btn_exit: Button = $VBoxContainer/BtnExit as Button

var _btn_continue: Button = null
var _settings_window: SettingsWindow = null

func _ready() -> void:
	if btn_play != null:
		btn_play.pressed.connect(_on_play_pressed)
	if btn_settings != null:
		btn_settings.pressed.connect(_on_settings_pressed)
	if btn_exit != null:
		btn_exit.pressed.connect(_on_exit_pressed)

	_setup_continue_button()

	_settings_window = SettingsWindow.new()
	add_child(_settings_window)

## Додає кнопку «ПРОДОВЖИТИ» над «НОВА ГРА», якщо існує збереження
func _setup_continue_button() -> void:
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr == null or menu_vbox == null or not save_mgr.has_save(1):
		return

	var summary: String = save_mgr.get_save_summary(1)
	_btn_continue = Button.new()
	_btn_continue.name = "BtnContinue"
	_btn_continue.text = "ПРОДОВЖИТИ (" + summary + ")" if not summary.is_empty() else "ПРОДОВЖИТИ"
	_btn_continue.pressed.connect(_on_continue_pressed)
	menu_vbox.add_child(_btn_continue)
	menu_vbox.move_child(_btn_continue, 0)

	if btn_play != null:
		btn_play.text = "НОВА ГРА"

func _input(event: InputEvent) -> void:
	if _settings_window != null and _settings_window.visible and event.is_action_pressed("ui_cancel"):
		_settings_window.close_settings()
		get_viewport().set_input_as_handled()

func _on_continue_pressed() -> void:
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null and save_mgr.continue_saved_game(1):
		return
	get_tree().change_scene_to_file("res://world.tscn")

func _on_play_pressed() -> void:
	var save_mgr: SaveManager = SaveManager.get_instance()
	if save_mgr != null:
		save_mgr.start_new_game()
	else:
		get_tree().change_scene_to_file("res://world.tscn")

func _on_settings_pressed() -> void:
	if _settings_window != null:
		_settings_window.open_settings()

func _on_exit_pressed() -> void:
	get_tree().quit()
