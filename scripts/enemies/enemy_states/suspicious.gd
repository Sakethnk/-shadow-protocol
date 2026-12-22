extends EnemyState
## "?" — walks slowly to where Hunt was last seen (or a noise was heard) and looks around.
## Becomes Alert if the awareness meter fills; gives up and patrols if Hunt stays hidden.
## Also used as the search after a Chase loses Hunt.

@export var investigate_speed: float = 50.0
@export var acceleration: float = 800.0
## Seconds without seeing Hunt before giving up.
@export var search_time: float = 3.0
## Seconds between turning around while searching the spot.
@export var look_interval: float = 0.8
## On reaching the spot, seconds spent staring the way he walked before looking around.
@export var stare_time: float = 1.5
@export var arrive_distance: float = 6.0
@export var icon_color: Color = Color(1.0, 0.9, 0.2)

var _search_timer: float = 0.0
var _look_timer: float = 0.0


func enter() -> void:
	_search_timer = search_time
	_look_timer = stare_time
	enemy.set_alert_icon("?", icon_color)


func physics_update(delta: float) -> void:
	if enemy.seen_time >= enemy.alert_time:
		transition_requested.emit(&"Alert")
		return

	if enemy.can_see_target:
		_search_timer = search_time
	else:
		_search_timer -= delta
		if _search_timer <= 0.0:
			transition_requested.emit(&"Patrol")
			return

	var dx: float = enemy.last_seen_position.x - enemy.global_position.x
	if absf(dx) > arrive_distance:
		enemy.face_toward_x(dx)
		enemy.move_toward_x(signf(dx) * investigate_speed, acceleration, delta)
	else:
		enemy.move_toward_x(0.0, acceleration, delta)
		_look_timer -= delta
		if _look_timer <= 0.0:
			_look_timer = look_interval
			enemy.facing = -enemy.facing


func is_unaware() -> bool:
	return true


func on_hurt() -> void:
	if enemy.target != null:
		enemy.last_seen_position = enemy.target.global_position
	transition_requested.emit(&"Alert")


## Heard something: go check the new spot.
func on_noise(origin: Vector2) -> void:
	enemy.last_seen_position = origin
	_search_timer = search_time
	_look_timer = stare_time
