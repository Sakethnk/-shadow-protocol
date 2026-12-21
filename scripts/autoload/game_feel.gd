extends Node
## Autoload "GameFeel": hit-stop (a brief freeze) and screen shake.
## Runs on real time, so it keeps working while the game is frozen.

var _stopped: bool = false
var _stop_until_ms: int = 0
var _shake_strength: float = 0.0
var _shake_start_ms: int = 0
var _shake_duration_ms: int = 1


func hit_stop(frames: int) -> void:
	if frames <= 0:
		return
	var duration_ms: int = roundi(frames * 1000.0 / Engine.physics_ticks_per_second)
	_stop_until_ms = maxi(_stop_until_ms, Time.get_ticks_msec() + duration_ms)
	_stopped = true
	Engine.time_scale = 0.0


func shake(strength: float, duration: float) -> void:
	_shake_strength = strength
	_shake_start_ms = Time.get_ticks_msec()
	_shake_duration_ms = maxi(roundi(duration * 1000.0), 1)


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	if _stopped and now >= _stop_until_ms:
		_stopped = false
		Engine.time_scale = 1.0

	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera == null:
		return
	var remaining: float = 1.0 - float(now - _shake_start_ms) / _shake_duration_ms
	if remaining > 0.0:
		var jitter := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
		camera.offset = jitter * _shake_strength * remaining
	else:
		camera.offset = Vector2.ZERO
