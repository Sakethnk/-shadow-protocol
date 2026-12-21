extends EnemyState
## Walks between the patrol points, pausing at each. Becomes Suspicious after a short glimpse of Hunt.
## Now and then stops to glance at a nearby locker or dark zone; much more often once SOVEREIGN
## has learned Hunt's habits.

@export var patrol_speed: float = 70.0
@export var acceleration: float = 800.0
@export var pause_time: float = 1.2
@export var arrive_distance: float = 4.0

@export_group("Glancing")
## Seconds between glances at a nearby hiding spot.
@export var glance_interval: float = 8.0
## Seconds between glances once SOVEREIGN has learned Hunt's habits.
@export var wary_glance_interval: float = 2.5
@export var glance_duration: float = 1.0
## Only hiding spots this close (horizontally) get a glance.
@export var glance_range: float = 300.0

var _index: int = 0
var _pause_timer: float = 0.0
var _glance_timer: float = 0.0
var _glance_left: float = 0.0


func enter() -> void:
	_pause_timer = 0.0
	_glance_left = 0.0
	_glance_timer = _current_glance_interval()
	enemy.set_alert_icon("", Color.WHITE)


func physics_update(delta: float) -> void:
	if enemy.seen_time >= enemy.suspicious_time:
		transition_requested.emit(&"Suspicious")
		return
	if _update_glance(delta):
		return
	if enemy.patrol_points.is_empty():
		enemy.move_toward_x(0.0, acceleration, delta)
		return

	if _pause_timer > 0.0:
		_pause_timer -= delta
		enemy.move_toward_x(0.0, acceleration, delta)
		if _pause_timer <= 0.0:
			_index = (_index + 1) % enemy.patrol_points.size()
		return

	var dx: float = enemy.patrol_points[_index].x - enemy.global_position.x
	if absf(dx) <= arrive_distance:
		_pause_timer = pause_time
		enemy.move_toward_x(0.0, acceleration, delta)
	else:
		enemy.face_toward_x(dx)
		enemy.move_toward_x(signf(dx) * patrol_speed, acceleration, delta)


## Returns true while the guard is stopped, glancing at a hiding spot.
func _update_glance(delta: float) -> bool:
	if _glance_left > 0.0:
		_glance_left -= delta
		enemy.move_toward_x(0.0, acceleration, delta)
		return true
	_glance_timer = minf(_glance_timer - delta, _current_glance_interval())
	if _glance_timer > 0.0:
		return false
	_glance_timer = _current_glance_interval()
	var spot: Node2D = _nearest_hiding_spot()
	if spot == null:
		return false
	enemy.face_toward_x(spot.global_position.x - enemy.global_position.x)
	_glance_left = glance_duration
	return true


func _current_glance_interval() -> float:
	return wary_glance_interval if SovereignAI.guards_wary else glance_interval


func _nearest_hiding_spot() -> Node2D:
	var best: Node2D = null
	var best_distance: float = glance_range
	for node: Node in enemy.get_tree().get_nodes_in_group(Enemy.HIDING_SPOT_GROUP):
		var spot: Node2D = node as Node2D
		if spot == null:
			continue
		var distance: float = absf(spot.global_position.x - enemy.global_position.x)
		if distance <= best_distance:
			best_distance = distance
			best = spot
	return best


func is_unaware() -> bool:
	return true


func on_hurt() -> void:
	if enemy.target != null:
		enemy.last_seen_position = enemy.target.global_position
	transition_requested.emit(&"Alert")


func on_noise(origin: Vector2) -> void:
	enemy.last_seen_position = origin
	transition_requested.emit(&"Suspicious")
