extends PuzzleBase
## Forgery check: a document (passport, warrant...) made of labelled fields. Exactly the fields
## marked "wrong": true in the JSON are forged; the player selects them and presses Submit.
## Each field's "reason" is shown after the puzzle is solved.

@export var document_label: Label
@export var field_list: VBoxContainer
@export var submit_button: Button
## How many forged fields the player must find.
@export var fields_to_find: int = 2

var _buttons: Array[Button] = []
var _selection_order: Array[int] = []


func _setup() -> void:
	document_label.text = tr(str(data.get("document", "")))
	var fields: Array = data.get("fields", [])
	for i: int in fields.size():
		var button: Button = Button.new()
		button.toggle_mode = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = "%s:   %s" % [tr(str(fields[i].get("label", ""))), tr(str(fields[i].get("value", "")))]
		button.toggled.connect(_on_field_toggled.bind(i))
		field_list.add_child(button)
		_buttons.append(button)
	submit_button.pressed.connect(_submit)


func _focus_first() -> void:
	if not _buttons.is_empty():
		_buttons[0].grab_focus()


## Keeps at most fields_to_find selected: picking another releases the oldest pick.
func _on_field_toggled(pressed: bool, index: int) -> void:
	if pressed:
		_selection_order.append(index)
		if _selection_order.size() > fields_to_find:
			_buttons[_selection_order.pop_front()].set_pressed_no_signal(false)
	else:
		_selection_order.erase(index)


func _submit() -> void:
	if _selection_order.size() != fields_to_find:
		show_feedback(JsonData.ui("forgery_pick_two"), fail_color)
		return
	var forged: Array[int] = _forged_indices()
	var correct: bool = true
	for index: int in _selection_order:
		if not forged.has(index):
			correct = false
	check_answer(correct, _reasons())


func _forged_indices() -> Array[int]:
	var result: Array[int] = []
	var fields: Array = data.get("fields", [])
	for i: int in fields.size():
		if bool(fields[i].get("wrong", false)):
			result.append(i)
	return result


func _reasons() -> String:
	var lines: PackedStringArray = [JsonData.ui("puzzle_correct")]
	var fields: Array = data.get("fields", [])
	for index: int in _forged_indices():
		lines.append("- %s" % tr(str(fields[index].get("reason", ""))))
	return "\n".join(lines)


func _reveal_solution() -> void:
	_selection_order.clear()
	for i: int in _buttons.size():
		var forged: bool = _forged_indices().has(i)
		_buttons[i].set_pressed_no_signal(forged)
		if forged:
			_selection_order.append(i)


func _on_solution_pressed() -> void:
	MissionStats.record_puzzle_solution_shown(puzzle_id)
	_reveal_solution()
	_succeed(_reasons())
