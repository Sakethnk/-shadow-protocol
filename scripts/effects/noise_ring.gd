class_name NoiseRing
extends Node2D
## A faint ring that grows to the noise radius and fades out, then frees itself.

@export var duration: float = 0.5
@export var color: Color = Color(1.0, 1.0, 1.0, 0.35)
@export var line_width: float = 2.0

var radius: float = 250.0
var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	if _time >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = _time / duration
	draw_arc(Vector2.ZERO, radius * t, 0.0, TAU, 64, Color(color, color.a * (1.0 - t)), line_width)
