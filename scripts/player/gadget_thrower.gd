class_name GadgetThrower
extends Node2D
## Agent Hunt's gadgets. For now the noise coin: press gadget (Q / RB) to throw one in an arc
## the way Hunt faces. Charges live in GameState.gadget_charges (saved with checkpoints).
## The player's ground states call try_throw(); the HUD listens to charges_changed.

signal charges_changed(gadget_id: String, charges: int)
## A throw couldn't happen; reason is HUD text from data/ui_text.json.
signal action_refused(reason: String)

const COIN: String = "noise_coin"

@export var player: Player
@export var coin_scene: PackedScene
## Throw speed and angle above horizontal (degrees). About 230 px on flat ground.
@export var throw_speed: float = 520.0
@export var throw_angle_degrees: float = 40.0
## Crouching throws a short, low lob.
@export var crouch_throw_speed: float = 340.0
@export var cooldown: float = 0.4

var _cooldown: float = 0.0


func _ready() -> void:
	emit_status.call_deferred()


func _physics_process(delta: float) -> void:
	_cooldown -= delta


func get_charges(gadget_id: String = COIN) -> int:
	return int(GameState.gadget_charges.get(gadget_id, 0))


func set_charges(gadget_id: String, charges: int) -> void:
	GameState.gadget_charges[gadget_id] = maxi(charges, 0)
	charges_changed.emit(gadget_id, get_charges(gadget_id))


func add_charges(gadget_id: String, amount: int) -> void:
	set_charges(gadget_id, get_charges(gadget_id) + amount)


func emit_status() -> void:
	charges_changed.emit(COIN, get_charges(COIN))


## Throws a noise coin if Hunt has one. Returns true if thrown.
func try_throw() -> bool:
	if _cooldown > 0.0:
		return false
	if get_charges(COIN) <= 0:
		action_refused.emit(JsonData.ui("hud_no_coins"))
		return false
	_cooldown = cooldown
	var speed: float = crouch_throw_speed if player.is_crouching else throw_speed
	var angle: float = deg_to_rad(throw_angle_degrees)
	var velocity: Vector2 = Vector2(cos(angle) * player.facing, -sin(angle)) * speed
	NoiseCoin.spawn(coin_scene, get_tree(), global_position, velocity)
	set_charges(COIN, get_charges(COIN) - 1)
	return true
