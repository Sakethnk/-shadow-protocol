class_name MissionExit
extends Area2D
## End of the mission. When Hunt walks in (or a level script calls complete()): shows the mission
## rating (if rating_scene is set), then the debrief quiz, marks the mission complete and saves the
## game (SaveSystem), then loads return_scene if one is set (the main menu).

## Emitted when the mission is complete (before the quiz).
signal mission_completed

@export var mission_id: String = "test_room"
## Mission unlocked by finishing this one ("" = none).
@export var unlocks_mission: String = ""
@export var quiz_scene: PackedScene = preload("res://scenes/ui/debrief_quiz.tscn")
## Optional end-of-mission rating screen shown before the quiz.
@export var rating_scene: PackedScene
## Scene loaded after the quiz ("" = stay in the level).
@export_file("*.tscn") var return_scene: String = ""
## Off: walking in does nothing; a script calls complete() instead.
@export var complete_on_touch: bool = true

var _used: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if complete_on_touch and body is Player:
		complete()


func complete() -> void:
	if _used:
		return
	_used = true
	mission_completed.emit()
	if rating_scene != null:
		_open_rating.call_deferred()
	else:
		_open_quiz.call_deferred()


func _open_rating() -> void:
	var rating: CanvasLayer = rating_scene.instantiate() as CanvasLayer
	get_tree().current_scene.add_child(rating)
	rating.closed.connect(_open_quiz)
	rating.open()


func _open_quiz() -> void:
	var quiz: CanvasLayer = quiz_scene.instantiate() as CanvasLayer
	get_tree().current_scene.add_child(quiz)
	quiz.closed.connect(_on_quiz_closed)
	quiz.open()


func _on_quiz_closed() -> void:
	SaveSystem.complete_mission(mission_id, unlocks_mission)
	if return_scene != "":
		MissionFlow.stop()
		get_tree().change_scene_to_file.call_deferred(return_scene)
