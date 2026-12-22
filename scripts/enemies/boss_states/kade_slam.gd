extends EnemyState
## Ground slam: he crouches, leaps and smashes the container roof, sending a shockwave along the
## floor in both directions. Hunt must jump over it.

@export var shockwave_scene: PackedScene
@export var windup_time: float = 0.6
@export var leap_velocity: float = 520.0
@export var recovery_time: float = 0.7
@export var friction: float = 1500.0
@export var windup_color: Color = Color(1.0, 0.8, 0.2)
@export var crouch_height: float = 70.0

enum Step { WINDUP, AIR, RECOVER }

var _step: Step = Step.WINDUP
var _time: float = 0.0
var _height: float = 0.0


func enter() -> void:
	_step = Step.WINDUP
	_time = 0.0
	_height = -enemy.sprite.offset_top
	enemy.state_color = windup_color
	enemy.sprite.offset_top = -crouch_height


func exit() -> void:
	enemy.sprite.offset_top = -_height
	enemy.state_color = enemy.body_color


func physics_update(delta: float) -> void:
	_time += delta * (enemy as BossKade).speed_scale()
	match _step:
		Step.WINDUP:
			enemy.move_toward_x(0.0, friction, delta)
			if _time >= windup_time:
				_step = Step.AIR
				_time = 0.0
				enemy.sprite.offset_top = -_height
				enemy.velocity.y = -leap_velocity
				enemy.velocity.x = 0.0
		Step.AIR:
			if _time > 0.1 and enemy.is_on_floor():
				_land()
		Step.RECOVER:
			enemy.move_toward_x(0.0, friction, delta)
			if _time >= recovery_time:
				transition_requested.emit(&"Approach")


func _land() -> void:
	_step = Step.RECOVER
	_time = 0.0
	enemy.state_color = enemy.body_color
	GameFeel.shake(7.0, 0.3)
	for direction: int in [-1, 1]:
		var wave: Shockwave = shockwave_scene.instantiate() as Shockwave
		wave.direction = direction
		wave.global_position = enemy.global_position
		enemy.get_parent().add_child(wave)
