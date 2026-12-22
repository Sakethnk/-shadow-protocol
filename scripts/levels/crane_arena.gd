class_name CraneArena
extends Node2D
## The boss arena: the roof of a container hanging from the crane. When Agent Hunt drops in, the
## camera zooms out, Kade's intro plays (first time only) and the fight starts. Each new phase
## plays its dialogue; from phase 2 the container swings, tilting the view and sliding Hunt sideways.
## In phase 3 Kade's guards jump down onto the roof. When Kade falls he drops a data chip.
## Dying restarts the fight from the last checkpoint.

signal fight_started
signal boss_defeated
signal chip_collected

@export var boss: BossKade
@export var trigger: Area2D
@export var chip_scene: PackedScene
@export var guard_scene: PackedScene
@export var summon_points: Array[Marker2D] = []
@export_file("*.json") var intro_dialogue: String = ""
## Dialogue for phase 2, then phase 3.
@export_file("*.json") var phase_dialogues: Array[String] = []
## The intro plays only once per save; this flag remembers it.
@export var intro_flag: String = "m3_kade_intro_seen"

@export_group("Feel")
## Camera zoom during the fight (smaller = further out). The normal zoom comes back afterwards.
@export var fight_zoom: Vector2 = Vector2(1.15, 1.15)
@export var zoom_time: float = 1.0
@export var swing_degrees: float = 1.8
@export var swing_period: float = 3.4
## Sideways slide speed at the far end of a swing.
@export var slide_speed: float = 55.0

var active: bool = false

var _player: Player
var _camera: Camera2D
var _normal_zoom: Vector2 = Vector2.ONE
var _swinging: bool = false
var _time: float = 0.0
var _summoned: Array[Enemy] = []
var _waiting_for_intro: bool = false


func _ready() -> void:
	trigger.body_entered.connect(_on_trigger_entered)
	boss.phase_changed.connect(_on_phase_changed)
	boss.summon_requested.connect(_on_summon_requested)
	boss.died.connect(_on_boss_died)
	SaveSystem.checkpoint_restart.connect(_on_checkpoint_restart)
	DialogueManager.conversation_finished.connect(_on_conversation_finished)


func _physics_process(delta: float) -> void:
	if not _swinging or _player == null:
		return
	_time += delta
	var swing: float = sin(_time * TAU / swing_period)
	if _camera != null:
		_camera.rotation = deg_to_rad(swing_degrees) * swing
	var on_roof: bool = trigger.overlaps_body(_player) and _player.is_on_floor()
	_player.push_velocity.x = slide_speed * swing if on_roof else 0.0


func _on_trigger_entered(body: Node2D) -> void:
	var player: Player = body as Player
	if player == null or active or boss.is_dead:
		return
	active = true
	_player = player
	_camera = get_viewport().get_camera_2d()
	if _camera != null:
		_normal_zoom = _camera.zoom
		create_tween().tween_property(_camera, "zoom", fight_zoom, zoom_time)
	fight_started.emit()
	if intro_dialogue != "" and not GameState.get_flag(intro_flag):
		GameState.set_flag(intro_flag, true)
		_waiting_for_intro = true
		DialogueManager.play(intro_dialogue)
	else:
		boss.start_fight()


func _on_conversation_finished(path: String) -> void:
	if _waiting_for_intro and path == intro_dialogue:
		_waiting_for_intro = false
		boss.start_fight()


func _on_phase_changed(phase: int) -> void:
	var index: int = phase - 2
	if index >= 0 and index < phase_dialogues.size():
		DialogueManager.play(phase_dialogues[index])
	if phase >= 2:
		_set_swinging(true)


func _on_summon_requested(count: int) -> void:
	for i: int in mini(count, summon_points.size()):
		var guard: Enemy = guard_scene.instantiate() as Enemy
		guard.position = summon_points[i].global_position
		guard.start_facing = 1 if summon_points[i].global_position.x < boss.global_position.x else -1
		get_parent().add_child(guard)
		_summoned.append(guard)
		guard.raise_alarm.call_deferred(_player.global_position if _player != null else boss.global_position)


func _on_boss_died() -> void:
	_set_swinging(false)
	_restore_camera()
	var chip: DataChip = chip_scene.instantiate() as DataChip
	chip.position = to_local(boss.global_position) + Vector2(boss.facing * -40.0, 0.0)
	add_child(chip)
	chip.collected.connect(chip_collected.emit)
	boss_defeated.emit()


func _on_checkpoint_restart() -> void:
	if not active or boss.is_dead:
		return
	active = false
	_waiting_for_intro = false
	_set_swinging(false)
	_restore_camera()
	for guard: Enemy in _summoned:
		if is_instance_valid(guard):
			guard.queue_free()
	_summoned.clear()


func _set_swinging(value: bool) -> void:
	_swinging = value
	_time = 0.0
	if _camera != null:
		_camera.ignore_rotation = not value
		_camera.rotation = 0.0
	if _player != null and not value:
		_player.push_velocity = Vector2.ZERO


func _restore_camera() -> void:
	if _camera != null:
		create_tween().tween_property(_camera, "zoom", _normal_zoom, zoom_time)
