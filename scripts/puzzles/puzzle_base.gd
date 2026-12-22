class_name PuzzleBase
extends CanvasLayer
## Base for every puzzle scene. Pauses the game, shows the puzzle panel and reports the result
## with finished(success). Data comes from a data/puzzles/*.json file.
## Up to 3 hints: the Hint button makes Patch read the next one over the earpiece.
## Hints, wrong answers and shown solutions are recorded in MissionStats for the mission rating.
## Wrong answers never lock the player out; after max_wrong_before_solution of them a
## "Show solution" button appears (with a rating penalty).
## Subclasses override _setup(), _reveal_solution() and _focus_first(), and call check_answer().

signal finished(success: bool)

@export var max_wrong_before_solution: int = 3
@export var hint_speaker: String = "Patch"
## Seconds the success message shows before the panel closes.
@export var close_delay: float = 1.4
@export var success_color: Color = Color(0.45, 1.0, 0.55)
@export var fail_color: Color = Color(1.0, 0.5, 0.4)

@export_group("Nodes")
@export var title_label: Label
@export var prompt_label: Label
@export var feedback_label: Label
@export var hint_button: Button
@export var solution_button: Button
@export var close_button: Button

var puzzle_id: String = ""
var data: Dictionary = {}

var _hints_used: int = 0
var _wrong: int = 0
var _done: bool = false
var _closed: bool = false
var _was_paused: bool = false


## The GameState flag set when a puzzle is solved (stations read it to stay solved after loading).
static func solved_flag(id: String) -> String:
	return "puzzle_solved:" + id


## Call after adding the puzzle to the tree.
func open(id: String, puzzle_data: Dictionary) -> void:
	puzzle_id = id
	data = puzzle_data
	_was_paused = get_tree().paused
	get_tree().paused = true
	title_label.text = str(data.get("title", ""))
	prompt_label.text = str(data.get("prompt", ""))
	feedback_label.text = ""
	solution_button.visible = false
	hint_button.pressed.connect(_on_hint_pressed)
	solution_button.pressed.connect(_on_solution_pressed)
	close_button.pressed.connect(close.bind(false))
	_update_hint_button()
	_setup()
	_focus_first()


func _setup() -> void:
	pass


func _reveal_solution() -> void:
	pass


func _focus_first() -> void:
	close_button.grab_focus()


## Subclasses call this when the player submits an answer.
func check_answer(correct: bool, success_message: String = "") -> void:
	if _done:
		return
	if correct:
		_succeed(success_message if success_message != "" else JsonData.ui("puzzle_correct"))
		return
	_wrong += 1
	MissionStats.record_puzzle_wrong(puzzle_id)
	if _wrong >= max_wrong_before_solution:
		solution_button.visible = true
		show_feedback(JsonData.ui("puzzle_offer_solution"), fail_color)
	else:
		show_feedback(JsonData.ui("puzzle_wrong"), fail_color)


func show_feedback(text: String, color: Color) -> void:
	feedback_label.text = text
	feedback_label.add_theme_color_override(&"font_color", color)


func close(success: bool) -> void:
	if _closed:
		return
	_closed = true
	get_tree().paused = _was_paused
	finished.emit(success)
	queue_free()


func _succeed(message: String) -> void:
	_done = true
	MissionStats.record_puzzle_solved(puzzle_id)
	GameState.set_flag(solved_flag(puzzle_id), true)
	GameState.unlock_codex(str(data.get("unlocks_codex", "")))
	show_feedback(message, success_color)
	hint_button.disabled = true
	solution_button.disabled = true
	get_tree().create_timer(close_delay).timeout.connect(close.bind(true))


func _on_hint_pressed() -> void:
	var hints: Array = data.get("hints", [])
	if _hints_used >= hints.size():
		return
	DialogueManager.say(hint_speaker, str(hints[_hints_used]))
	_hints_used += 1
	MissionStats.record_puzzle_hint(puzzle_id)
	_update_hint_button()


func _update_hint_button() -> void:
	var left: int = maxi(data.get("hints", []).size() - _hints_used, 0)
	hint_button.text = JsonData.ui("puzzle_hint_button") % left
	hint_button.disabled = left == 0


func _on_solution_pressed() -> void:
	MissionStats.record_puzzle_solution_shown(puzzle_id)
	_reveal_solution()
	_succeed(JsonData.ui("puzzle_solution_shown"))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _done:
		get_viewport().set_input_as_handled()
		close(false)
