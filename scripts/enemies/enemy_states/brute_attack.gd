extends EnemyState
## The Brute's heavy two-hit swing: a long orange wind-up, the first swing, a short second wind-up,
## the second swing, then a long recovery (the best moment to hit him, ideally from behind).
## A perfect block of either swing stuns him.

@export var hitbox: Hitbox
@export var damage: float = 18.0
@export var knockback: float = 380.0
@export var windup_time: float = 0.85
## Pause between the first and second swing.
@export var second_windup_time: float = 0.4
@export var active_time: float = 0.15
@export var recovery_time: float = 0.9
@export var lunge_speed: float = 150.0
@export var friction: float = 1000.0
@export var windup_color: Color = Color(1.0, 0.55, 0.1)
@export var swings: int = 2

var _time: float = 0.0
var _swing: int = 0
var _active: bool = false


func _ready() -> void:
	hitbox.blocked.connect(_on_hitbox_blocked)


func enter() -> void:
	_time = 0.0
	_swing = 0
	_active = false
	enemy.state_color = windup_color


func exit() -> void:
	hitbox.deactivate()
	enemy.state_color = enemy.body_color


func physics_update(delta: float) -> void:
	_time += delta
	enemy.move_toward_x(0.0, friction, delta)
	var wait: float = windup_time if _swing == 0 else second_windup_time
	if not _active and _swing < swings and _time >= wait:
		_active = true
		_time = 0.0
		enemy.state_color = enemy.body_color
		enemy.velocity.x = enemy.facing * lunge_speed
		hitbox.activate(damage, knockback, enemy.facing)
	elif _active and _time >= active_time:
		_active = false
		_time = 0.0
		hitbox.deactivate()
		_swing += 1
		if _swing < swings:
			enemy.state_color = windup_color
	elif not _active and _swing >= swings and _time >= recovery_time:
		transition_requested.emit(&"Chase")


func _on_hitbox_blocked(perfect: bool) -> void:
	if perfect and not enemy.is_dead:
		transition_requested.emit(&"Stunned")
