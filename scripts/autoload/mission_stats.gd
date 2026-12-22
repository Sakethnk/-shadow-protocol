extends Node
## Autoload "MissionStats": how Agent Hunt dealt with enemies this mission, for the mission rating.
## Methods: "lethal" (pistol, rifle), "tranquilizer", "melee" (punches and kicks), "takedown" (silent grab).
## Also records puzzle hints, wrong answers and shown solutions.

signal stats_changed

## Print each knockout and the running totals to the Output panel.
@export var log_to_output: bool = true

var shots: Dictionary[StringName, int] = {}
var hits: Dictionary[StringName, int] = {}
## Enemies knocked out or killed, by the method of the final blow.
var downs: Dictionary[StringName, int] = {}
## Per puzzle id: {"hints": int, "wrong": int, "solution_shown": bool, "solved": bool}.
var puzzles: Dictionary = {}


func reset_mission() -> void:
	shots.clear()
	hits.clear()
	downs.clear()
	puzzles.clear()
	stats_changed.emit()


func record_shot(method: StringName) -> void:
	shots[method] = shots.get(method, 0) + 1
	stats_changed.emit()


func record_hit(method: StringName) -> void:
	hits[method] = hits.get(method, 0) + 1
	stats_changed.emit()


func record_down(method: StringName) -> void:
	downs[method] = downs.get(method, 0) + 1
	stats_changed.emit()
	if log_to_output:
		print("[Mission] enemy down by %s. %s" % [method, summary()])


func record_puzzle_hint(puzzle_id: String) -> void:
	_puzzle(puzzle_id)["hints"] += 1
	stats_changed.emit()


func record_puzzle_wrong(puzzle_id: String) -> void:
	_puzzle(puzzle_id)["wrong"] += 1
	stats_changed.emit()


func record_puzzle_solution_shown(puzzle_id: String) -> void:
	_puzzle(puzzle_id)["solution_shown"] = true
	stats_changed.emit()


func record_puzzle_solved(puzzle_id: String) -> void:
	_puzzle(puzzle_id)["solved"] = true
	stats_changed.emit()
	if log_to_output:
		print("[Mission] puzzle %s solved: %s" % [puzzle_id, puzzles[puzzle_id]])


func total_puzzle(key: String) -> int:
	var total: int = 0
	for entry: Dictionary in puzzles.values():
		total += int(entry[key])
	return total


func _puzzle(puzzle_id: String) -> Dictionary:
	if not puzzles.has(puzzle_id):
		puzzles[puzzle_id] = {"hints": 0, "wrong": 0, "solution_shown": false, "solved": false}
	return puzzles[puzzle_id]


func used_lethal() -> bool:
	return shots.get(&"lethal", 0) > 0 or downs.get(&"lethal", 0) > 0


func used_tranquilizer() -> bool:
	return shots.get(&"tranquilizer", 0) > 0


func used_melee() -> bool:
	return hits.get(&"melee", 0) > 0 or downs.get(&"takedown", 0) > 0


func summary() -> String:
	return "Used lethal: %s, tranquilizer: %s, melee: %s | downs %s | shots %s" % [
		used_lethal(), used_tranquilizer(), used_melee(), downs, shots]
