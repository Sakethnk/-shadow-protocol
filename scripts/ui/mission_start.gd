class_name MissionStartScreen
extends CanvasLayer
## Mission title card shown when a mission begins: number, name, city and time, and the goal.
## Pauses the game until the player presses Start (Enter / A / click). Text comes from MissionFlow.

signal closed

@export var number_label: Label
@export var name_label: Label
@export var place_label: Label
@export var goal_label: Label
@export var start_button: Button

var _was_paused: bool = false


func _ready() -> void:
	start_button.pressed.connect(_close)


func open() -> void:
	_was_paused = get_tree().paused
	get_tree().paused = true
	number_label.text = MissionFlow.text("number")
	name_label.text = MissionFlow.text("name")
	place_label.text = "%s  ·  %s" % [MissionFlow.text("city"), MissionFlow.text("time")]
	goal_label.text = MissionFlow.text("goal")
	start_button.grab_focus.call_deferred()


func _close() -> void:
	get_tree().paused = _was_paused
	closed.emit()
	queue_free()


## Keys the button didn't use stop here, so the pause menu doesn't open underneath.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
