extends PlayerState
## Crouched: shorter hitbox, slower movement. Stays crouched while something is overhead.


func allows_prompts() -> bool:
	return true


func enter() -> void:
	player.set_crouching(true)


func exit() -> void:
	player.set_crouching(false)


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.move_horizontal(delta, player.crouch_speed, player.acceleration)

	if not player.can_stand():
		return
	if player.wants_jump():
		transition_requested.emit(&"Jump")
		return
	if not player.is_on_floor():
		transition_requested.emit(&"Fall")
		return
	var action: StringName = ground_action()
	if action != &"":
		transition_requested.emit(action)
	elif not Input.is_action_pressed("crouch"):
		request_default_state()
