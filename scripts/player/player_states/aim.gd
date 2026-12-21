extends PlayerState
## Holding aim: Hunt moves slower, shows a laser sight and faces where he aims.
## Fire shoots (hold fire for automatic weapons). Release aim to stop. Jump and dodge still work.
## Keyboard aiming (U): A/D walk and turn Hunt, W/S tilt the aim up and down.


func enter() -> void:
	player.reset_key_aim()
	player.weapons.set_aiming(true)


func exit() -> void:
	player.weapons.set_aiming(false)


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	var input: float = player.get_move_input()
	var rate: float = player.deceleration if is_zero_approx(input) else player.acceleration
	player.velocity.x = move_toward(player.velocity.x, input * player.aim_speed, rate * delta)

	if player.is_key_aiming():
		player.face_input_direction()
		player.update_key_aim(delta)
	var direction: Vector2 = player.get_aim_direction()
	if not player.is_key_aiming() and absf(direction.x) > 0.05:
		player.facing = 1 if direction.x > 0.0 else -1
	player.weapons.aim(direction)
	var wants_fire: bool = Input.is_action_pressed("fire") if player.weapons.is_automatic() \
			else player.consume_action(&"fire")
	if wants_fire:
		player.weapons.try_fire(direction)

	if not Input.is_action_pressed("aim") or not player.weapons.has_weapon():
		request_default_state()
	elif player.wants_jump():
		transition_requested.emit(&"Jump")
	elif not player.is_on_floor():
		transition_requested.emit(&"Fall")
	elif player.consume_action(&"dodge"):
		transition_requested.emit(&"Dodge")
