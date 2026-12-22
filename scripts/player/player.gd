class_name Player
extends CharacterBody2D
## Agent Hunt. Holds the tunables and shared helpers; the states decide what to do.

signal health_changed(current: float, maximum: float)
signal died

## Enemies find Agent Hunt through this group.
const GROUP: StringName = &"player"
const BUFFERED_ACTIONS: Array[StringName] = [&"light_attack", &"heavy_attack", &"dodge", &"interact", &"fire", &"gadget"]

@export_group("Movement")
@export var run_speed: float = 260.0
## Speed while holding walk (silent).
@export var walk_speed: float = 110.0
@export var crouch_speed: float = 110.0
@export var acceleration: float = 2600.0
@export var deceleration: float = 3200.0
@export var air_acceleration: float = 2000.0

@export_group("Jump")
## Upward speed at the start of a jump (the jump force).
@export var jump_velocity: float = 650.0
@export var gravity: float = 1600.0
## Extra gravity while falling, so jumps feel snappy instead of floaty.
@export var fall_gravity_multiplier: float = 1.5
@export var max_fall_speed: float = 900.0
## Upward speed is multiplied by this when jump is released early (short hop).
@export_range(0.0, 1.0) var jump_cut_multiplier: float = 0.4
## Seconds after walking off a ledge during which a jump still works.
@export var coyote_time: float = 0.1
## Seconds a jump press is remembered before landing.
@export var jump_buffer_time: float = 0.1

@export_group("Crouch")
@export var stand_height: float = 56.0
@export var crouch_height: float = 32.0

@export_group("Combat")
@export var max_health: float = 100.0
## Upward pop when Agent Hunt takes a hit.
@export var hurt_pop: float = 180.0
## Seconds an attack or dodge press is remembered (lets combos chain reliably).
@export var input_buffer_time: float = 0.15
@export var body_color: Color = Color(0.2, 0.45, 0.95)

@export_group("Aiming")
## Movement speed while aiming a gun.
@export var aim_speed: float = 90.0
## Right stick must be pushed this far to take over aiming from the mouse.
@export var aim_stick_deadzone: float = 0.3
## Keyboard aiming: degrees per second W/S (or Up/Down) tilt the aim.
@export var key_aim_turn_speed: float = 120.0
## Keyboard aiming: furthest the aim tilts up or down from straight ahead, in degrees.
@export var key_aim_max_degrees: float = 80.0

@export_group("Nodes")
@export var state_machine: StateMachine
@export var body_shape: CollisionShape2D
@export var hurtbox: Hurtbox
@export var hurtbox_shape: CollisionShape2D
@export var sprite: ColorRect
@export var visor: ColorRect
@export var interactor: Interactor
@export var weapons: WeaponHolder
@export var gadgets: GadgetThrower

var health: float = 0.0
## 1 = facing right, -1 = facing left.
var facing: int = 1
var is_crouching: bool = false
## Set by the Hidden state while Hunt is inside a locker.
var hidden_in_locker: bool = false
## Set by the Hidden state just before a takedown from a locker, so Takedown can tell SOVEREIGN.
var takedown_from_locker: bool = false
## Extra movement from outside (e.g. a swinging platform sliding him sideways), added on top of his own.
var push_velocity: Vector2 = Vector2.ZERO

var _shadow_count: int = 0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _buffered: Dictionary[StringName, int] = {}
var _spawn_position: Vector2
## Health and weapons at level start, used for respawning before any checkpoint is reached.
var _start_state: Dictionary = {}
enum AimMode { MOUSE, STICK, KEYS }

var _aim_mode: AimMode = AimMode.MOUSE
var _stick_direction: Vector2 = Vector2.RIGHT
## Keyboard aim tilt in radians: negative = up, positive = down.
var _key_aim_angle: float = 0.0


func _ready() -> void:
	health = max_health
	_spawn_position = global_position
	hurtbox.hit_received.connect(_on_hurtbox_hit_received, CONNECT_DEFERRED)
	state_machine.setup(self)
	_start_state = get_save_state()
	SaveSystem.checkpoint_restart.connect(_on_checkpoint_restart)
	var saved: Dictionary = SaveSystem.get_current_checkpoint()
	if not saved.is_empty():
		_apply_checkpoint.call_deferred(saved)


func _physics_process(delta: float) -> void:
	_update_timers(delta)
	interactor.refresh(state_machine.current_state.allows_prompts())
	state_machine.physics_update(delta)
	velocity += push_velocity
	move_and_slide()
	velocity -= push_velocity
	visor.position.x = sprite.size.x - visor.size.x - 2.0 if facing > 0 else 2.0


func _unhandled_input(event: InputEvent) -> void:
	# Whatever started the aim (mouse button, aim key, trigger) decides how Hunt aims.
	if event.is_action_pressed("aim"):
		if event is InputEventKey:
			_aim_mode = AimMode.KEYS
		elif event is InputEventMouseButton:
			_aim_mode = AimMode.MOUSE
		else:
			_aim_mode = AimMode.STICK
	for action: StringName in BUFFERED_ACTIONS:
		if event.is_action_pressed(action):
			_buffered[action] = Time.get_ticks_msec()


func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)


## True (once) if the action was pressed within input_buffer_time.
func consume_action(action: StringName) -> bool:
	if not _buffered.has(action):
		return false
	var age_ms: int = Time.get_ticks_msec() - _buffered[action]
	_buffered.erase(action)
	return age_ms <= input_buffer_time * 1000.0


## True when aiming with the keyboard (aim key + W/S), so A/D should turn Hunt around.
func is_key_aiming() -> bool:
	return _aim_mode == AimMode.KEYS


## Keyboard aiming: call every frame while aiming to tilt the aim with W/S or Up/Down.
func update_key_aim(delta: float) -> void:
	var tilt: float = Input.get_axis("aim_raise", "aim_lower")
	var limit: float = deg_to_rad(key_aim_max_degrees)
	_key_aim_angle = clampf(_key_aim_angle + tilt * deg_to_rad(key_aim_turn_speed) * delta, -limit, limit)


func reset_key_aim() -> void:
	_key_aim_angle = 0.0


## Where Hunt is aiming: right stick, keyboard tilt, or toward the mouse.
func get_aim_direction() -> Vector2:
	var stick: Vector2 = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if stick.length() >= aim_stick_deadzone:
		_aim_mode = AimMode.STICK
		_stick_direction = stick.normalized()
	if _aim_mode == AimMode.STICK:
		return _stick_direction
	if _aim_mode == AimMode.KEYS:
		var dir: Vector2 = Vector2.from_angle(_key_aim_angle)
		return Vector2(dir.x * facing, dir.y)
	var to_mouse: Vector2 = get_global_mouse_position() - weapons.global_position
	if to_mouse.length() < 1.0:
		return Vector2(facing, 0.0)
	return to_mouse.normalized()


func get_move_input() -> float:
	return Input.get_axis("move_left", "move_right")


func face_input_direction() -> void:
	var input: float = get_move_input()
	if not is_zero_approx(input):
		facing = 1 if input > 0.0 else -1


func apply_gravity(delta: float) -> void:
	var g: float = gravity * (fall_gravity_multiplier if velocity.y > 0.0 else 1.0)
	velocity.y = minf(velocity.y + g * delta, max_fall_speed)


func move_horizontal(delta: float, max_speed: float, accel: float) -> void:
	face_input_direction()
	var target: float = get_move_input() * max_speed
	var rate: float = deceleration if is_zero_approx(target) else accel
	velocity.x = move_toward(velocity.x, target, rate * delta)


func wants_jump() -> bool:
	return _jump_buffer_timer > 0.0 and _coyote_timer > 0.0


func start_jump() -> void:
	_jump_buffer_timer = 0.0
	_coyote_timer = 0.0
	velocity.y = -jump_velocity


func set_crouching(crouching: bool) -> void:
	is_crouching = crouching
	var height: float = crouch_height if crouching else stand_height
	var rect: RectangleShape2D = body_shape.shape as RectangleShape2D
	rect.size.y = height
	body_shape.position.y = -height * 0.5
	hurtbox_shape.position.y = -height * 0.5
	sprite.offset_top = -height


func can_stand() -> bool:
	return not test_move(global_transform, Vector2(0.0, crouch_height - stand_height))


## False while dead or hidden in a locker, so enemies can't see or chase him.
func is_targetable() -> bool:
	return health > 0.0 and not hidden_in_locker


## Called by DarkZone. A counter, so overlapping zones work.
func set_in_shadow(inside: bool) -> void:
	_shadow_count = maxi(_shadow_count + (1 if inside else -1), 0)


## Standing or crouching inside any dark zone.
func is_in_shadow() -> bool:
	return _shadow_count > 0


## Crouching inside a dark zone: guards only see him up close.
func is_concealed_in_shadow() -> bool:
	return _shadow_count > 0 and is_crouching


## Points enemies check line of sight to: body centre and top of the head.
func get_sight_points() -> Array[Vector2]:
	var height: float = (body_shape.shape as RectangleShape2D).size.y
	var points: Array[Vector2] = [
		global_position + Vector2(0.0, -height * 0.5),
		global_position + Vector2(0.0, -height + 4.0),
	]
	return points


func take_damage(amount: float) -> void:
	if health <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		died.emit()
		state_machine.change_state(&"Dead")


## Called by the Dead state: restart from the last checkpoint (guards reset too).
func respawn() -> void:
	SaveSystem.restart_from_checkpoint()


## What a checkpoint stores about Hunt.
func get_save_state() -> Dictionary:
	return {"health": health, "weapons": weapons.get_state()}


func _on_checkpoint_restart() -> void:
	var saved: Dictionary = SaveSystem.get_current_checkpoint()
	if saved.is_empty():
		global_position = _spawn_position
		_apply_state(_start_state)
	else:
		_apply_checkpoint(saved)
	state_machine.change_state(&"Idle")


func _apply_checkpoint(saved: Dictionary) -> void:
	var spot: Array = saved.get("position", [_spawn_position.x, _spawn_position.y])
	global_position = Vector2(float(spot[0]), float(spot[1]))
	_apply_state(saved.get("player", {}))


func _apply_state(state: Dictionary) -> void:
	velocity = Vector2.ZERO
	health = clampf(float(state.get("health", max_health)), 1.0, max_health)
	health_changed.emit(health, max_health)
	if state.has("weapons"):
		weapons.set_state(state["weapons"])


func _on_hurtbox_hit_received(hitbox: Hitbox) -> void:
	if state_machine.current_state.handle_hit(hitbox):
		return
	take_damage(hitbox.damage)
	if health <= 0.0:
		return
	velocity = Vector2(hitbox.knockback * hitbox.direction, -hurt_pop)
	state_machine.change_state(&"Hurt")
