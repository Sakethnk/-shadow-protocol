extends PlayerState
## Running on the ground. Running makes footstep noise; holding walk moves slowly and silently.

## Seconds between noisy footsteps while running.
@export var footstep_interval: float = 0.35
@export var run_noise_radius: float = 250.0

var _step_timer: float = 0.0


func allows_prompts() -> bool:
	return true


func enter() -> void:
	_step_timer = footstep_interval * 0.5


func physics_update(delta: float) -> void:
	var walking: bool = Input.is_action_pressed("walk")
	var speed: float = player.walk_speed if walking else player.run_speed
	player.apply_gravity(delta)
	player.move_horizontal(delta, speed, player.acceleration)
	_update_footsteps(delta, walking)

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
	elif is_zero_approx(player.get_move_input()):
		transition_requested.emit(&"Idle")


func _update_footsteps(delta: float, walking: bool) -> void:
	if walking or absf(player.velocity.x) <= player.walk_speed:
		return
	_step_timer -= delta
	if _step_timer <= 0.0:
		_step_timer = footstep_interval
		NoiseBus.make_noise(player.global_position, run_noise_radius)
