class_name EnemyStateMachine
extends Node
## Runs one EnemyState at a time. States ask to switch by emitting transition_requested.

signal state_changed(state_name: StringName)

@export var initial_state: EnemyState

var current_state: EnemyState
var _states: Dictionary[StringName, EnemyState] = {}


func setup(enemy: Enemy) -> void:
	for child: Node in get_children():
		var state: EnemyState = child as EnemyState
		if state == null:
			continue
		state.enemy = enemy
		state.transition_requested.connect(change_state)
		_states[child.name] = state
	current_state = initial_state
	current_state.enter()


func physics_update(delta: float) -> void:
	current_state.physics_update(delta)


func change_state(next_state: StringName) -> void:
	var next: EnemyState = _states.get(next_state)
	if next == null:
		push_warning("No enemy state named %s" % next_state)
		return
	current_state.exit()
	current_state = next
	current_state.enter()
	state_changed.emit(next_state)
