class_name Hitbox
extends Area2D
## Damages Hurtboxes while active; each target is hit once per activation.
## Place it on the right side of its owner: it mirrors itself when the owner faces left.

signal hit_landed(hurtbox: Hurtbox)
## Emitted by the defender when this hit is blocked, so the attacker can react (e.g. get stunned).
signal blocked(perfect: bool)

@export var hit_stop_frames: int = 4
@export var shake_strength: float = 3.0
@export var shake_duration: float = 0.12

var damage: float = 0.0
var knockback: float = 0.0
var direction: int = 1
## For the mission rating: "melee", "lethal" or "tranquilizer". Bullets set it from their weapon.
var method: StringName = &"melee"
## Above 0: a tranquilizer hit. No damage; the target is knocked out this many seconds later.
var tranquilize_time: float = 0.0

var _active: bool = false
var _already_hit: Array[Hurtbox] = []
var _base_x: float = 0.0


func _ready() -> void:
	_base_x = absf(position.x)
	monitorable = false
	area_entered.connect(_on_area_entered)
	deactivate()


func activate(new_damage: float, new_knockback: float, new_direction: int) -> void:
	damage = new_damage
	knockback = new_knockback
	direction = new_direction
	position.x = _base_x * direction
	_already_hit.clear()
	_active = true
	visible = true
	set_deferred("monitoring", true)


func deactivate() -> void:
	_active = false
	visible = false
	set_deferred("monitoring", false)


func is_active() -> bool:
	return _active


func report_block(perfect: bool) -> void:
	blocked.emit(perfect)


func _on_area_entered(area: Area2D) -> void:
	var target: Hurtbox = area as Hurtbox
	if not _active or target == null or target in _already_hit:
		return
	_already_hit.append(target)
	if target.receive_hit(self):
		GameFeel.hit_stop(hit_stop_frames)
		GameFeel.shake(shake_strength, shake_duration)
		hit_landed.emit(target)
