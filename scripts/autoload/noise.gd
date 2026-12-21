extends Node
## Autoload "NoiseBus" (not "Noise": that name is a built-in Godot class): anything can make a noise; enemies listen to noise_made.
## Also spawns a faint expanding ring so the player can learn how far sounds carry.

signal noise_made(origin: Vector2, radius: float)

const RING_SCENE: PackedScene = preload("res://scenes/effects/noise_ring.tscn")

## Turn off to hide the rings (e.g. on a harder difficulty).
var show_rings: bool = true


func make_noise(origin: Vector2, radius: float) -> void:
	noise_made.emit(origin, radius)
	if not show_rings or get_tree().current_scene == null:
		return
	var ring: NoiseRing = RING_SCENE.instantiate() as NoiseRing
	ring.radius = radius
	ring.position = origin
	get_tree().current_scene.add_child(ring)
