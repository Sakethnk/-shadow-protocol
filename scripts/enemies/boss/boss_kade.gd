class_name BossKade
extends Enemy
## Viktor Kade, SOVEREIGN's enforcer. 300 HP, three phases (at 66% and 33% health), each starting
## with a short roar (PhaseShift) while the arena plays a dialogue. Shrugs off most damage unless his
## guard is open: stunned after a missed charge into a wall, or briefly after a perfect block.
## Guns do half damage; tranquilizers do nothing. His states live under StateMachine.

signal health_changed(current: float, maximum: float)
signal phase_changed(phase: int)
## Phase 3: he calls this many guards onto the container (the arena spawns them).
signal summon_requested(count: int)
signal fight_started

@export_group("Boss")
@export var display_name: String = "VIKTOR KADE"
## Health fractions where phase 2 and phase 3 begin.
@export var phase_thresholds: Array[float] = [0.66, 0.33]
## Damage taken while his guard is closed.
@export_range(0.0, 1.0) var guarded_damage_multiplier: float = 0.35
## Bullets (and any lethal weapon) do this much of their damage.
@export_range(0.0, 1.0) var weapon_damage_multiplier: float = 0.5
## Phase 3 speed multiplier for walking and charging; attack waits are divided by it.
@export var rage_multiplier: float = 1.4
@export var rage_color: Color = Color(0.75, 0.15, 0.12)
@export var guards_in_phase_3: int = 2
## Drawn on the side he faces (mirrored when he turns).
@export var face_parts: Array[Control] = []

var phase: int = 1
var fighting: bool = false
## True while stunned or after a perfect block: full damage.
var guard_open: bool = false
## True during a phase change roar: no damage.
var invulnerable: bool = false

var _calm_color: Color


func _ready() -> void:
	_calm_color = body_color
	super._ready()
	vision.visible = false
	set_alert_icon("", Color.WHITE)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	for part: Control in face_parts:
		var right_x: float = part.get_meta(&"right_x", part.position.x)
		part.set_meta(&"right_x", right_x)
		part.position.x = right_x if facing > 0 else sprite.size.x - right_x - part.size.x


func start_fight() -> void:
	if fighting or is_dead:
		return
	fighting = true
	health_changed.emit(health, max_health)
	fight_started.emit()
	state_machine.change_state(&"Approach")


## 1 normally, rage_multiplier in phase 3.
func speed_scale() -> float:
	return rage_multiplier if phase >= 3 else 1.0


func _damage_for(hit: Hitbox) -> float:
	if not fighting or invulnerable:
		return 0.0
	var damage: float = hit.damage
	if hit.method == &"lethal":
		damage *= weapon_damage_multiplier
	if not guard_open:
		damage *= guarded_damage_multiplier
	return damage


func _on_hurtbox_hit_received(hit: Hitbox) -> void:
	super._on_hurtbox_hit_received(hit)
	health_changed.emit(health, max_health)
	if is_dead or not fighting or invulnerable:
		return
	var next_phase: int = 1
	for threshold: float in phase_thresholds:
		if health <= max_health * threshold:
			next_phase += 1
	if next_phase > phase:
		phase = next_phase
		if phase >= 3:
			body_color = rage_color
		state_color = body_color
		state_machine.change_state(&"PhaseShift")
		phase_changed.emit(phase)
		if phase >= 3:
			summon_requested.emit(guards_in_phase_3)


## Hunt respawned at a checkpoint: the fight starts over from full health.
func reset_to_patrol() -> void:
	if is_dead:
		return
	fighting = false
	guard_open = false
	invulnerable = false
	phase = 1
	body_color = _calm_color
	state_color = body_color
	global_position = _start_position
	velocity = Vector2.ZERO
	facing = start_facing
	health = max_health
	_flash_timer = 0.0
	_stagger_timer = 0.0
	health_changed.emit(health, max_health)
	state_machine.change_state(&"Wait")
