class_name PuzzleStation
extends Interactable
## A terminal, keypad or desk. Press E to open the puzzle in puzzle_file (data/puzzles/*.json).
## The puzzle's "type" picks the scene: scenes/puzzles/<type>_puzzle.tscn, so new puzzles of an
## existing type need only a JSON file. Emits solved when the puzzle is done (connect it to a
## door's unlock()), and again on start if it was solved in the saved game.
## The first time the player meets a puzzle type, its tutorial (data/tutorials/) plays first.

signal solved

@export_file("*.json") var puzzle_file: String = ""
@export var puzzle_scene_folder: String = "res://scenes/puzzles/"
@export var tutorial_scene: PackedScene = preload("res://scenes/puzzles/puzzle_tutorial.tscn")
@export var station_name: String = "TERMINAL"
@export var idle_color: Color = Color(0.2, 0.6, 1.0)
@export var solved_color: Color = Color(0.3, 0.9, 0.4)
@export var screen: ColorRect
@export var name_label: Label

var is_solved: bool = false
var _open: bool = false


func _ready() -> void:
	super._ready()
	name_label.text = station_name
	screen.color = idle_color
	_restore_solved.call_deferred()


## Solved in the saved game: stay solved. Checked after the level's _ready, so a level starting
## its mission over can clear the flag first.
func _restore_solved() -> void:
	if GameState.get_flag(PuzzleBase.solved_flag(get_puzzle_id())):
		_mark_solved()


func get_puzzle_id() -> String:
	return puzzle_file.get_file().get_basename()


func can_interact() -> bool:
	return not is_solved and not _open


func interact() -> void:
	var data: Dictionary = JsonData.load_dict(puzzle_file)
	var tutorial: PuzzleTutorial = tutorial_scene.instantiate() as PuzzleTutorial
	var tutorial_id: String = PuzzleTutorial.id_for(data)
	if GameState.get_flag(PuzzleTutorial.seen_flag(tutorial_id)) or not tutorial.exists(tutorial_id):
		tutorial.free()
		_open_puzzle(data)
		return
	_open = true
	get_tree().current_scene.add_child(tutorial)
	tutorial.finished.connect(_open_puzzle.bind(data))
	tutorial.open(tutorial_id)


func _open_puzzle(data: Dictionary) -> void:
	var scene_path: String = puzzle_scene_folder + str(data.get("type", "")) + "_puzzle.tscn"
	if not ResourceLoader.exists(scene_path):
		push_warning("No puzzle scene for %s (looked for %s)" % [puzzle_file, scene_path])
		_open = false
		return
	var puzzle: PuzzleBase = (load(scene_path) as PackedScene).instantiate() as PuzzleBase
	get_tree().current_scene.add_child(puzzle)
	puzzle.finished.connect(_on_puzzle_finished)
	puzzle.open(get_puzzle_id(), data)
	_open = true
	interacted.emit()


func _on_puzzle_finished(success: bool) -> void:
	_open = false
	if success:
		_mark_solved()


func _mark_solved() -> void:
	is_solved = true
	screen.color = solved_color
	set_prompt("")
	solved.emit()
