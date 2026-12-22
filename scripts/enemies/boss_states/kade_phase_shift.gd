extends EnemyState
## A new phase begins: he roars (no damage taken) while the arena plays the phase dialogue.

@export var duration: float = 1.4
@export var friction: float = 1500.0
@export var roar_color: Color = Color(1.0, 0.3, 0.2)
@export var icon_color: Color = Color(1.0, 0.3, 0.2)

var _time: float = 0.0


func enter() -> void:
	_time = 0.0
	(enemy as BossKade).invulnerable = true
	enemy.state_color = roar_color
	enemy.set_alert_icon("!!", icon_color)
	GameFeel.shake(6.0, 0.5)


func exit() -> void:
	(enemy as BossKade).invulnerable = false
	enemy.state_color = enemy.body_color
	enemy.set_alert_icon("", Color.WHITE)


func physics_update(delta: float) -> void:
	_time += delta
	enemy.move_toward_x(0.0, friction, delta)
	if _time >= duration:
		transition_requested.emit(&"Approach")
