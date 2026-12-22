extends Node2D
## Mission 3 - Iron Harbor (Rotterdam docks, night). Runs the mission flow: the start screen and
## Patch's briefing, the key sheet, the twist after the office computer is decoded (alarm, red lights,
## Awareness 80, chasing guards, the office door opens), the crane boss fight and the ending, then
## the rating screen and debrief (MissionExit). Objectives advance through ObjectiveTriggers in the
## level and here. Text lives in data/missions/mission_03.json and data/dialogue/m3_*.json.

@export var mission_id: String = "mission_03"
@export var start_screen_scene: PackedScene = preload("res://scenes/ui/mission_start.tscn")
@export var first_objective: String = "warehouse"
@export var key_sheet_id: String = "m3_key_sheet"
@export_file("*.json") var briefing_dialogue: String = "res://data/dialogue/m3_briefing.json"
@export_file("*.json") var sheet_dialogue: String = "res://data/dialogue/m3_sheet_found.json"
@export_file("*.json") var twist_dialogue: String = "res://data/dialogue/m3_twist.json"
@export_file("*.json") var ending_dialogue: String = "res://data/dialogue/m3_ending.json"

@export_group("Twist")
@export var twist_flag: String = "m3_twist"
@export var boss_flag: String = "m3_boss_reached"
@export var twist_awareness: float = 80.0
@export var night_color: Color = Color(0.45, 0.48, 0.66)
@export var alarm_color: Color = Color(0.7, 0.3, 0.3)
@export var color_fade_time: float = 1.2
## Enemies that burst out after Hunt when the alarm sounds, one per spawn point.
@export var chaser_scenes: Array[PackedScene] = []
@export var chaser_spawns: Array[Marker2D] = []

@export_group("Nodes")
@export var player: Player
@export var night: CanvasModulate
@export var office_computer: PuzzleStation
@export var office_door: SecurityDoor
@export var arena: CraneArena
@export var siren: GeneratedSound
@export var mission_exit: MissionExit

var _alarm_on: bool = false


func _ready() -> void:
	var fresh: bool = SaveSystem.get_current_checkpoint().is_empty()
	if fresh:
		MissionFlow.clear_mission_flags(MissionFlow.load_mission(mission_id))
	MissionFlow.start(mission_id, fresh)
	player.gadgets.emit_status()
	night.color = night_color
	office_computer.solved.connect(_on_manifest_decoded)
	GameState.entry_unlocked.connect(_on_entry_unlocked)
	arena.fight_started.connect(_on_fight_started)
	arena.boss_defeated.connect(MissionFlow.advance_to.bind("chip"))
	arena.chip_collected.connect(DialogueManager.play.bind(ending_dialogue))
	DialogueManager.conversation_finished.connect(_on_conversation_finished)
	SaveSystem.checkpoint_restart.connect(_on_checkpoint_restart)
	if fresh:
		MissionFlow.set_objective(first_objective)
		var screen: MissionStartScreen = start_screen_scene.instantiate() as MissionStartScreen
		add_child(screen)
		screen.closed.connect(DialogueManager.play.bind(briefing_dialogue))
		screen.open()
	else:
		_restore_objective()


func _restore_objective() -> void:
	var saved: String = str(SaveSystem.get_current_checkpoint().get("objective", ""))
	MissionFlow.set_objective(saved if saved != "" else first_objective)


func _on_entry_unlocked(kind: StringName, id: String, _title: String) -> void:
	if kind == &"intel" and id == key_sheet_id:
		DialogueManager.play(sheet_dialogue)


## The office computer is solved: play the reveal, then sound the alarm. When continuing from a
## checkpoint after the twist, the station reports "solved" on load and the alarm comes straight back.
func _on_manifest_decoded() -> void:
	if GameState.get_flag(twist_flag):
		if not GameState.get_flag(boss_flag):
			_set_alarm(true)
		office_door.unlock()
		return
	GameState.set_flag(twist_flag, true)
	DialogueManager.play(twist_dialogue)


func _on_conversation_finished(path: String) -> void:
	if path == twist_dialogue:
		_start_escape()
	elif path == ending_dialogue:
		MissionFlow.set_objective("")
		mission_exit.complete()


func _start_escape() -> void:
	_set_alarm(true)
	office_door.unlock()
	MissionFlow.advance_to("escape")
	for i: int in mini(chaser_scenes.size(), chaser_spawns.size()):
		var chaser: Enemy = chaser_scenes[i].instantiate() as Enemy
		chaser.position = chaser_spawns[i].global_position
		add_child(chaser)
		chaser.raise_alarm.call_deferred(player.global_position)


## SOVEREIGN's alarm: red lights, siren, Awareness held at twist_awareness (every guard hunts Hunt).
## Story alarms don't count as detections.
func _set_alarm(on: bool) -> void:
	_alarm_on = on
	MissionStats.counting_detections = not on
	if on:
		SovereignAI.force_awareness(twist_awareness, player.global_position, true)
		siren.start()
	else:
		SovereignAI.reset_awareness()
		siren.stop_sound()
	get_tree().call_group(DockLight.GROUP, "set_alarm", on)
	create_tween().tween_property(night, "color", alarm_color if on else night_color, color_fade_time)


func _on_fight_started() -> void:
	GameState.set_flag(boss_flag, true)
	MissionFlow.advance_to("kade")
	if _alarm_on:
		SovereignAI.release_hold()
		siren.stop_sound()
		MissionStats.counting_detections = true


## Respawning wipes Awareness; during the escape the alarm comes straight back on.
func _on_checkpoint_restart() -> void:
	_restore_objective()
	if _alarm_on and not GameState.get_flag(boss_flag):
		SovereignAI.force_awareness.call_deferred(twist_awareness, player.global_position, true)
