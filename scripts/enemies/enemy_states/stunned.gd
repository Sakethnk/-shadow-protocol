extends EnemyState
## Dazed after a perfect block: stands still and can be hit freely, then resumes the chase.

@export var stun_time: float = 1.5
@export var friction: float = 1200.0
@export var stun_color: Color = Color(0.4, 0.55, 1.0)
@export var icon_color: Color = Color(0.6, 0.8, 1.0)

var _time: float = 0.0


func enter() -> void:
	_time = 0.0
	enemy.state_color = stun_color
	enemy.set_alert_icon("*", icon_color)


func exit() -> void:
	enemy.state_color = enemy.body_color


func physics_update(delta: float) -> void:
	_time += delta
	enemy.move_toward_x(0.0, friction, delta)
	if _time >= stun_time:
		transition_requested.emit(&"Chase")
