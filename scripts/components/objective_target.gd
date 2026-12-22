class_name ObjectiveTarget
extends Marker2D
## Marks where an objective is. The HUD arrow points here while objective_id is the current
## objective (MissionFlow). Place one per objective in the level.

@export var objective_id: String = ""


func _ready() -> void:
	add_to_group(MissionFlow.TARGET_GROUP)
