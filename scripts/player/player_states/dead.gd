extends PlayerState
## Knocked out. Lies still, then respawns at the start of the room.

@export var respawn_delay: float = 1.5
@export var knockback_friction: float = 900.0
@export var dead_color: Color = Color(0.25, 0.25, 0.3)

var _time: float = 0.0


func enter() -> void:
	_time = 0.0
	player.hurtbox.invincible = true
	player.sprite.color = dead_color
	player.set_crouching(true)


func exit() -> void:
	player.hurtbox.invincible = false
	player.sprite.color = player.body_color
	player.set_crouching(false)


func physics_update(delta: float) -> void:
	_time += delta
	player.apply_gravity(delta)
	player.velocity.x = move_toward(player.velocity.x, 0.0, knockback_friction * delta)
	if _time >= respawn_delay:
		player.respawn()
		transition_requested.emit(&"Idle")
