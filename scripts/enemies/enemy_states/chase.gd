extends EnemyState
## Runs at Hunt and punches when in range. After losing him for lose_sight_time, searches (Suspicious).

@export var chase_speed: float = 170.0
@export var acceleration: float = 1400.0
## Horizontal distance at which the guard starts a punch.
@export var attack_range: float = 46.0
## Max height difference for a punch (no punching Hunt on a platform above).
@export var attack_height_tolerance: float = 40.0
@export var lose_sight_time: float = 4.0
@export var icon_color: Color = Color(1.0, 0.2, 0.2)

var _lost_timer: float = 0.0


func enter() -> void:
	_lost_timer = 0.0
	enemy.set_alert_icon("!", icon_color)


func physics_update(delta: float) -> void:
	var tracking: bool = enemy.can_see_target or enemy.is_target_close()
	if tracking:
		_lost_timer = 0.0
		enemy.last_seen_position = enemy.target.global_position
	else:
		_lost_timer += delta
		if _lost_timer >= lose_sight_time:
			enemy.seen_time = 0.0
			transition_requested.emit(&"Suspicious")
			return

	var offset: Vector2 = enemy.last_seen_position - enemy.global_position
	if tracking and absf(offset.x) <= attack_range and absf(offset.y) <= attack_height_tolerance:
		enemy.face_toward_x(offset.x)
		transition_requested.emit(&"Attack")
	elif absf(offset.x) > 4.0:
		enemy.face_toward_x(offset.x)
		enemy.move_toward_x(signf(offset.x) * chase_speed, acceleration, delta)
	else:
		enemy.move_toward_x(0.0, acceleration, delta)


## A noise while hunting: run to it and keep looking.
func on_noise(origin: Vector2) -> void:
	enemy.last_seen_position = origin
	_lost_timer = 0.0
