extends PlayerState
## Hold interact next to a knocked-out guard and walk to drag the body along.

@export var drag_speed: float = 80.0
@export var acceleration: float = 1200.0
## Gap kept between Hunt and the body.
@export var hold_distance: float = 34.0
## Let go if the body gets stuck this far away.
@export var break_distance: float = 80.0

var _body: Enemy
var _side: int = 1


func enter() -> void:
	_body = player.interactor.body
	if _body == null:
		return
	_side = 1 if _body.global_position.x >= player.global_position.x else -1
	_body.dragged = true


func exit() -> void:
	if _body != null:
		_body.dragged = false
		_body.drag_velocity = 0.0
	_body = null


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.move_horizontal(delta, drag_speed, acceleration)
	if _body == null:
		request_default_state()
		return

	var desired_x: float = player.global_position.x + _side * hold_distance
	if delta > 0.0:
		var max_speed: float = drag_speed * 3.0
		_body.drag_velocity = clampf((desired_x - _body.global_position.x) / delta, -max_speed, max_speed)

	var gap: float = absf(_body.global_position.x - player.global_position.x)
	if not Input.is_action_pressed("interact") or gap > break_distance or not player.is_on_floor():
		request_default_state()
