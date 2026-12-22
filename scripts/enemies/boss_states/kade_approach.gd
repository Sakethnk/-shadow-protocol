extends EnemyState
## Walks toward Hunt between attacks. When Hunt is close he punches; otherwise, after a short wait,
## he picks one of his attacks: charge, ground slam, or (from phase 2) a crate throw.

@export var walk_speed: float = 85.0
@export var acceleration: float = 900.0
@export var punch_range: float = 70.0
## Seconds between attacks in phases 1, 2 and 3.
@export var attack_waits: Array[float] = [1.4, 1.1, 0.8]
## Keeps this far from Hunt while waiting (he charges from a distance).
@export var keep_distance: float = 150.0

var _wait: float = 0.0
var _last_attack: StringName = &""


func enter() -> void:
	var boss: BossKade = enemy as BossKade
	_wait = attack_waits[clampi(boss.phase - 1, 0, attack_waits.size() - 1)]
	enemy.set_alert_icon("", Color.WHITE)
	enemy.state_color = enemy.body_color


func physics_update(delta: float) -> void:
	var boss: BossKade = enemy as BossKade
	if enemy.target == null or not enemy.target.is_targetable():
		enemy.move_toward_x(0.0, acceleration, delta)
		return
	var dx: float = enemy.target.global_position.x - enemy.global_position.x
	enemy.face_toward_x(dx)
	_wait -= delta * boss.speed_scale()
	if absf(dx) <= punch_range and _wait <= 0.5:
		_attack(&"Punch")
		return
	if _wait <= 0.0:
		_attack(_pick_attack(boss, absf(dx)))
		return
	var speed: float = walk_speed * boss.speed_scale()
	var wanted: float = signf(dx) * speed if absf(dx) > keep_distance else 0.0
	enemy.move_toward_x(wanted, acceleration, delta)


func _pick_attack(boss: BossKade, distance: float) -> StringName:
	var options: Array[StringName] = [&"Charge", &"Slam"]
	if boss.phase >= 2:
		options.append(&"Throw")
	if distance > 260.0:
		options.append(&"Charge")  # Far away: charging is more likely.
	# Avoid the same attack twice in a row when there is a choice.
	if options.count(_last_attack) == 1 and options.size() > 2:
		options.erase(_last_attack)
	return options.pick_random()


func _attack(attack: StringName) -> void:
	_last_attack = attack
	transition_requested.emit(attack)
