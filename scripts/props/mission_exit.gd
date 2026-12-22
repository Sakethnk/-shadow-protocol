class_name MissionExit
extends Area2D
## End of the mission. When Hunt walks in: marks the mission complete, opens the debrief quiz
## and saves the game once the quiz closes (SaveSystem).

## Emitted when the mission is complete (before the quiz).
signal mission_completed

@export var mission_id: String = "test_room"
## Mission unlocked by finishing this one ("" = none).
@export var unlocks_mission: String = ""
@export var quiz_scene: PackedScene = preload("res://scenes/ui/debrief_quiz.tscn")

var _used: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _used or not body is Player:
		return
	_used = true
	mission_completed.emit()
	_open_quiz.call_deferred()


func _open_quiz() -> void:
	var quiz: CanvasLayer = quiz_scene.instantiate() as CanvasLayer
	get_tree().current_scene.add_child(quiz)
	quiz.closed.connect(_on_quiz_closed)
	quiz.open()


func _on_quiz_closed() -> void:
	SaveSystem.complete_mission(mission_id, unlocks_mission)
