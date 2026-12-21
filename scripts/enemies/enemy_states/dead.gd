extends EnemyState
## Knocked out: slumps to the floor, stops seeing and can't be hit. Stays as a body that
## other guards can spot and that Hunt can drag.

@export var friction: float = 900.0
## Knocked out (melee, takedown, tranquilizer).
@export var corpse_color: Color = Color(0.35, 0.12, 0.12)
## Killed by a lethal weapon.
@export var killed_color: Color = Color(0.2, 0.05, 0.05)
## Height of the slumped body.
@export var corpse_height: float = 14.0


func enter() -> void:
	enemy.die()
	enemy.state_color = killed_color if enemy.last_hit_method == &"lethal" else corpse_color
	enemy.sprite.offset_top = -corpse_height


func physics_update(delta: float) -> void:
	if enemy.dragged:
		enemy.velocity.x = enemy.drag_velocity
	else:
		enemy.velocity.x = move_toward(enemy.velocity.x, 0.0, friction * delta)
