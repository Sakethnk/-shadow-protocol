extends PlayerState
## Heavy attack: slow wind-up, then one big lunging hit.

@export var hitbox: Hitbox
@export var damage: float = 25.0
@export var knockback: float = 480.0
@export var lunge_speed: float = 280.0
@export var lunge_friction: float = 1400.0
@export var startup_time: float = 0.28
@export var active_time: float = 0.1
@export var recovery_time: float = 0.35
## Body colour during the wind-up, so you can see the attack coming.
@export var windup_color: Color = Color(0.55, 0.35, 0.95)

var _time: float = 0.0
var _swung: bool = false


func enter() -> void:
	_time = 0.0
	_swung = false
	player.face_input_direction()
	player.sprite.color = windup_color


func exit() -> void:
	hitbox.deactivate()
	player.sprite.color = player.body_color


func physics_update(delta: float) -> void:
	_time += delta
	player.apply_gravity(delta)
	player.velocity.x = move_toward(player.velocity.x, 0.0, lunge_friction * delta)

	if not _swung and _time >= startup_time:
		_swung = true
		player.sprite.color = player.body_color
		player.velocity.x = player.facing * lunge_speed
		hitbox.activate(damage, knockback, player.facing)
	elif hitbox.is_active() and _time >= startup_time + active_time:
		hitbox.deactivate()

	if _time >= startup_time + active_time + recovery_time:
		request_default_state()
