extends PlayerState
## In the air and moving down. Coyote time and jump buffering are handled by player.wants_jump().
## Landing after falling far enough makes noise.

## Fall distance (px) that makes a noisy landing. A full jump on flat ground is about 130 px.
@export var landing_noise_height: float = 120.0
@export var landing_noise_radius: float = 250.0

var _start_y: float = 0.0


func enter() -> void:
	_start_y = player.global_position.y


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.move_horizontal(delta, player.run_speed, player.air_acceleration)

	if try_air_grapple():
		return
	if player.wants_jump():
		transition_requested.emit(&"Jump")
	elif player.is_on_floor():
		if player.global_position.y - _start_y >= landing_noise_height:
			NoiseBus.make_noise(player.global_position, landing_noise_radius)
		request_default_state()
