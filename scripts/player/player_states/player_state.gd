class_name PlayerState
extends Node
## Base class for player states. Emit transition_requested with a sibling state's node name.

@warning_ignore("unused_signal")
signal transition_requested(next_state: StringName)

var player: Player


func enter() -> void:
	pass


func exit() -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


## Return true if this state dealt with the hit itself (e.g. Block). Otherwise the player takes it.
func handle_hit(_hitbox: Hitbox) -> bool:
	return false


## True if interaction prompts ("E" above a guard or locker) should show in this state.
func allows_prompts() -> bool:
	return false


## Combat and stealth actions that can start from the ground. Returns the state to switch to, or &"".
func ground_action() -> StringName:
	if player.consume_action(&"dodge"):
		return &"Dodge"
	if player.consume_action(&"light_attack"):
		return &"Attack"
	if player.consume_action(&"heavy_attack"):
		return &"HeavyAttack"
	if player.consume_action(&"gadget"):
		player.gadgets.try_throw()
	if player.consume_action(&"interact"):
		if player.interactor.interactable is GrapplePoint:
			return &"Grapple"
		if player.interactor.takedown_target != null:
			return &"Takedown"
		if player.interactor.locker != null:
			return &"Hidden"
		if player.interactor.interactable != null:
			player.interactor.interactable.interact()
			return &""
	if Input.is_action_pressed("interact") and player.interactor.body != null:
		return &"Drag"
	if Input.is_action_pressed("aim") and player.weapons.has_weapon() and player.can_stand():
		return &"Aim"
	if Input.is_action_pressed("block"):
		return &"Block"
	return &""


## In the air: interact next to a grapple point grapples to it. Returns true if it did.
func try_air_grapple() -> bool:
	if player.interactor.interactable is GrapplePoint and player.consume_action(&"interact"):
		transition_requested.emit(&"Grapple")
		return true
	return false


## Go back to Fall, Run or Idle, whichever fits right now.
func request_default_state() -> void:
	if not player.is_on_floor():
		transition_requested.emit(&"Fall")
	elif not is_zero_approx(player.get_move_input()):
		transition_requested.emit(&"Run")
	else:
		transition_requested.emit(&"Idle")
