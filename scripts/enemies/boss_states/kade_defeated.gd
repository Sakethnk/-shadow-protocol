extends EnemyState
## Beaten: he drops to one knee and stays down. Drops the data chip (the arena spawns it on died).

@export var friction: float = 900.0
@export var kneel_height: float = 50.0
@export var defeated_color: Color = Color(0.3, 0.27, 0.25)


func enter() -> void:
	enemy.die()
	(enemy as BossKade).fighting = false
	enemy.state_color = defeated_color
	enemy.sprite.offset_top = -kneel_height
	GameFeel.shake(6.0, 0.4)


func physics_update(delta: float) -> void:
	enemy.velocity.x = move_toward(enemy.velocity.x, 0.0, friction * delta)
