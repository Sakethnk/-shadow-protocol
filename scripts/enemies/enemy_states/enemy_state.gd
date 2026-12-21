class_name EnemyState
extends Node
## Base class for enemy states. Emit transition_requested with a sibling state's node name.

@warning_ignore("unused_signal")
signal transition_requested(next_state: StringName)

var enemy: Enemy


func enter() -> void:
	pass


func exit() -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


## True in calm states (Patrol, Suspicious): the enemy can be taken down and notices bodies.
func is_unaware() -> bool:
	return false


## Called when the enemy takes a hit and survives. Unaware states override this to become Alert.
func on_hurt() -> void:
	pass


## Called when the enemy hears a noise within its radius.
func on_noise(_origin: Vector2) -> void:
	pass
