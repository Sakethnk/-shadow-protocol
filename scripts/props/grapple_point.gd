class_name GrapplePoint
extends Interactable
## A hook Agent Hunt can grapple to with interact (E), from the ground or in the air, when he is
## inside its reach (the collision circle). He is pulled up to hang under the hook, then climbs
## onto the ledge at the anchor. Place the hook at the top corner of a ledge, just outside it, and
## set anchor_offset to a spot on top of the ledge (x negative if the ledge is to the left).

## Where Hunt stands after climbing up, relative to the hook (on top of the ledge).
@export var anchor_offset: Vector2 = Vector2(34.0, 0.0)
## Hunt hangs this far below the hook before climbing.
@export var hang_offset: Vector2 = Vector2(0.0, 50.0)
@export var idle_color: Color = Color(0.55, 0.8, 1.0)
@export var ready_color: Color = Color(1.0, 0.9, 0.4)
@export var hook: CanvasItem


func get_anchor() -> Vector2:
	return global_position + anchor_offset


func get_hang_point() -> Vector2:
	return global_position + hang_offset


func set_prompt(text: String) -> void:
	super.set_prompt(text)
	if hook != null:
		hook.modulate = ready_color if text != "" else idle_color
