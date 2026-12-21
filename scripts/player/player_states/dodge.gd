extends PlayerState
## Dodge roll: low and fast, invincible for the first part of the roll.

@export var roll_speed: float = 420.0
@export var roll_time: float = 0.32
@export var invincibility_time: float = 0.22
## Sprite transparency while invincible.
@export_range(0.0, 1.0) var invincible_alpha: float = 0.4

var _time: float = 0.0


func enter() -> void:
	_time = 0.0
	player.face_input_direction()
	player.velocity.x = player.facing * roll_speed
	player.set_crouching(true)
	_set_invincible(true)


func exit() -> void:
	_set_invincible(false)
	player.set_crouching(false)


func physics_update(delta: float) -> void:
	_time += delta
	player.apply_gravity(delta)
	if _time >= invincibility_time:
		_set_invincible(false)

	if _time >= roll_time:
		if not player.can_stand():
			transition_requested.emit(&"Crouch")
		else:
			request_default_state()


func _set_invincible(value: bool) -> void:
	player.hurtbox.invincible = value
	player.sprite.modulate.a = invincible_alpha if value else 1.0
