extends EnemyState
## "!" — spotted Hunt. Freezes for a moment (gives the player a beat to react), then chases.

@export var reaction_time: float = 0.4
@export var acceleration: float = 1200.0
@export var icon_color: Color = Color(1.0, 0.2, 0.2)

var _time: float = 0.0


func enter() -> void:
	_time = 0.0
	enemy.seen_time = enemy.alert_time
	# last_seen_position was set by whatever caused the alert (sighting, hit, body found).
	if enemy.can_see_target or enemy.is_target_close():
		MissionStats.record_detection()
	enemy.set_alert_icon("!", icon_color)


func physics_update(delta: float) -> void:
	_time += delta
	enemy.face_toward_x(enemy.last_seen_position.x - enemy.global_position.x)
	enemy.move_toward_x(0.0, acceleration, delta)
	if _time >= reaction_time:
		transition_requested.emit(&"Chase")
