class_name Shockwave
extends Node2D
## A low wave rolling along the floor from a ground slam. Jump over it. Stops at walls or after
## max_distance. Hits Hunt once.

@export var hitbox: Hitbox
@export var speed: float = 360.0
@export var damage: float = 14.0
@export var knockback: float = 300.0
@export var max_distance: float = 900.0
@export_flags_2d_physics var world_mask: int = 1
@export var visual: CanvasItem

## -1 = rolls left, 1 = rolls right. Set before adding to the tree.
var direction: int = 1

var _travelled: float = 0.0


func _ready() -> void:
	hitbox.activate(damage, knockback, direction)


func _physics_process(delta: float) -> void:
	var step: float = speed * delta
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var from: Vector2 = global_position + Vector2(0.0, -8.0)
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters2D.create(
			from, from + Vector2(direction * (step + 10.0), 0.0), world_mask))
	_travelled += step
	if not hit.is_empty() or _travelled >= max_distance:
		queue_free()
		return
	global_position.x += direction * step
	visual.modulate.a = clampf(1.0 - _travelled / max_distance, 0.3, 1.0)
