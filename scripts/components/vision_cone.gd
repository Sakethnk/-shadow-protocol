class_name VisionCone
extends Node2D
## Raycast vision cone. Anything on blocking_mask (walls, crates) blocks sight.
## Draws itself as a faint triangle clipped by walls. Reusable for guards now, cameras and drones later.

@export_range(1.0, 180.0) var angle_degrees: float = 70.0
@export var view_distance: float = 320.0
## Rays used to draw the cone. More rays = smoother edge against walls.
@export_range(2, 64) var ray_count: int = 15
@export_flags_2d_physics var blocking_mask: int = 1
@export var calm_color: Color = Color(1.0, 0.9, 0.3, 0.12)
@export var alert_color: Color = Color(1.0, 0.2, 0.15, 0.22)

## 1 = looking right, -1 = looking left.
var direction: int = 1
## Where the centre of the cone points, in radians from "forward" (positive = downward).
## Guards leave it at 0; cameras sweep it.
var aim_angle: float = 0.0
## 0 = calm, 1 = fully alerted. Blends the cone colour.
var alertness: float = 0.0

var _edge_points: PackedVector2Array = PackedVector2Array()


func _physics_process(_delta: float) -> void:
	_edge_points.clear()
	if not visible:
		return
	var half_angle: float = deg_to_rad(angle_degrees) * 0.5
	for i: int in ray_count:
		var ray_angle: float = aim_angle + lerpf(-half_angle, half_angle, float(i) / (ray_count - 1))
		var ray_dir: Vector2 = Vector2.from_angle(ray_angle)
		ray_dir.x *= direction
		var end: Vector2 = global_position + ray_dir * view_distance
		var hit: Dictionary = _cast(global_position, end)
		if not hit.is_empty():
			end = hit["position"]
		_edge_points.append(to_local(end))
	queue_redraw()


## True if the point is inside the cone and no wall is in the way.
func can_see_point(point: Vector2) -> bool:
	var offset: Vector2 = point - global_position
	if offset.length() > view_distance:
		return false
	var local_angle: float = Vector2(offset.x * direction, offset.y).angle()
	if absf(angle_difference(aim_angle, local_angle)) > deg_to_rad(angle_degrees) * 0.5:
		return false
	return _cast(global_position, point).is_empty()


func _cast(from: Vector2, to: Vector2) -> Dictionary:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to, blocking_mask)
	return get_world_2d().direct_space_state.intersect_ray(query)


func _draw() -> void:
	var color: Color = calm_color.lerp(alert_color, clampf(alertness, 0.0, 1.0))
	var colors: PackedColorArray = PackedColorArray([color, color, color])
	for i: int in _edge_points.size() - 1:
		var triangle: PackedVector2Array = PackedVector2Array([Vector2.ZERO, _edge_points[i], _edge_points[i + 1]])
		draw_primitive(triangle, colors, PackedVector2Array())
