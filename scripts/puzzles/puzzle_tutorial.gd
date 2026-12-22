class_name PuzzleTutorial
extends CanvasLayer
## Step-by-step tutorial from data/tutorials/<id>.json, shown the first time the player meets a puzzle
## type and replayable from the Codex. Step kinds: "text" (what the puzzle is), "shift" / "substitute" /
## "fill" / "check" (animated worked example), "practice" (type the answer) and "pick" (select the fake line).
## Text is written in English and shown in the game language. Pauses the game while open.

signal finished

@export var tutorials_folder: String = "res://data/tutorials/"
@export var correct_color: Color = Color(0.45, 1.0, 0.55)
@export var wrong_color: Color = Color(1.0, 0.5, 0.4)

@export_group("Nodes")
@export var title_label: Label
@export var step_label: Label
@export var text_label: Label
@export var demo: TutorialDemo
@export var practice_row: Control
@export var answer_edit: LineEdit
@export var check_button: Button
@export var pick_list: VBoxContainer
@export var feedback_label: Label
@export var back_button: Button
@export var replay_button: Button
@export var skip_button: Button
@export var next_button: Button

var tutorial_id: String = ""
var _steps: Array = []
var _index: int = 0
var _replay: bool = false
var _was_paused: bool = false
var _closed: bool = false


static func seen_flag(id: String) -> String:
	return "tutorial_seen:" + id


## The tutorial for a puzzle: its "tutorial" field, else the cipher kind ("caesar"), else its type.
static func id_for(puzzle_data: Dictionary) -> String:
	var type: String = str(puzzle_data.get("type", ""))
	var fallback: String = str(puzzle_data.get("cipher", "caesar")) if type == "cipher" else type
	return str(puzzle_data.get("tutorial", fallback))


func exists(id: String) -> bool:
	return FileAccess.file_exists(tutorials_folder + id + ".json")


## replay = true when opened from the Codex (the last button says "Finish").
func open(id: String, replay: bool = false) -> void:
	tutorial_id = id
	_replay = replay
	var data: Dictionary = JsonData.load_dict(tutorials_folder + id + ".json")
	_steps = data.get("steps", [])
	_was_paused = get_tree().paused
	get_tree().paused = true
	title_label.text = tr(str(data.get("title", "")))
	back_button.pressed.connect(_go.bind(-1))
	next_button.pressed.connect(_on_next_pressed)
	skip_button.pressed.connect(_finish)
	replay_button.pressed.connect(_replay_demo)
	check_button.pressed.connect(_check_typed)
	answer_edit.text_submitted.connect(_on_text_submitted)
	if _steps.is_empty():
		_finish.call_deferred()
		return
	_show_step()


func _show_step() -> void:
	var step: Dictionary = _steps[_index]
	var kind: String = str(step.get("kind", "text"))
	step_label.text = JsonData.ui("tutorial_step") % [_index + 1, _steps.size()]
	text_label.text = tr(str(step.get("text", "")))
	feedback_label.text = ""
	var animated: bool = kind in ["shift", "substitute", "fill", "check"]
	demo.visible = animated or (kind == "practice" and (step.has("secret") or step.has("clues")))
	if demo.visible:
		demo.play(step, animated)
	replay_button.visible = animated
	practice_row.visible = kind == "practice"
	pick_list.visible = kind == "pick"
	_build_pick_buttons(step if kind == "pick" else {})
	back_button.disabled = _index == 0
	var last: bool = _index == _steps.size() - 1
	next_button.text = JsonData.ui("tutorial_next") if not last \
			else JsonData.ui("tutorial_finish" if _replay else "tutorial_start_puzzle")
	if kind == "practice":
		answer_edit.text = ""
		answer_edit.grab_focus.call_deferred()
	elif kind == "pick" and pick_list.get_child_count() > 0:
		(pick_list.get_child(0) as Button).grab_focus.call_deferred()
	else:
		next_button.grab_focus.call_deferred()


func _go(direction: int) -> void:
	_index = clampi(_index + direction, 0, _steps.size() - 1)
	_show_step()


func _on_next_pressed() -> void:
	if _index >= _steps.size() - 1:
		_finish()
	else:
		_go(1)


func _replay_demo() -> void:
	demo.play(_steps[_index], true)


func _on_text_submitted(_text: String) -> void:
	_check_typed()


## Letters and digits only, so "dog", "D O G" and "DOG." all count.
func _check_typed() -> void:
	var step: Dictionary = _steps[_index]
	_show_result(_simplify(answer_edit.text) == _simplify(str(step.get("answer", ""))), step)


func _build_pick_buttons(step: Dictionary) -> void:
	for child: Node in pick_list.get_children():
		child.queue_free()
	var fields: Array = step.get("fields", [])
	for field: Variant in fields:
		var button: Button = Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = "%s:   %s" % [tr(str(field.get("label", ""))), tr(str(field.get("value", "")))]
		button.pressed.connect(_on_pick.bind(field))
		pick_list.add_child(button)


func _on_pick(field: Dictionary) -> void:
	var right: bool = bool(field.get("wrong", false))
	_show_result(right, _steps[_index], tr(str(field.get("reason", ""))) if right else "")


func _show_result(correct: bool, step: Dictionary, extra: String = "") -> void:
	if correct:
		feedback_label.text = JsonData.ui("tutorial_correct") + ("  " + extra if extra != "" else "")
		feedback_label.add_theme_color_override(&"font_color", correct_color)
		next_button.grab_focus()
	else:
		feedback_label.text = JsonData.ui("tutorial_wrong") % tr(str(step.get("hint", "")))
		feedback_label.add_theme_color_override(&"font_color", wrong_color)


func _simplify(value: String) -> String:
	var result: String = ""
	for character: String in value.to_upper():
		if (character >= "A" and character <= "Z") or (character >= "0" and character <= "9"):
			result += character
	return result


func _finish() -> void:
	if _closed:
		return
	_closed = true
	GameState.set_flag(seen_flag(tutorial_id), true)
	get_tree().paused = _was_paused
	finished.emit()
	queue_free()


## Esc skips, read before the answer box sees it (a text box would use the first Esc itself).
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_finish()


## Every other key that the buttons didn't use stops here, so nothing underneath
## (the Codex tabs, the pause menu) reacts while the tutorial is open.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventAction:
		get_viewport().set_input_as_handled()
