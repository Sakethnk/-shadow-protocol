extends PlayerState
## Standing still on the ground.


func allows_prompts() -> bool:
	return true


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.move_horizontal(delta, player.run_speed, player.acceleration)

	if player.wants_jump():
		transition_requested.emit(&"Jump")
		return
	if not player.is_on_floor():
		transition_requested.emit(&"Fall")
		return
	var action: StringName = ground_action()
	if action != &"":
		transition_requested.emit(action)
	elif Input.is_action_pressed("crouch"):
		transition_requested.emit(&"Crouch")
	elif not is_zero_approx(player.get_move_input()):
		transition_requested.emit(&"Run")
