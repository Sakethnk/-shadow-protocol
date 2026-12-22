extends CanvasLayer
## Post-mission debrief quiz. Asks up to questions_per_quiz questions about the Codex entries
## unlocked during this mission (each entry's "quiz" list in data/codex.json) and awards skill
## points for correct answers. Then shows the mission summary. Pauses the game while open.

signal closed

@export var questions_per_quiz: int = 3
@export var points_per_correct: int = 1
## Extra points for a perfect score.
@export var perfect_bonus: int = 1
@export var correct_color: Color = Color(0.45, 1.0, 0.55)
@export var wrong_color: Color = Color(1.0, 0.5, 0.4)

@export_group("Nodes")
@export var title_label: Label
@export var progress_label: Label
@export var question_label: Label
@export var option_list: VBoxContainer
@export var feedback_label: Label
@export var next_button: Button
@export var continue_button: Button

var _questions: Array[Dictionary] = []
var _index: int = 0
var _correct: int = 0
var _was_paused: bool = false


func _ready() -> void:
	next_button.pressed.connect(_on_next_pressed)
	continue_button.pressed.connect(_close)


func open() -> void:
	_was_paused = get_tree().paused
	get_tree().paused = true
	title_label.text = JsonData.ui("quiz_title")
	_questions = _pick_questions()
	if _questions.is_empty():
		_show_results()
		question_label.text = JsonData.ui("quiz_no_questions")
		return
	_show_question()


## Round-robin over the entries unlocked this mission, so every entry gets a question first.
func _pick_questions() -> Array[Dictionary]:
	var pools: Array[Array] = []
	for id: String in GameState.mission_codex:
		var quiz: Array = GameState.get_entry(&"codex", id).get("quiz", []).duplicate()
		quiz.shuffle()
		if not quiz.is_empty():
			pools.append(quiz)
	var picked: Array[Dictionary] = []
	while picked.size() < questions_per_quiz and not pools.is_empty():
		for pool: Array in pools.duplicate():
			if picked.size() >= questions_per_quiz:
				break
			picked.append(pool.pop_back())
			if pool.is_empty():
				pools.erase(pool)
	return picked


func _show_question() -> void:
	var question: Dictionary = _questions[_index]
	progress_label.text = JsonData.ui("quiz_question_count") % [_index + 1, _questions.size()]
	question_label.text = tr(str(question.get("question", "")))
	feedback_label.text = ""
	next_button.visible = false
	continue_button.visible = false
	for child: Node in option_list.get_children():
		child.queue_free()
	var options: Array = question.get("options", [])
	for i: int in options.size():
		var button: Button = Button.new()
		button.text = tr(str(options[i]))
		button.pressed.connect(_on_option_pressed.bind(i))
		option_list.add_child(button)
	(option_list.get_child(0) as Button).grab_focus.call_deferred()


func _on_option_pressed(choice: int) -> void:
	var question: Dictionary = _questions[_index]
	var answer: int = int(question.get("answer", 0))
	for child: Node in option_list.get_children():
		(child as Button).disabled = true
	if choice == answer:
		_correct += 1
		feedback_label.text = JsonData.ui("quiz_correct")
		feedback_label.add_theme_color_override(&"font_color", correct_color)
	else:
		feedback_label.text = JsonData.ui("quiz_wrong") % tr(str(question["options"][answer]))
		feedback_label.add_theme_color_override(&"font_color", wrong_color)
	var last: bool = _index >= _questions.size() - 1
	next_button.text = JsonData.ui("quiz_finish") if last else JsonData.ui("quiz_next")
	next_button.visible = true
	next_button.grab_focus()


func _on_next_pressed() -> void:
	_index += 1
	if _index < _questions.size():
		_show_question()
	else:
		_show_results()


func _show_results() -> void:
	for child: Node in option_list.get_children():
		child.queue_free()
	next_button.visible = false
	progress_label.text = ""
	var points: int = _correct * points_per_correct
	if not _questions.is_empty() and _correct == _questions.size():
		points += perfect_bonus
	GameState.add_skill_points(points)
	question_label.text = JsonData.ui("quiz_result") % [_correct, _questions.size(), points, GameState.skill_points]
	feedback_label.remove_theme_color_override(&"font_color")
	feedback_label.text = JsonData.ui("quiz_summary") % [
		_count_solved(), MissionStats.total_puzzle("hints"), MissionStats.total_puzzle("wrong"),
		MissionStats.total_puzzle("solution_shown"), _yes_no(MissionStats.used_lethal()),
		_yes_no(MissionStats.used_tranquilizer()), _yes_no(MissionStats.used_melee())]
	continue_button.visible = true
	continue_button.grab_focus()


func _count_solved() -> int:
	return MissionStats.total_puzzle("solved")


func _yes_no(value: bool) -> String:
	return JsonData.ui("yes") if value else JsonData.ui("no")


func _close() -> void:
	MissionStats.reset_mission()
	GameState.mission_codex.clear()
	GameState.mission_intel.clear()
	get_tree().paused = _was_paused
	closed.emit()
	queue_free()
