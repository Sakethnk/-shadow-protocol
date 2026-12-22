class_name Enemy
extends CharacterBody2D
## Base for all enemies: health, hurtbox, knockback, hit flash, vision, hearing and awareness.
## Behaviour lives in the EnemyState nodes under StateMachine.
## Marker2D children are used as patrol points (their positions are read once at start).

signal died

## Enemies find each other (e.g. to spot knocked-out bodies) through this group.
const GROUP: StringName = &"enemies"
## Lockers and dark zones join this group so guards can glance at them.
const HIDING_SPOT_GROUP: StringName = &"hiding_spots"

@export_group("Health")
@export var max_health: float = 40.0
@export var flash_time: float = 0.08
## Seconds the enemy can't steer itself after being hit, so knockback is visible.
@export var stagger_time: float = 0.2
@export var knockback_friction: float = 1200.0
@export var gravity: float = 1600.0

## Hits that deal less than this don't stagger or push the enemy back (0 = every hit staggers).
@export var stagger_threshold: float = 0.0
## Damage multiplier for hits that land on the enemy's back (2 = double damage from behind).
@export var back_damage_multiplier: float = 1.0
## Tranquilizer darts do nothing (bosses).
@export var tranquilizer_immune: bool = false

@export_group("Awareness")
## Seconds of seeing Hunt before becoming Suspicious.
@export var suspicious_time: float = 0.5
## Seconds of seeing Hunt before becoming Alert.
@export var alert_time: float = 1.5
## How fast awareness drains while Hunt is out of sight (1 = as fast as it fills).
@export var awareness_decay: float = 0.5
## While alert, Hunt is sensed this close even outside the cone (e.g. right behind).
@export var close_sense_range: float = 60.0
## Hunt crouching in a dark zone (or a body in one) is only seen this close.
@export var shadow_sight_range: float = 60.0
## Used instead of shadow_sight_range once SOVEREIGN has learned Hunt's habits.
@export var wary_shadow_sight_range: float = 120.0

@export_group("Takedown")
## False for enemies too big to grab from behind.
@export var can_be_taken_down: bool = true
## How close behind the enemy Hunt must be for a silent takedown.
@export var takedown_range: float = 50.0
@export var takedown_height_tolerance: float = 24.0

@export_group("Drops")
## Pickup scene spawned when this enemy goes down. Empty = drops nothing.
@export var drop_scene: PackedScene
## Weapon whose ammo (or the weapon itself) is dropped.
@export var drop_weapon: WeaponData
@export var drop_gives_weapon: bool = false
@export var drop_amount_min: int = 2
@export var drop_amount_max: int = 4

@export_group("Look")
## 1 = starts facing right, -1 = left.
@export var start_facing: int = 1
@export var body_color: Color = Color(0.85, 0.2, 0.2)
@export var flash_color: Color = Color.WHITE
## Tint while a tranquilizer dart is taking effect.
@export var tranq_color: Color = Color(0.6, 0.45, 1.0)

@export_group("Nodes")
@export var state_machine: EnemyStateMachine
@export var hurtbox: Hurtbox
@export var sprite: ColorRect
@export var vision: VisionCone
@export var alert_label: Label
@export var prompt_label: Label

var health: float = 0.0
var facing: int = 1
var target: Player
var can_see_target: bool = false
## Awareness meter in seconds, from 0 up to alert_time.
var seen_time: float = 0.0
var last_seen_position: Vector2
var patrol_points: Array[Vector2] = []
## Colour the states want; the hit flash overrides it briefly.
var state_color: Color
var is_dead: bool = false
## Set once another guard has seen this knocked-out body, so it only raises the alarm once.
var body_discovered: bool = false
## Set by the TakenDown state's caller: how long the takedown freeze lasts.
var takedown_duration: float = 0.6
## While dragged, the Dead state moves the body at drag_velocity.
var dragged: bool = false
var drag_velocity: float = 0.0
## How the last hit was dealt ("melee", "lethal", "tranquilizer", "takedown"), for the mission rating.
var last_hit_method: StringName = &"melee"

var _flash_timer: float = 0.0
var _stagger_timer: float = 0.0
var _shadow_count: int = 0
## Counts down after a tranquilizer hit; -1 = not drugged.
var _tranq_timer: float = -1.0
var _start_position: Vector2


func _ready() -> void:
	add_to_group(GROUP)
	health = max_health
	facing = start_facing
	state_color = body_color
	last_seen_position = global_position
	for child: Node in get_children():
		var marker: Marker2D = child as Marker2D
		if marker != null:
			patrol_points.append(marker.global_position)
	hurtbox.hit_received.connect(_on_hurtbox_hit_received, CONNECT_DEFERRED)
	NoiseBus.noise_made.connect(_on_noise_made)
	_start_position = global_position
	SaveSystem.checkpoint_restart.connect(reset_to_patrol)
	set_alert_icon("", Color.WHITE)
	set_prompt("")
	state_machine.setup(self)


func _physics_process(delta: float) -> void:
	_flash_timer -= delta
	_stagger_timer -= delta
	if target == null:
		target = get_tree().get_first_node_in_group(Player.GROUP) as Player
	_update_awareness(delta)
	_update_tranquilizer(delta)
	if state_machine.current_state.is_unaware():
		_look_for_bodies()
	state_machine.physics_update(delta)
	velocity.y += gravity * delta
	move_and_slide()
	vision.direction = facing
	vision.alertness = seen_time / alert_time
	var color: Color = state_color.lerp(tranq_color, 0.6) if _tranq_timer >= 0.0 else state_color
	sprite.color = flash_color if _flash_timer > 0.0 else color


func _update_awareness(delta: float) -> void:
	can_see_target = not is_dead and target != null and target.is_targetable() and _sees(target)
	if can_see_target:
		seen_time = minf(seen_time + delta, alert_time)
		last_seen_position = target.global_position
	else:
		seen_time = maxf(seen_time - delta * awareness_decay, 0.0)


func _update_tranquilizer(delta: float) -> void:
	if _tranq_timer < 0.0 or is_dead:
		return
	_tranq_timer -= delta
	if _tranq_timer <= 0.0:
		_tranq_timer = -1.0
		state_machine.change_state(&"Dead")


func _sees(player: Player) -> bool:
	if player.is_concealed_in_shadow() and _distance_to(player) > get_shadow_sight_range():
		return false
	for point: Vector2 in player.get_sight_points():
		if vision.can_see_point(point):
			return true
	return false


## A knocked-out guard in view raises the alarm.
func _look_for_bodies() -> void:
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var other: Enemy = node as Enemy
		if other == self or other == null or not other.is_dead or other.body_discovered:
			continue
		if other.is_in_shadow() and _distance_to(other) > get_shadow_sight_range():
			continue
		if vision.can_see_point(other.global_position + Vector2(0.0, -6.0)):
			other.body_discovered = true
			last_seen_position = other.global_position
			state_machine.change_state(&"Alert")
			return


func get_shadow_sight_range() -> float:
	return wary_shadow_sight_range if SovereignAI.guards_wary else shadow_sight_range


func _distance_to(node: Node2D) -> float:
	return global_position.distance_to(node.global_position)


func is_target_close() -> bool:
	return target != null and target.is_targetable() and _distance_to(target) <= close_sense_range


## True if Hunt is close behind this enemy (or right next to it, from a locker) and it isn't alert.
func can_be_taken_down_by(player: Player) -> bool:
	if is_dead or not can_be_taken_down or not state_machine.current_state.is_unaware():
		return false
	var dx: float = player.global_position.x - global_position.x
	var dy: float = player.global_position.y - global_position.y
	var behind: bool = signf(dx) == -facing or player.hidden_in_locker
	return behind and absf(dx) <= takedown_range and absf(dy) <= takedown_height_tolerance


func take_down(duration: float) -> void:
	takedown_duration = duration
	last_hit_method = &"takedown"
	state_machine.change_state(&"TakenDown")


func set_in_shadow(inside: bool) -> void:
	_shadow_count = maxi(_shadow_count + (1 if inside else -1), 0)


func is_in_shadow() -> bool:
	return _shadow_count > 0


func face_toward_x(dx: float) -> void:
	if absf(dx) > 1.0:
		facing = 1 if dx > 0.0 else -1


## Steer toward a horizontal speed. Ignored while staggered, so knockback plays out.
func move_toward_x(target_speed: float, acceleration: float, delta: float) -> void:
	if _stagger_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, knockback_friction * delta)
	else:
		velocity.x = move_toward(velocity.x, target_speed, acceleration * delta)


func set_alert_icon(text: String, color: Color) -> void:
	alert_label.text = text
	alert_label.modulate = color


## Interaction prompt above the head ("E", "Hold E"). Empty text hides it.
func set_prompt(text: String) -> void:
	prompt_label.text = text
	prompt_label.visible = text != ""


func die() -> void:
	is_dead = true
	hurtbox.invincible = true
	vision.visible = false
	set_alert_icon("", Color.WHITE)
	MissionStats.record_down(last_hit_method)
	_spawn_drop.call_deferred()
	died.emit()


func _spawn_drop() -> void:
	if drop_scene == null or drop_weapon == null:
		return
	var pickup: Pickup = drop_scene.instantiate() as Pickup
	pickup.weapon = drop_weapon
	pickup.gives_weapon = drop_gives_weapon
	pickup.amount = randi_range(drop_amount_min, drop_amount_max)
	pickup.position = global_position
	get_tree().current_scene.add_child(pickup)


## Hunt respawned at a checkpoint: conscious guards go back to their start spot and patrol.
## Knocked-out guards stay down.
func reset_to_patrol() -> void:
	if is_dead:
		return
	global_position = _start_position
	velocity = Vector2.ZERO
	facing = start_facing
	health = max_health
	seen_time = 0.0
	_tranq_timer = -1.0
	_stagger_timer = 0.0
	_flash_timer = 0.0
	last_seen_position = global_position
	state_machine.change_state(&"Patrol")


## SOVEREIGN sends this guard to check a spot. Reacts as if it heard a noise there.
func investigate(spot: Vector2) -> void:
	if not is_dead:
		state_machine.current_state.on_noise(spot)


## SOVEREIGN's full alarm: calm guards go Alert, hunting guards head for the spot.
func raise_alarm(spot: Vector2) -> void:
	if is_dead:
		return
	if state_machine.current_state.is_unaware():
		last_seen_position = spot
		state_machine.change_state(&"Alert")
	else:
		state_machine.current_state.on_noise(spot)


func _on_noise_made(origin: Vector2, radius: float) -> void:
	if is_dead or global_position.distance_to(origin) > radius:
		return
	state_machine.current_state.on_noise(origin)


func _on_hurtbox_hit_received(hit: Hitbox) -> void:
	if is_dead:
		return
	last_hit_method = hit.method
	MissionStats.record_hit(hit.method)
	if hit.tranquilize_time > 0.0:
		if tranquilizer_immune:
			_flash_timer = flash_time
			return
		# Silent: no damage, no alarm. Knocked out when the timer runs out.
		if _tranq_timer < 0.0:
			_tranq_timer = hit.tranquilize_time
		_flash_timer = flash_time
		return
	var damage: float = _damage_for(hit)
	health = maxf(health - damage, 0.0)
	_flash_timer = flash_time
	if damage >= stagger_threshold:
		_stagger_timer = stagger_time
		velocity.x = hit.knockback * hit.direction
	if health <= 0.0:
		state_machine.change_state(&"Dead")
	else:
		state_machine.current_state.on_hurt()


## How much a hit hurts. Hits pushing the same way the enemy faces came from behind.
## Subclasses (the boss) can change this.
func _damage_for(hit: Hitbox) -> float:
	var from_behind: bool = hit.direction == facing
	return hit.damage * (back_damage_multiplier if from_behind else 1.0)
