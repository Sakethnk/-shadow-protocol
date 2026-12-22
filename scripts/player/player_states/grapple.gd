extends PlayerState
## Grappling: a rope shoots to the GrapplePoint and pulls Hunt up to hang under it, then he climbs
## onto the ledge (the point's anchor). If the ledge is blocked he just drops. Silent.
## Ends early if he gets stuck on something on the way.

@export var rope: Line2D
@export var pull_speed: float = 760.0
@export var arrive_distance: float = 14.0
@export var max_time: float = 1.2
## Rope starts at this point on Hunt's body.
@export var rope_origin: Vector2 = Vector2(0.0, -40.0)

var _point: GrapplePoint
var _time: float = 0.0


func enter() -> void:
	_time = 0.0
	_point = player.interactor.interactable as GrapplePoint
	rope.visible = _point != null
	if _point != null:
		player.facing = 1 if _point.global_position.x >= player.global_position.x else -1


func exit() -> void:
	rope.visible = false
	_point = null


func physics_update(delta: float) -> void:
	_time += delta
	if _point == null:
		request_default_state()
		return
	var to_hang: Vector2 = _point.get_hang_point() - player.global_position
	rope.points = PackedVector2Array([rope_origin, _point.global_position - player.global_position])
	if to_hang.length() <= arrive_distance:
		_climb()
		return
	var stuck: bool = _time > 0.15 and player.get_real_velocity().length() < pull_speed * 0.1
	if _time >= max_time or stuck:
		player.velocity = Vector2.ZERO
		transition_requested.emit(&"Fall")
		return
	player.velocity = to_hang.normalized() * pull_speed


## Step up onto the ledge if there's room for him there.
func _climb() -> void:
	var anchor: Vector2 = _point.get_anchor()
	var spot: Transform2D = Transform2D(0.0, anchor + Vector2(0.0, -2.0))
	if not player.test_move(spot, Vector2(0.0, -1.0)):
		player.global_position = anchor + Vector2(0.0, -2.0)
	player.velocity = Vector2.ZERO
	transition_requested.emit(&"Fall")
