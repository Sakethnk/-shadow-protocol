extends PlayerState
## Hold block to take reduced damage from the front.
## A hit within perfect_block_window of raising the guard is a perfect block: no damage, attacker stunned.

@export_range(0.0, 1.0) var damage_multiplier: float = 0.25
@export_range(0.0, 1.0) var knockback_multiplier: float = 0.5
@export var perfect_block_window: float = 0.15
@export var block_color: Color = Color(0.12, 0.25, 0.55)
@export var perfect_flash_color: Color = Color(0.6, 1.0, 1.0)
@export var perfect_flash_time: float = 0.12

var _time: float = 0.0
var _flash_timer: float = 0.0


func enter() -> void:
	_time = 0.0
	_flash_timer = 0.0
	player.sprite.color = block_color


func exit() -> void:
	player.sprite.color = player.body_color


func physics_update(delta: float) -> void:
	_time += delta
	_flash_timer -= delta
	player.sprite.color = perfect_flash_color if _flash_timer > 0.0 else block_color
	player.apply_gravity(delta)
	player.velocity.x = move_toward(player.velocity.x, 0.0, player.deceleration * delta)

	if not player.is_on_floor() or not Input.is_action_pressed("block"):
		request_default_state()


func handle_hit(hitbox: Hitbox) -> bool:
	if hitbox.direction == player.facing:
		return false  # Hit from behind: not blocked.
	var perfect: bool = _time <= perfect_block_window
	if perfect:
		_flash_timer = perfect_flash_time
	else:
		player.take_damage(hitbox.damage * damage_multiplier)
		player.velocity.x = hitbox.knockback * hitbox.direction * knockback_multiplier
	hitbox.report_block(perfect)
	return true
