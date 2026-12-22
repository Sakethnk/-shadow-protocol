extends PlayerState
## Rising. Letting go of jump early cuts the upward speed for a short hop.

var _cut: bool = false


func enter() -> void:
	_cut = false
	player.start_jump()


func physics_update(delta: float) -> void:
	if not _cut and not Input.is_action_pressed("jump"):
		_cut = true
		player.velocity.y *= player.jump_cut_multiplier

	player.apply_gravity(delta)
	player.move_horizontal(delta, player.run_speed, player.air_acceleration)

	if try_air_grapple():
		return
	if player.velocity.y >= 0.0:
		transition_requested.emit(&"Fall")
