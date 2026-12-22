extends EnemyState
## Cybernetic arm punch when Hunt is close: a short wind-up, one heavy hit, recovery.
## A perfect block opens his guard.

@export var hitbox: Hitbox
@export var damage: float = 16.0
@export var knockback: float = 420.0
@export var windup_time: float = 0.5
@export var active_time: float = 0.14
@export var recovery_time: float = 0.55
@export var lunge_speed: float = 140.0
@export var friction: float = 1200.0
@export var windup_color: Color = Color(1.0, 0.7, 0.3)

var _time: float = 0.0
var _swung: bool = false


func _ready() -> void:
	hitbox.blocked.connect(_on_blocked)


func enter() -> void:
	_time = 0.0
	_swung = false
	enemy.state_color = windup_color


func exit() -> void:
	hitbox.deactivate()
	enemy.state_color = enemy.body_color


func physics_update(delta: float) -> void:
	_time += delta * (enemy as BossKade).speed_scale()
	enemy.move_toward_x(0.0, friction, delta)
	if not _swung and _time >= windup_time:
		_swung = true
		enemy.state_color = enemy.body_color
		enemy.velocity.x = enemy.facing * lunge_speed
		hitbox.activate(damage, knockback, enemy.facing)
	elif hitbox.is_active() and _time >= windup_time + active_time:
		hitbox.deactivate()
	if _time >= windup_time + active_time + recovery_time:
		transition_requested.emit(&"Approach")


func _on_blocked(perfect: bool) -> void:
	if perfect and not enemy.is_dead:
		transition_requested.emit(&"GuardOpen")
