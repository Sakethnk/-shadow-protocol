class_name StateMachine
extends Node
## Runs one PlayerState at a time. States ask to switch by emitting transition_requested.

signal state_changed(state_name: StringName)

@export var initial_state: PlayerState

var current_state: PlayerState
var _states: Dictionary[StringName, PlayerState] = {}


func setup(player: Player) -> void:
	for child: Node in get_children():
		var state: PlayerState = child as PlayerState
		if state == null:
			continue
		state.player = player
		state.transition_requested.connect(change_state)
		_states[child.name] = state
	current_state = initial_state
	current_state.enter()


func physics_update(delta: float) -> void:
	current_state.physics_update(delta)


## Switches state. Switching to the current state restarts it (e.g. getting hit again while in Hurt).
func change_state(next_state: StringName) -> void:
	var next: PlayerState = _states.get(next_state)
	if next == null:
		push_warning("No player state named %s" % next_state)
		return
	current_state.exit()
	current_state = next
	current_state.enter()
	state_changed.emit(next_state)
