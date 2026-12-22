@tool
class_name GhostRoom
extends Area2D
## A room that gives a skill point if Agent Hunt crosses it without being detected. The attempt
## starts when he walks in and succeeds when he leaves through the exit side. Being detected inside
## fails it until he walks in again. Pays out once per save. Set the size in the Inspector.

@export var room_id: String = "ghost_room"
## 1 = the exit is the right edge, -1 = the left edge.
@export var exit_side: int = 1
@export var skill_points: int = 1
@export var size: Vector2 = Vector2(400.0, 200.0):
	set(value):
		size = value
		_shape.size = value
		if _collision != null:
			_collision.position.y = -value.y * 0.5
		queue_redraw()
@export var editor_color: Color = Color(0.6, 0.6, 1.0, 0.12)
@export var sign_label: Label

var _shape: RectangleShape2D = RectangleShape2D.new()
var _collision: CollisionShape2D
var _attempting: bool = false
var _failed: bool = false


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
	body_exited.connect(_on_body_exited)
	MissionStats.detected.connect(_on_detected.unbind(1))
	_update_sign()


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2(-size.x * 0.5, -size.y), size), editor_color)


func _done_flag() -> String:
	return "ghost_room_cleared:" + room_id


func _on_body_entered(body: Node2D) -> void:
	if body is Player and not GameState.get_flag(_done_flag()):
		_attempting = true
		_failed = false


func _on_detected() -> void:
	if _attempting and not _failed:
		_failed = true
		MissionFlow.toast(JsonData.ui("ghost_failed"))


func _on_body_exited(body: Node2D) -> void:
	if not body is Player or not _attempting:
		return
	_attempting = false
	var through_exit: bool = (body.global_position.x - global_position.x) * exit_side > size.x * 0.4
	if through_exit and not _failed:
		GameState.set_flag(_done_flag(), true)
		GameState.add_skill_points(skill_points)
		MissionFlow.toast(JsonData.ui("ghost_cleared") % skill_points)
		_update_sign()


func _update_sign() -> void:
	if sign_label != null:
		sign_label.modulate = Color(0.5, 1.0, 0.6) if GameState.get_flag(_done_flag()) else Color.WHITE
