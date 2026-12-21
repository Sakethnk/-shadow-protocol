class_name Pickup
extends Area2D
## Ammo or a weapon lying on the floor. Agent Hunt picks it up by walking over it.
## Guards drop one when they go down; can also be placed by hand in a level.

@export var weapon: WeaponData
## Gives the weapon itself (plus amount rounds), not just ammo for it.
@export var gives_weapon: bool = false
@export var amount: int = 3
@export var bob_height: float = 3.0
@export var bob_speed: float = 3.0
@export var box: ColorRect
@export var label: Label

var _time: float = 0.0
var _box_y: float = 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_box_y = box.position.y
	if weapon == null:
		label.text = "?"
		return
	box.color = weapon.bullet_color
	label.text = weapon.display_name.to_upper() if gives_weapon else "+%d %s" % [amount, weapon.ammo_id]


func _process(delta: float) -> void:
	_time += delta
	box.position.y = _box_y + sin(_time * bob_speed) * bob_height


func _on_body_entered(body: Node2D) -> void:
	var player: Player = body as Player
	if player != null and weapon != null and player.weapons.collect(weapon, amount, gives_weapon):
		queue_free()
