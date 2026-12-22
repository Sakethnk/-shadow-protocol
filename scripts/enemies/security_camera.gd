class_name SecurityCamera
extends Node2D
## Wall-mounted camera. Sweeps its vision cone left and right and reports Hunt to SOVEREIGN.
## Can't be fought. Hunt avoids it by timing the sweep, crouching in a dark zone or hiding in a locker.
## Cameras with a hearing_radius turn to look at noises (a thrown noise coin) for distract_time seconds.

@export_group("Sweep")
## Centre of the sweep in degrees: 0 = right, 90 = straight down, 180 = left.
@export var sweep_center_degrees: float = 90.0
## How far the cone swings to each side of the centre.
@export var sweep_half_range_degrees: float = 40.0
@export var sweep_speed_degrees: float = 30.0
## Seconds the camera holds at each end of the sweep.
@export var end_pause_time: float = 0.8

@export_group("Detection")
## Awareness added per second while the camera sees Hunt.
@export var awareness_rate: float = 35.0
## Follow Hunt with the cone while he is in view.
@export var track_target: bool = true
@export var track_speed_degrees: float = 90.0

@export_group("Hearing")
## Noises within this distance make the camera look at them. 0 = the camera ignores noise.
@export var hearing_radius: float = 0.0
## Seconds the camera keeps looking at a noise before it resumes its sweep.
@export var distract_time: float = 4.0
## How far past the normal sweep the camera may turn to look at a noise.
@export var distract_extra_degrees: float = 60.0

@export_group("Look")
@export var lens_idle_color: Color = Color(0.3, 0.8, 0.4)
@export var lens_alarm_color: Color = Color(1.0, 0.2, 0.15)

@export_group("Nodes")
@export var vision: VisionCone
@export var lens: ColorRect

var sees_target: bool = false

var _angle: float = 0.0
var _sweep_dir: float = 1.0
var _pause_timer: float = 0.0
var _target: Player
var _distract_timer: float = 0.0
var _distract_angle: float = 0.0


func _ready() -> void:
	_angle = deg_to_rad(sweep_center_degrees)
	vision.direction = 1
	NoiseBus.noise_made.connect(_on_noise_made)


func _physics_process(delta: float) -> void:
	if _target == null:
		_target = get_tree().get_first_node_in_group(Player.GROUP) as Player
	sees_target = _target != null and _can_see(_target)
	if sees_target:
		SovereignAI.report_sighting(_target.global_position, awareness_rate * delta)
		_distract_timer = 0.0
		if track_target:
			_track(delta)
	elif _distract_timer > 0.0:
		_distract_timer -= delta
		_angle = move_toward(_angle, _distract_angle, deg_to_rad(track_speed_degrees) * delta)
	else:
		_sweep(delta)
	vision.aim_angle = _angle
	vision.alertness = 1.0 if sees_target else 0.0
	lens.color = lens_alarm_color if sees_target else lens_idle_color


func _can_see(player: Player) -> bool:
	if not player.is_targetable() or player.is_concealed_in_shadow():
		return false
	for point: Vector2 in player.get_sight_points():
		if vision.can_see_point(point):
			return true
	return false


func _sweep(delta: float) -> void:
	if _pause_timer > 0.0:
		_pause_timer -= delta
		return
	var center: float = deg_to_rad(sweep_center_degrees)
	var half: float = deg_to_rad(sweep_half_range_degrees)
	_angle += _sweep_dir * deg_to_rad(sweep_speed_degrees) * delta
	if absf(_angle - center) >= half:
		_angle = center + _sweep_dir * half
		_sweep_dir = -_sweep_dir
		_pause_timer = end_pause_time


func _track(delta: float) -> void:
	var to_target: float = (_target.get_sight_points()[0] - vision.global_position).angle()
	var center: float = deg_to_rad(sweep_center_degrees)
	var half: float = deg_to_rad(sweep_half_range_degrees)
	var wanted: float = clampf(center + angle_difference(center, to_target), center - half, center + half)
	_angle = move_toward(_angle, wanted, deg_to_rad(track_speed_degrees) * delta)


func _on_noise_made(origin: Vector2, _radius: float) -> void:
	if hearing_radius <= 0.0 or vision.global_position.distance_to(origin) > hearing_radius:
		return
	var center: float = deg_to_rad(sweep_center_degrees)
	var limit: float = deg_to_rad(sweep_half_range_degrees + distract_extra_degrees)
	var to_noise: float = (origin - vision.global_position).angle()
	_distract_angle = clampf(center + angle_difference(center, to_noise), center - limit, center + limit)
	_distract_timer = distract_time
