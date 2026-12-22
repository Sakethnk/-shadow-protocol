@tool
class_name ObjectiveTrigger
extends Area2D
## When Agent Hunt walks in, the mission moves on to objective_id (only forward, never back).
## Set the size in the Inspector (it previews in the editor). Emits triggered the first time.

signal triggered

@export var objective_id: String = ""
@export var size: Vector2 = Vector2(80.0, 200.0):
	set(value):
		size = value
		_shape.size = value
		if _collision != null:
			_collision.position.y = -value.y * 0.5
		queue_redraw()
@export var editor_color: Color = Color(0.4, 1.0, 0.5, 0.15)

var _shape: RectangleShape2D = RectangleShape2D.new()
var _collision: CollisionShape2D
var _done: bool = false


func _ready() -> void:
	_collision = CollisionShape2D.new()
	_collision.shape = _shape
	_collision.position.y = -size.y * 0.5
	_shape.size = size
	add_child(_collision)
	if Engine.is_editor_hint():
		return
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	body_entered.connect(_on_body_entered)


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2(-size.x * 0.5, -size.y), size), editor_color)


func _on_body_entered(body: Node2D) -> void:
	if not body is Player:
		return
	MissionFlow.advance_to(objective_id)
	if not _done:
		_done = true
		triggered.emit()
