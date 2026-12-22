class_name ObjectiveArrow
extends Control
## Full-screen overlay that points at the current objective. On screen: a small bobbing arrow above
## the target. Off screen: an arrow at the screen edge pointing toward it.

@export var color: Color = Color(1.0, 0.85, 0.3)
@export var outline_color: Color = Color(0.0, 0.0, 0.0, 0.8)
@export var arrow_size: float = 14.0
## Distance kept from the screen edge.
@export var edge_margin: float = 48.0
## On screen, the arrow floats this far above the target.
@export var hover_height: float = 70.0
@export var bob_height: float = 5.0
@export var bob_speed: float = 4.0

var target: Node2D

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return
	var screen: Rect2 = get_viewport_rect()
	var spot: Vector2 = target.get_global_transform_with_canvas().origin
	var inner: Rect2 = screen.grow(-edge_margin)
	if inner.has_point(spot):
		var tip: Vector2 = spot + Vector2(0.0, -hover_height + sin(_time * bob_speed) * bob_height)
		_draw_arrow(tip, Vector2.DOWN)
		return
	var center: Vector2 = screen.get_center()
	var direction: Vector2 = (spot - center).normalized()
	var scale_x: float = (inner.size.x * 0.5) / maxf(absf(direction.x), 0.001)
	var scale_y: float = (inner.size.y * 0.5) / maxf(absf(direction.y), 0.001)
	_draw_arrow(center + direction * minf(scale_x, scale_y), direction)


func _draw_arrow(tip: Vector2, direction: Vector2) -> void:
	var side: Vector2 = direction.orthogonal() * arrow_size * 0.7
	var back: Vector2 = tip - direction * arrow_size * 1.4
	var points: PackedVector2Array = [tip, back + side, back - side]
	draw_colored_polygon(points, color)
	points.append(tip)
	draw_polyline(points, outline_color, 2.0)
