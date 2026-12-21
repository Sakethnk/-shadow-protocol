class_name FlashEffect
extends Node2D
## Short burst used for muzzle flashes and bullet impacts: a bright disc plus a few sparks
## that fade out, then it frees itself. Points along its rotation.

@export var duration: float = 0.08
@export var radius: float = 5.0
@export var color: Color = Color(1.0, 0.85, 0.4)
@export var spark_count: int = 4
@export var spark_length: float = 10.0
## Sparks fly within this angle either side of the facing direction.
@export var spark_spread_degrees: float = 30.0

var _time: float = 0.0
var _spark_angles: PackedFloat32Array = PackedFloat32Array()


static func spawn(scene: PackedScene, tree: SceneTree, point: Vector2, angle: float) -> void:
	var effect: Node2D = scene.instantiate() as Node2D
	effect.global_position = point
	effect.rotation = angle
	tree.current_scene.add_child(effect)


func _ready() -> void:
	var spread: float = deg_to_rad(spark_spread_degrees)
	for i: int in spark_count:
		_spark_angles.append(randf_range(-spread, spread))


func _process(delta: float) -> void:
	_time += delta
	if _time >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = _time / duration
	var faded: Color = Color(color, color.a * (1.0 - t))
	draw_circle(Vector2.ZERO, radius * (1.0 - t * 0.5), faded)
	for angle: float in _spark_angles:
		var dir: Vector2 = Vector2.from_angle(angle)
		draw_line(dir * radius * 0.5, dir * (radius + spark_length * (0.4 + t)), faded, 1.5)
