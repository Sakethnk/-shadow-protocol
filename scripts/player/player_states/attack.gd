extends PlayerState
## Light attack combo. Press light attack again during a hit to chain the next one (up to 3).

@export var hitbox: Hitbox
## One entry per combo hit.
@export var damage: Array[float] = [6.0, 6.0, 12.0]
## One entry per combo hit.
@export var knockback: Array[float] = [80.0, 80.0, 320.0]
## Forward push at the start of each hit.
@export var lunge_speed: float = 160.0
@export var lunge_friction: float = 1200.0
@export var startup_time: float = 0.06
@export var active_time: float = 0.08
@export var recovery_time: float = 0.18
## Longer recovery after the last hit of the combo.
@export var finisher_recovery_time: float = 0.3

var _hit_index: int = 0
var _time: float = 0.0
var _queued: bool = false


func enter() -> void:
	_hit_index = 0
	_start_hit()


func exit() -> void:
	hitbox.deactivate()


func physics_update(delta: float) -> void:
	_time += delta
	player.apply_gravity(delta)
	player.velocity.x = move_toward(player.velocity.x, 0.0, lunge_friction * delta)
	if player.consume_action(&"light_attack"):
		_queued = true

	var active_end: float = startup_time + active_time
	if _time >= startup_time and _time < active_end:
		if not hitbox.is_active():
			hitbox.activate(damage[_hit_index], knockback[_hit_index], player.facing)
	elif hitbox.is_active():
		hitbox.deactivate()

	var last_hit: bool = _hit_index >= damage.size() - 1
	var recovery: float = finisher_recovery_time if last_hit else recovery_time
	if _time >= active_end and _queued and not last_hit:
		_hit_index += 1
		_start_hit()
	elif _time >= active_end + recovery:
		request_default_state()


func _start_hit() -> void:
	_time = 0.0
	_queued = false
	player.face_input_direction()
	player.velocity.x = player.facing * lunge_speed
