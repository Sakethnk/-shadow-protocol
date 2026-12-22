extends CanvasLayer
## Pause menu (Esc / Start): Resume, Codex, Settings, Restart from checkpoint, Restart mission (from the
## beginning, press twice to confirm), Main menu, Quit to desktop.
## Settings: language, help language (for "Explain in my language"), puzzle difficulty, master volume,
## fullscreen and erasing the save. Works with mouse, keyboard and gamepad.
## Doesn't open while something else has paused the game (conversation, puzzle, quiz).

@export var volume_step: float = 0.05
@export var root: Control
@export var main_panel: Control
@export var settings_panel: Control
@export var codex_menu: Control
@export var resume_button: Button
@export var codex_button: Button
@export var settings_button: Button
@export var restart_button: Button
@export var restart_mission_button: Button
@export var menu_button: Button
@export var quit_button: Button
@export_file("*.tscn") var main_menu_scene: String = "res://scenes/ui/main_menu.tscn"
@export var volume_slider: HSlider
@export var fullscreen_check: CheckButton
@export var erase_button: Button
@export var settings_back_button: Button
@export var language_option: OptionButton
@export var help_language_option: OptionButton
@export var difficulty_option: OptionButton
## Setting values in menu order; their names come from data/ui_text.json ("difficulty_easy"...).
@export var difficulties: PackedStringArray = ["easy", "normal", "hard"]

var _erase_armed: bool = false
var _erase_text: String = ""
var _restart_mission_armed: bool = false
var _restart_mission_text: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root.visible = false
	resume_button.pressed.connect(close)
	codex_button.pressed.connect(_open_codex)
	settings_button.pressed.connect(_open_settings)
	restart_button.pressed.connect(_restart)
	restart_mission_button.pressed.connect(_on_restart_mission_pressed)
	menu_button.pressed.connect(_go_to_main_menu)
	quit_button.pressed.connect(get_tree().quit)
	settings_back_button.pressed.connect(_show_main)
	volume_slider.step = volume_step
	volume_slider.value_changed.connect(_on_volume_changed)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	erase_button.pressed.connect(_on_erase_pressed)
	codex_menu.closed.connect(_show_main)
	language_option.item_selected.connect(_on_language_selected)
	help_language_option.item_selected.connect(_on_help_language_selected)
	difficulty_option.item_selected.connect(_on_difficulty_selected)
	Localization.language_changed.connect(_on_language_changed)
	_erase_text = erase_button.text
	_restart_mission_text = restart_mission_button.text


func open() -> void:
	get_tree().paused = true
	root.visible = true
	_show_main()


func close() -> void:
	root.visible = false
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause") and not (root.visible and event.is_action_pressed("ui_cancel")):
		return
	if root.visible:
		get_viewport().set_input_as_handled()
		if settings_panel.visible:
			_show_main()
		else:
			close()
	elif event.is_action_pressed("pause") and not get_tree().paused:
		get_viewport().set_input_as_handled()
		open()


func _show_main() -> void:
	_disarm_restart_mission()
	main_panel.visible = true
	settings_panel.visible = false
	codex_menu.visible = false
	resume_button.grab_focus()


func _open_codex() -> void:
	main_panel.visible = false
	codex_menu.open()


func _open_settings() -> void:
	main_panel.visible = false
	settings_panel.visible = true
	_erase_armed = false
	erase_button.text = _erase_text
	_fill_options()
	volume_slider.set_value_no_signal(float(SaveSystem.settings.get("master_volume", 1.0)))
	fullscreen_check.set_pressed_no_signal(bool(SaveSystem.settings.get("fullscreen", false)))
	language_option.grab_focus()


func _fill_options() -> void:
	language_option.clear()
	help_language_option.clear()
	for code: String in Localization.languages:
		language_option.add_item(Localization.language_name(code))
		help_language_option.add_item(Localization.language_name(code))
	language_option.select(Localization.languages.find(Localization.language))
	help_language_option.select(Localization.languages.find(Localization.help_language))
	difficulty_option.clear()
	for difficulty: String in difficulties:
		difficulty_option.add_item(JsonData.ui("difficulty_" + difficulty))
	difficulty_option.select(maxi(difficulties.find(SaveSystem.get_difficulty()), 0))


func _on_language_selected(index: int) -> void:
	SaveSystem.set_setting("language", Localization.languages[index])


func _on_help_language_selected(index: int) -> void:
	SaveSystem.set_setting("help_language", Localization.languages[index])


func _on_difficulty_selected(index: int) -> void:
	SaveSystem.set_setting("difficulty", difficulties[index])


## Menu labels re-translate themselves; the difficulty names are rebuilt.
func _on_language_changed(_code: String) -> void:
	if settings_panel.visible:
		_fill_options()


func _restart() -> void:
	close()
	SaveSystem.restart_from_checkpoint()


func _go_to_main_menu() -> void:
	close()
	MissionFlow.stop()
	get_tree().change_scene_to_file(main_menu_scene)


func _on_volume_changed(value: float) -> void:
	SaveSystem.set_setting("master_volume", value)


func _on_fullscreen_toggled(pressed: bool) -> void:
	SaveSystem.set_setting("fullscreen", pressed)


## First press arms it, second press erases all progress.
func _on_erase_pressed() -> void:
	if not _erase_armed:
		_erase_armed = true
		erase_button.text = JsonData.ui("erase_confirm")
		return
	_erase_armed = false
	SaveSystem.erase_save()
	erase_button.text = JsonData.ui("erase_done")


## First press asks for confirmation; the second clears this level's checkpoint and mission flags and
## reloads it, so the mission starts again from the start screen.
func _on_restart_mission_pressed() -> void:
	if not _restart_mission_armed:
		_restart_mission_armed = true
		restart_mission_button.text = JsonData.ui("pause_restart_mission_confirm")
		return
	var scene_path: String = get_tree().current_scene.scene_file_path
	var found: String = ""
	for mission: Dictionary in MissionFlow.list_missions():
		if str(mission.get("scene", "")) == scene_path:
			found = str(mission.get("id", ""))
	if found != "":
		MissionFlow.prepare(found, true)
	else:
		SaveSystem.clear_checkpoint_for(scene_path)
		SaveSystem.save_game()
	MissionFlow.stop()
	close()
	get_tree().change_scene_to_file(scene_path)


func _disarm_restart_mission() -> void:
	_restart_mission_armed = false
	restart_mission_button.text = _restart_mission_text
