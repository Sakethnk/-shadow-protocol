extends PlayerState
## Silent takedown from behind: Hunt grabs the guard, both freeze briefly, then the guard drops unconscious.
## Tells SOVEREIGN which kind of spot it was done from, so it can learn Hunt's habits.

const KIND_BEHIND: StringName = &"behind"
const KIND_LOCKER: StringName = &"locker"
const KIND_SHADOW: StringName = &"shadow"

## Seconds both freeze. The guard is told the same duration.
@export var duration: float = 0.6
## How far behind the guard Hunt snaps to.
@export var snap_distance: float = 22.0
@export var drop_shake_strength: float = 2.0
@export var drop_shake_duration: float = 0.1

var _time: float = 0.0
var _target: Enemy


func enter() -> void:
	_time = 0.0
	_target = player.interactor.takedown_target
	player.velocity = Vector2.ZERO
	player.hurtbox.invincible = true
	var kind: StringName = _takedown_kind()
	player.takedown_from_locker = false
	if _target == null:
		return
	SovereignAI.register_takedown(kind)
	var side: int = 1 if player.global_position.x >= _target.global_position.x else -1
	player.global_position.x = _target.global_position.x + side * snap_distance
	player.facing = -side
	_target.take_down(duration)


func _takedown_kind() -> StringName:
	if player.takedown_from_locker:
		return KIND_LOCKER
	if player.is_in_shadow():
		return KIND_SHADOW
	return KIND_BEHIND


func exit() -> void:
	player.hurtbox.invincible = false
	_target = null


func physics_update(delta: float) -> void:
	_time += delta
	player.apply_gravity(delta)
	player.velocity.x = 0.0
	if _target == null or _time >= duration:
		GameFeel.shake(drop_shake_strength, drop_shake_duration)
		request_default_state()
