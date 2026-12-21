extends CharacterBody2D
## Training dummy: takes hits, flashes white, respawns after reaching 0 HP.
## Swings back on a timer (yellow = wind-up, red = swing) so block, perfect block, dodge and Hurt can be tested.

@export_group("Health")
@export var max_health: float = 100.0
@export var respawn_time: float = 1.5
@export var flash_time: float = 0.08

@export_group("Physics")
@export var gravity: float = 1600.0
@export var knockback_friction: float = 1400.0

@export_group("Counter attack")
@export var attacks_enabled: bool = true
## Seconds of rest between swings.
@export var attack_interval: float = 2.0
@export var windup_time: float = 0.45
@export var attack_active_time: float = 0.12
@export var attack_damage: float = 10.0
@export var attack_knockback: float = 260.0
## Seconds stunned after its swing is perfect-blocked.
@export var stun_time: float = 1.5
## -1 faces left, 1 faces right.
@export var facing: int = -1

@export_group("Colors")
@export var body_color: Color = Color(0.75, 0.6, 0.4)
@export var windup_color: Color = Color(1.0, 0.8, 0.2)
@export var attack_color: Color = Color(0.95, 0.3, 0.2)
@export var stun_color: Color = Color(0.4, 0.55, 1.0)
@export var flash_color: Color = Color.WHITE

@export_group("Nodes")
@export var sprite: ColorRect
@export var health_bar: ProgressBar
@export var hurtbox: Hurtbox
@export var hitbox: Hitbox

var health: float = 0.0

var _attack_clock: float = 0.0
var _stun_timer: float = 0.0
var _flash_timer: float = 0.0
var _respawn_timer: float = 0.0
var _spawn_position: Vector2


func _ready() -> void:
	_spawn_position = position
	health_bar.max_value = max_health
	hurtbox.hit_received.connect(_on_hit_received, CONNECT_DEFERRED)
	hitbox.blocked.connect(_on_attack_blocked)
	_respawn()


func _physics_process(delta: float) -> void:
	if _respawn_timer > 0.0:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_respawn()
		return
	velocity.y += gravity * delta
	velocity.x = move_toward(velocity.x, 0.0, knockback_friction * delta)
	move_and_slide()
	_flash_timer -= delta
	_stun_timer -= delta
	_update_attack(delta)
	_update_color()


func _update_attack(delta: float) -> void:
	if not attacks_enabled or _stun_timer > 0.0:
		_attack_clock = 0.0
		if hitbox.is_active():
			hitbox.deactivate()
		return
	_attack_clock += delta
	var swing_start: float = attack_interval + windup_time
	if _attack_clock >= swing_start + attack_active_time:
		hitbox.deactivate()
		_attack_clock = 0.0
	elif _attack_clock >= swing_start and not hitbox.is_active():
		hitbox.activate(attack_damage, attack_knockback, facing)


func _update_color() -> void:
	var color: Color = body_color
	if _stun_timer > 0.0:
		color = stun_color
	elif hitbox.is_active():
		color = attack_color
	elif attacks_enabled and _attack_clock >= attack_interval:
		color = windup_color
	if _flash_timer > 0.0:
		color = flash_color
	sprite.color = color


func _on_hit_received(hit: Hitbox) -> void:
	if _respawn_timer > 0.0:
		return
	health = maxf(health - hit.damage, 0.0)
	health_bar.value = health
	velocity.x = hit.knockback * hit.direction
	_flash_timer = flash_time
	if health <= 0.0:
		_die()


func _on_attack_blocked(perfect: bool) -> void:
	if perfect:
		_stun_timer = stun_time


func _die() -> void:
	hitbox.deactivate()
	hurtbox.invincible = true
	visible = false
	_respawn_timer = respawn_time


func _respawn() -> void:
	health = max_health
	health_bar.value = health
	position = _spawn_position
	velocity = Vector2.ZERO
	visible = true
	hurtbox.invincible = false
	_attack_clock = 0.0
	_stun_timer = 0.0
	_flash_timer = 0.0
