class_name NoiseCoin
extends Node2D
## A thrown coin. Flies in an arc, and where it lands it makes a noise that guards (and cameras
## that can hear) turn toward. Raycasts each frame so it never passes through thin walls.

@export var gravity: float = 1400.0
## How far the clink carries. Guards inside this radius come to look.
@export var noise_radius: float = 500.0
@export_flags_2d_physics var world_mask: int = 1
## Seconds the coin stays on the floor after landing, then fades.
@export var linger_time: float = 1.5
@export var max_flight_time: float = 3.0
@export var color: Color = Color(1.0, 0.85, 0.3)
@export var radius: float = 3.0

var velocity: Vector2 = Vector2.ZERO

var _landed: bool = false
var _time: float = 0.0


## Creates a coin in the current scene and throws it.
static func spawn(scene: PackedScene, tree: SceneTree, origin: Vector2, start_velocity: Vector2) -> NoiseCoin:
	var coin: NoiseCoin = scene.instantiate() as NoiseCoin
	coin.global_position = origin
	coin.velocity = start_velocity
	tree.current_scene.add_child(coin)
	return coin


func _physics_process(delta: float) -> void:
	_time += delta
	if _landed:
		modulate.a = clampf(1.0 - (_time - linger_time), 0.0, 1.0)
		if modulate.a <= 0.0:
			queue_free()
		return
	velocity.y += gravity * delta
	var step: Vector2 = velocity * delta
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters2D.create(
			global_position, global_position + step, world_mask))
	if not hit.is_empty():
		var normal: Vector2 = hit["normal"]
		global_position = hit["position"] + normal * radius
		if normal.y < -0.5 or _time >= max_flight_time:
			_land()
		else:
			velocity = velocity.bounce(normal) * 0.4  # Hit a wall: drop down beside it.
		return
	global_position += step
	if _time >= max_flight_time:
		_land()


func _land() -> void:
	_landed = true
	_time = 0.0
	NoiseBus.make_noise(global_position, noise_radius)


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
