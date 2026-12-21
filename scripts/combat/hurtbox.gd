class_name Hurtbox
extends Area2D
## Receives hits from Hitboxes. The owner listens to hit_received and applies damage.

signal hit_received(hitbox: Hitbox)

## While true, hits pass through (dodge i-frames, dead dummy).
var invincible: bool = false


func _ready() -> void:
	monitoring = false


func receive_hit(hitbox: Hitbox) -> bool:
	if invincible:
		return false
	hit_received.emit(hitbox)
	return true
