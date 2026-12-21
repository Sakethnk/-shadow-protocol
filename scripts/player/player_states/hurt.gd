extends PlayerState
## Knocked back after taking a hit. No control until the stun ends.

@export var stun_time: float = 0.35
@export var knockback_friction: float = 900.0
@export var hurt_color: Color = Color(0.9, 0.25, 0.25)

var _time: float = 0.0


func enter() -> void:
	_time = 0.0
	player.sprite.color = hurt_color


func exit() -> void:
	player.sprite.color = player.body_color


func physics_update(delta: float) -> void:
	_time += delta
	player.apply_gravity(delta)
	player.velocity.x = move_toward(player.velocity.x, 0.0, knockback_friction * delta)
	if _time >= stun_time:
		request_default_state()
