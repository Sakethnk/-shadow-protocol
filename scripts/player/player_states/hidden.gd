extends PlayerState
## Inside a locker: invisible, can't be seen or hit. Press interact again to step out,
## or to grab a guard walking right past the locker.

var _locker: Locker


func allows_prompts() -> bool:
	return true


func enter() -> void:
	_locker = player.interactor.locker
	player.velocity = Vector2.ZERO
	player.hidden_in_locker = true
	player.hurtbox.invincible = true
	player.sprite.visible = false
	if _locker != null:
		player.global_position.x = _locker.global_position.x
		_locker.set_occupied(true)


func exit() -> void:
	player.hidden_in_locker = false
	player.hurtbox.invincible = false
	player.sprite.visible = true
	if _locker != null:
		_locker.set_occupied(false)
	_locker = null


func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.velocity.x = 0.0
	if player.consume_action(&"interact"):
		if player.interactor.takedown_target != null:
			player.takedown_from_locker = true
			transition_requested.emit(&"Takedown")
		else:
			request_default_state()
