class_name MissionRating
extends CanvasLayer
## End-of-mission rating: time, detections, takedowns (lethal / non-lethal), intel found and hints
## used, scored into a grade (S, A, B or C). Then Continue opens the debrief quiz.
## Score: start_score, minus penalties, plus bonuses; the grade thresholds are below.
## Pauses the game while open.

signal closed

@export_group("Scoring")
@export var start_score: int = 100
@export var detection_penalty: int = 10
@export var lethal_penalty: int = 5
@export var hint_penalty: int = 4
@export var solution_penalty: int = 15
@export var intel_bonus: int = 5
## Finishing faster than the mission's "par_time" (seconds) gives this bonus...
@export var fast_bonus: int = 10
## ...and taking more than twice par_time costs this much.
@export var slow_penalty: int = 10
@export var grade_s: int = 110
@export var grade_a: int = 90
@export var grade_b: int = 70
@export var grade_colors: Dictionary[String, Color] = {
	"S": Color(1.0, 0.85, 0.3), "A": Color(0.5, 1.0, 0.6), "B": Color(0.55, 0.75, 1.0), "C": Color(0.8, 0.7, 0.7),
}

@export_group("Nodes")
@export var title_label: Label
@export var time_value: Label
@export var detections_value: Label
@export var takedowns_value: Label
@export var intel_value: Label
@export var hints_value: Label
@export var grade_label: Label
@export var score_label: Label
@export var continue_button: Button

var _was_paused: bool = false


func _ready() -> void:
	continue_button.pressed.connect(_close)


func open() -> void:
	_was_paused = get_tree().paused
	get_tree().paused = true
	var stats: Node = MissionStats
	var seconds: int = roundi(stats.elapsed)
	var intel_ids: Array = MissionFlow.data.get("intel", [])
	var intel_found: int = 0
	for id: Variant in intel_ids:
		if GameState.collected_intel.has(str(id)):
			intel_found += 1
	var hints: int = stats.total_puzzle("hints")
	title_label.text = MissionFlow.text("name")
	time_value.text = "%d:%02d" % [seconds / 60, seconds % 60]
	detections_value.text = str(stats.detections)
	takedowns_value.text = JsonData.ui("rating_takedowns") % [stats.nonlethal_downs(), stats.lethal_downs()]
	intel_value.text = "%d / %d" % [intel_found, intel_ids.size()]
	hints_value.text = str(hints)
	var score: int = start_score - stats.detections * detection_penalty - stats.lethal_downs() * lethal_penalty
	score -= hints * hint_penalty + stats.total_puzzle("solution_shown") * solution_penalty
	score += intel_found * intel_bonus
	var par: float = float(MissionFlow.data.get("par_time", 900))
	if stats.elapsed <= par:
		score += fast_bonus
	elif stats.elapsed > par * 2.0:
		score -= slow_penalty
	var grade: String = "C"
	if score >= grade_s:
		grade = "S"
	elif score >= grade_a:
		grade = "A"
	elif score >= grade_b:
		grade = "B"
	grade_label.text = grade
	grade_label.add_theme_color_override(&"font_color", grade_colors.get(grade, Color.WHITE))
	score_label.text = JsonData.ui("rating_score") % score
	continue_button.grab_focus.call_deferred()


func _close() -> void:
	get_tree().paused = _was_paused
	closed.emit()
	queue_free()
