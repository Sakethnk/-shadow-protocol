class_name DockLight
extends Node2D
## A dock lamp: an orange PointLight2D on a pole that flickers now and then. During an alarm it turns
## red and pulses. The mission calls set_alarm() on every lamp through the "dock_lights" group.

const GROUP: StringName = &"dock_lights"

@export var light: PointLight2D
@export var bulb: CanvasItem
@export var normal_color: Color = Color(1.0, 0.65, 0.3)
@export var alarm_color: Color = Color(1.0, 0.15, 0.1)
@export var energy: float = 1.1
## Average seconds between flickers (0 = never flickers).
@export var flicker_interval: float = 4.0
@export var flicker_time: float = 0.25
@export var alarm_pulse_speed: float = 5.0

var _alarm: bool = false
var _flicker_left: float = 0.0
var _next_flicker: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_next_flicker = randf_range(0.5, flicker_interval * 2.0)
	_apply_color()


func set_alarm(on: bool) -> void:
	_alarm = on
	_apply_color()


func _process(delta: float) -> void:
	_time += delta
	if _alarm:
		light.energy = energy * (0.6 + 0.4 * sin(_time * alarm_pulse_speed))
		return
	if flicker_interval <= 0.0:
		return
	if _flicker_left > 0.0:
		_flicker_left -= delta
		light.energy = energy * (0.15 if randf() < 0.5 else 0.8)
		if _flicker_left <= 0.0:
			light.energy = energy
		return
	_next_flicker -= delta
	if _next_flicker <= 0.0:
		_flicker_left = flicker_time
		_next_flicker = randf_range(flicker_interval * 0.5, flicker_interval * 1.5)


func _apply_color() -> void:
	var color: Color = alarm_color if _alarm else normal_color
	light.color = color
	light.energy = energy
	bulb.modulate = color
