extends EnemyState
## Crate throw (phase 2+): he hauls up a crate and hurls it high. A shadow on the floor shows where it
## will land, at the spot Hunt was standing.

@export var crate_scene: PackedScene
@export var windup_time: float = 0.7
@export var recovery_time: float = 0.6
@export var friction: float = 1500.0
@export var crate_prop: CanvasItem
@export var windup_color: Color = Color(0.95, 0.75, 0.35)

var _time: float = 0.0
var _thrown: bool = false


func enter() -> void:
	_time = 0.0
	_thrown = false
	enemy.state_color = windup_color
	crate_prop.visible = true


func exit() -> void:
	crate_prop.visible = false
	enemy.state_color = enemy.body_color


func physics_update(delta: float) -> void:
	_time += delta * (enemy as BossKade).speed_scale()
	enemy.move_toward_x(0.0, friction, delta)
	if not _thrown and _time >= windup_time:
		_thrown = true
		crate_prop.visible = false
		enemy.state_color = enemy.body_color
		_throw()
	if _time >= windup_time + recovery_time:
		transition_requested.emit(&"Approach")


func _throw() -> void:
	if enemy.target == null:
		return
	var crate: FallingCrate = crate_scene.instantiate() as FallingCrate
	crate.global_position = Vector2(enemy.target.global_position.x, enemy.global_position.y)
	enemy.get_parent().add_child(crate)
