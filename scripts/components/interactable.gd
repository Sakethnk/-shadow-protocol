class_name Interactable
extends Area2D
## Base for things Agent Hunt uses with interact (E): terminals, keypads, desks, notes.
## The player's Interactor finds the nearest one, shows prompt_text above it and calls interact().
## Put it on collision layer 6 (interactables).

signal interacted

@export var prompt_text: String = "E"
@export var prompt_label: Label


func _ready() -> void:
	set_prompt("")


## Return false to hide the prompt and ignore E (e.g. a solved terminal).
func can_interact() -> bool:
	return true


func interact() -> void:
	interacted.emit()


## Empty text hides the prompt.
func set_prompt(text: String) -> void:
	if prompt_label != null:
		prompt_label.text = text
		prompt_label.visible = text != ""
