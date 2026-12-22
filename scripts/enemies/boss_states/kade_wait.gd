extends EnemyState
## Before the fight: stands still facing Hunt.

@export var friction: float = 1200.0


func enter() -> void:
	enemy.set_alert_icon("", Color.WHITE)
	enemy.state_color = enemy.body_color


func physics_update(delta: float) -> void:
	enemy.move_toward_x(0.0, friction, delta)
	if enemy.target != null:
		enemy.face_toward_x(enemy.target.global_position.x - enemy.global_position.x)
