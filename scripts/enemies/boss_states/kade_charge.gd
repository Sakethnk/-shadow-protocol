extends EnemyState
## Charge: a visible wind-up (he glows and steps back), then he rushes in a straight line.
## If he slams into the container's end wall he is stunned (the main chance to hurt him).
## Hitting Hunt stops the charge; a perfect block opens his guard.

@export var hitbox: Hitbox
@export var damage: float = 20.0
@export var knockback: float = 520.0
@export var windup_time: float = 0.9
@export var charge_speed: float = 520.0
@export var max_charge_time: float = 2.5
@export var recovery_time: float = 0.6
@export var backstep_speed: float = 60.0
@export var acceleration: float = 3000.0
@export var windup_color: Color = Color(1.0, 0.55, 0.1)
@export var icon_color: Color = Color(1.0, 0.6, 0.2)

enum Step { WINDUP, CHARGE, RECOVER }

var _step: Step = Step.WINDUP
var _time: float = 0.0


func _ready() -> void:
	hitbox.blocked.connect(_on_blocked)
	hitbox.hit_landed.connect(_on_hit_landed.unbind(1))


func enter() -> void:
	_step = Step.WINDUP
	_time = 0.0
	enemy.state_color = windup_color
	enemy.set_alert_icon("!", icon_color)
	if enemy.target != null:
		enemy.face_toward_x(enemy.target.global_position.x - enemy.global_position.x)


func exit() -> void:
	hitbox.deactivate()
	enemy.state_color = enemy.body_color
	enemy.set_alert_icon("", Color.WHITE)


func physics_update(delta: float) -> void:
	var boss: BossKade = enemy as BossKade
	_time += delta * boss.speed_scale()
	match _step:
		Step.WINDUP:
			enemy.move_toward_x(-enemy.facing * backstep_speed, acceleration, delta)
			if _time >= windup_time:
				_step = Step.CHARGE
				_time = 0.0
				enemy.state_color = enemy.body_color
				enemy.set_alert_icon("", Color.WHITE)
				hitbox.activate(damage, knockback, enemy.facing)
		Step.CHARGE:
			enemy.velocity.x = enemy.facing * charge_speed * boss.speed_scale()
			if enemy.is_on_wall() and _time > 0.1:
				GameFeel.shake(8.0, 0.35)
				transition_requested.emit(&"Stunned")
			elif _time >= max_charge_time:
				_recover()
		Step.RECOVER:
			enemy.move_toward_x(0.0, acceleration * 0.5, delta)
			if _time >= recovery_time:
				transition_requested.emit(&"Approach")


func _recover() -> void:
	_step = Step.RECOVER
	_time = 0.0
	hitbox.deactivate()


func _on_hit_landed() -> void:
	if _step == Step.CHARGE:
		_recover()


func _on_blocked(perfect: bool) -> void:
	if perfect and not enemy.is_dead:
		transition_requested.emit(&"GuardOpen")
	elif _step == Step.CHARGE:
		_recover()
