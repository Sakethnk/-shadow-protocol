extends EnemyState
## The Gunner takes aim: a red line shows for aim_time (the cue to dodge or take cover). It follows
## Hunt, then locks for the last lock_time, then fires one bullet along the line and returns to Chase.
## Hitting the Gunner while it aims cancels the shot.

@export var weapon: WeaponData
@export var laser: LaserSight
@export var bullet_scene: PackedScene
@export var muzzle_flash_scene: PackedScene
## Seconds the aim line shows before the shot.
@export var aim_time: float = 0.6
## Final part of aim_time where the line stops following Hunt.
@export var lock_time: float = 0.15
@export var recovery_time: float = 0.35
## Where the gun is, for a Gunner facing right.
@export var muzzle_offset: Vector2 = Vector2(16.0, -40.0)
## Hurtbox layers the bullet can hit (2 = player).
@export_flags_2d_physics var target_mask: int = 2
@export var aim_width: float = 1.5
@export var locked_width: float = 3.0
@export var friction: float = 1200.0

var _time: float = 0.0
var _fired: bool = false
var _direction: Vector2 = Vector2.RIGHT


func enter() -> void:
	_time = 0.0
	_fired = false
	_direction = _aim_at_target()


func exit() -> void:
	laser.hide_line()


func physics_update(delta: float) -> void:
	_time += delta
	enemy.move_toward_x(0.0, friction, delta)
	if _fired:
		if _time >= aim_time + recovery_time:
			transition_requested.emit(&"Chase")
		return
	var locked: bool = _time >= aim_time - lock_time
	if not locked:
		_direction = _aim_at_target()
	enemy.face_toward_x(_direction.x)
	laser.width = locked_width if locked else aim_width
	laser.show_line(_muzzle(), _direction)
	if _time >= aim_time:
		_fire()


func on_hurt() -> void:
	transition_requested.emit(&"Chase")


func _fire() -> void:
	_fired = true
	laser.hide_line()
	var origin: Vector2 = _muzzle()
	Bullet.spawn(bullet_scene, enemy.get_tree(), origin, _direction, weapon, target_mask)
	FlashEffect.spawn(muzzle_flash_scene, enemy.get_tree(), origin, _direction.angle())


func _muzzle() -> Vector2:
	return enemy.global_position + Vector2(muzzle_offset.x * enemy.facing, muzzle_offset.y)


func _aim_at_target() -> Vector2:
	if enemy.target == null:
		return Vector2(enemy.facing, 0.0)
	return (enemy.target.get_sight_points()[0] - _muzzle()).normalized()
