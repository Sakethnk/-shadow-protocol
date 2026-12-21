class_name Locker
extends Area2D
## Hiding spot. Agent Hunt presses interact to step in and again to step out.
## While he's inside, guards can't see him and he can't be hit.

@export var empty_color: Color = Color(0.35, 0.42, 0.5)
## Door colour while Hunt is inside (a slight hint for the player).
@export var occupied_color: Color = Color(0.28, 0.33, 0.4)
@export var door: ColorRect
@export var prompt_label: Label

var occupied: bool = false


func _ready() -> void:
	add_to_group(Enemy.HIDING_SPOT_GROUP)
	set_prompt("")
	set_occupied(false)


func set_occupied(value: bool) -> void:
	occupied = value
	door.color = occupied_color if value else empty_color


## Empty text hides the prompt.
func set_prompt(text: String) -> void:
	prompt_label.text = text
	prompt_label.visible = text != ""
