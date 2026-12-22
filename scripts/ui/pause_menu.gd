extends CanvasLayer
## Pause menu (Esc / Start): Resume, Codex, Settings, Restart from checkpoint, Quit to desktop.
## Settings: master volume, fullscreen and erasing the save. Works with mouse, keyboard and gamepad.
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
@export var quit_button: Button
@export var volume_slider: HSlider
@export var fullscreen_check: CheckButton
@export var erase_button: Button
@export var settings_back_button: Button

var _erase_armed: bool = false
var _erase_text: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root.visible = false
	resume_button.pressed.connect(close)
	codex_button.pressed.connect(_open_codex)
	settings_button.pressed.connect(_open_settings)
	restart_button.pressed.connect(_restart)
	quit_button.pressed.connect(get_tree().quit)
	settings_back_button.pressed.connect(_show_main)
	volume_slider.step = volume_step
	volume_slider.value_changed.connect(_on_volume_changed)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	erase_button.pressed.connect(_on_erase_pressed)
	codex_menu.closed.connect(_show_main)
	_erase_text = erase_button.text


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
	volume_slider.set_value_no_signal(float(SaveSystem.settings.get("master_volume", 1.0)))
	fullscreen_check.set_pressed_no_signal(bool(SaveSystem.settings.get("fullscreen", false)))
	volume_slider.grab_focus()


func _restart() -> void:
	close()
	SaveSystem.restart_from_checkpoint()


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
