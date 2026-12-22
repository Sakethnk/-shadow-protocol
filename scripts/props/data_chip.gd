class_name DataChip
extends Interactable
## Kade's data chip. Press E to take it. Emits collected (and interacted).

signal collected

@export var glow: CanvasItem
@export var glow_speed: float = 4.0

var _taken: bool = false
var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	glow.modulate.a = 0.4 + 0.4 * sin(_time * glow_speed)


func can_interact() -> bool:
	return not _taken


func interact() -> void:
	if _taken:
		return
	_taken = true
	set_prompt("")
	visible = false
	super.interact()
	collected.emit()
