extends EnemyState
## Guard open: stunned after hitting the wall (long) or rocked by a perfect block (short).
## He takes full damage while in this state.

@export var duration: float = 2.5
@export var friction: float = 1200.0
@export var stun_color: Color = Color(0.4, 0.55, 1.0)
@export var icon: String = "* *"
@export var icon_color: Color = Color(0.6, 0.8, 1.0)

var _time: float = 0.0


func enter() -> void:
	_time = 0.0
	(enemy as BossKade).guard_open = true
	enemy.state_color = stun_color
	enemy.set_alert_icon(icon, icon_color)


func exit() -> void:
	(enemy as BossKade).guard_open = false
	enemy.state_color = enemy.body_color
	enemy.set_alert_icon("", Color.WHITE)


func physics_update(delta: float) -> void:
	_time += delta
	enemy.move_toward_x(0.0, friction, delta)
	if _time >= duration:
		transition_requested.emit(&"Approach")
