extends EnemyState
## Grabbed from behind by Hunt: frozen for the takedown, then drops unconscious (Dead).

@export var grabbed_color: Color = Color(0.6, 0.25, 0.45)

var _time: float = 0.0


func enter() -> void:
	_time = 0.0
	enemy.velocity = Vector2.ZERO
	enemy.state_color = grabbed_color
	enemy.set_alert_icon("", Color.WHITE)
	enemy.set_prompt("")


func physics_update(delta: float) -> void:
	_time += delta
	enemy.velocity.x = 0.0
	if _time >= enemy.takedown_duration:
		transition_requested.emit(&"Dead")
