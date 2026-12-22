class_name ExplainPanel
extends CanvasLayer
## "Explain in my language" panel: a simple explanation of what the player needs to do, plus an
## example, in the help language picked in Settings. The text comes from the "explain_<code>" fields
## of puzzle and dialogue JSON files. Pauses the game while open; mirrors for right-to-left languages.
## Close with Esc, Enter, H (gamepad A, B or Back) or the button. Up/Down scroll long text.

signal closed

@export var scroll_step: float = 40.0
@export var root: Control
@export var title_label: Label
@export var text_label: Label
@export var scroll: ScrollContainer
@export var close_button: Button

var _was_paused: bool = false
var _closed: bool = false


func open(text: String) -> void:
	_was_paused = get_tree().paused
	get_tree().paused = true
	var code: String = Localization.help_language
	root.layout_direction = Control.LAYOUT_DIRECTION_RTL if Localization.is_rtl(code) else Control.LAYOUT_DIRECTION_LTR
	title_label.text = Localization.explain_button_text()
	text_label.text = text if text != "" else Localization.help_text(JsonData.ui_raw("explain_missing"))
	close_button.text = Localization.help_text(JsonData.ui_raw("explain_close"))
	close_button.pressed.connect(close)
	close_button.grab_focus.call_deferred()


func close() -> void:
	if _closed:
		return
	_closed = true
	get_tree().paused = _was_paused
	closed.emit()
	queue_free()


## Keys and gamepad buttons stop here, so nothing underneath reacts while the panel is open.
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventAction):
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") \
			or event.is_action_pressed("explain") or event.is_action_pressed("pause"):
		close()
	elif event.is_action_pressed("ui_down", true):
		scroll.scroll_vertical += int(scroll_step)
	elif event.is_action_pressed("ui_up", true):
		scroll.scroll_vertical -= int(scroll_step)
