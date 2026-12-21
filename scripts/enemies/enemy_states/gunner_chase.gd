extends EnemyState
## The Gunner's Chase: keeps its distance from Hunt and stops to shoot (Shoot state) when it has
## a clear view. Punches if Hunt gets right up close. Searches (Suspicious) after losing him.

@export var move_speed: float = 140.0
@export var acceleration: float = 1200.0
## Backs away if Hunt is closer than this.
@export var min_distance: float = 170.0
## Moves in if Hunt is farther than this.
@export var max_distance: float = 380.0
## Seconds between shots.
@export var shoot_cooldown: float = 1.3
## Hunt this close gets punched instead (Attack state).
@export var melee_range: float = 40.0
@export var attack_height_tolerance: float = 40.0
@export var lose_sight_time: float = 4.0
@export var icon_color: Color = Color(1.0, 0.2, 0.2)

var _lost_timer: float = 0.0
var _cooldown: float = 0.0


func enter() -> void:
	_lost_timer = 0.0
	_cooldown = shoot_cooldown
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
	var distance: float = absf(offset.x)
	enemy.face_toward_x(offset.x)
	if tracking and distance <= melee_range and absf(offset.y) <= attack_height_tolerance:
		transition_requested.emit(&"Attack")
		return
	_cooldown -= delta
	if enemy.can_see_target and _cooldown <= 0.0:
		transition_requested.emit(&"Shoot")
		return

	var move_dir: float = 0.0
	if not tracking:
		move_dir = signf(offset.x) if distance > 6.0 else 0.0
	elif distance < min_distance:
		move_dir = -signf(offset.x)
	elif distance > max_distance:
		move_dir = signf(offset.x)
	enemy.move_toward_x(move_dir * move_speed, acceleration, delta)


func on_noise(origin: Vector2) -> void:
	enemy.last_seen_position = origin
	_lost_timer = 0.0
