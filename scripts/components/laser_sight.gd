class_name LaserSight
extends Line2D
## Aim line that stops at the first thing on blocking_mask. Used for Hunt's laser sight
## and the Gunner's red warning line. Drawn in world coordinates.

@export var max_length: float = 700.0
@export_flags_2d_physics var blocking_mask: int = 1


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	visible = false


func show_line(from: Vector2, direction: Vector2) -> void:
	var to: Vector2 = from + direction.normalized() * max_length
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to, blocking_mask)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		to = hit["position"]
	global_position = Vector2.ZERO
	points = PackedVector2Array([from, to])
	visible = true


func hide_line() -> void:
	visible = false
