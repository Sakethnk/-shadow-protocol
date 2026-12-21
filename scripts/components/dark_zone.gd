@tool
class_name DarkZone
extends Area2D
## A patch of shadow. Agent Hunt crouching inside, or a body lying inside, can only be seen
## by guards within their shadow_sight_range. Set the size in the Inspector; it previews in the editor.

@export var size: Vector2 = Vector2(200.0, 120.0):
	set(value):
		size = value
		_apply_size()
@export var tint: Color = Color(0.0, 0.0, 0.05, 0.6):
	set(value):
		tint = value
		queue_redraw()

var _shape: RectangleShape2D = RectangleShape2D.new()


func _ready() -> void:
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.shape = _shape
	add_child(collision)
	_apply_size()
	if Engine.is_editor_hint():
		return
	add_to_group(Enemy.HIDING_SPOT_GROUP)
	body_entered.connect(_on_body_changed.bind(true))
	body_exited.connect(_on_body_changed.bind(false))


func _apply_size() -> void:
	_shape.size = size
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-size * 0.5, size), tint)


func _on_body_changed(body: Node2D, inside: bool) -> void:
	var player: Player = body as Player
	if player != null:
		player.set_in_shadow(inside)
		return
	var enemy: Enemy = body as Enemy
	if enemy != null:
		enemy.set_in_shadow(inside)
