class_name FallingCrate
extends Node2D
## A crate Kade throws. Its shadow grows on the floor where it will land (the warning), then it drops
## and hits anything under it. Place it on the floor at the landing spot.

@export var hitbox: Hitbox
@export var shadow: CanvasItem
@export var crate: Node2D
@export var warning_time: float = 1.0
@export var fall_time: float = 0.25
@export var fall_height: float = 420.0
@export var hit_time: float = 0.12
@export var linger_time: float = 0.5
@export var damage: float = 18.0
@export var knockback: float = 260.0

var _time: float = 0.0
var _landed: bool = false


func _ready() -> void:
	crate.position.y = -fall_height
	crate.visible = false
	shadow.scale = Vector2(0.3, 1.0)


func _physics_process(delta: float) -> void:
	_time += delta
	if _time < warning_time:
		shadow.scale.x = lerpf(0.3, 1.0, _time / warning_time)
		return
	var falling: float = (_time - warning_time) / fall_time
	if falling < 1.0:
		crate.visible = true
		crate.position.y = lerpf(-fall_height, 0.0, falling * falling)
		return
	if not _landed:
		_landed = true
		crate.position.y = 0.0
		shadow.visible = false
		GameFeel.shake(5.0, 0.2)
		hitbox.activate(damage, knockback, 1)
	var after: float = _time - warning_time - fall_time
	if after >= hit_time and hitbox.is_active():
		hitbox.deactivate()
	crate.modulate.a = clampf(1.0 - (after - linger_time) * 3.0, 0.0, 1.0)
	if crate.modulate.a <= 0.0:
		queue_free()
