class_name Checkpoint
extends Area2D
## Touching it saves Hunt's position (this checkpoint's spot), health, ammo and gadget charges,
## and writes the save file. Hunt respawns here after dying. The active checkpoint lights up.

@export var checkpoint_id: String = "checkpoint_1"
@export var inactive_color: Color = Color(0.45, 0.45, 0.5)
@export var active_color: Color = Color(0.3, 0.95, 0.45)
@export var light: ColorRect


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	SaveSystem.checkpoint_reached.connect(_on_checkpoint_reached)
	_on_checkpoint_reached(SaveSystem.get_checkpoint_id())


func _on_body_entered(body: Node2D) -> void:
	var player: Player = body as Player
	if player != null and player.health > 0.0:
		SaveSystem.reach_checkpoint(checkpoint_id, global_position, player.get_save_state())


func _on_checkpoint_reached(id: String) -> void:
	light.color = active_color if id == checkpoint_id else inactive_color
