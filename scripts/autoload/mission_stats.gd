extends Node
## Autoload "MissionStats": how Agent Hunt dealt with enemies this mission, for the mission rating.
## Methods: "lethal" (pistol, rifle), "tranquilizer", "melee" (punches and kicks), "takedown" (silent grab).

signal stats_changed

## Print each knockout and the running totals to the Output panel.
@export var log_to_output: bool = true

var shots: Dictionary[StringName, int] = {}
var hits: Dictionary[StringName, int] = {}
## Enemies knocked out or killed, by the method of the final blow.
var downs: Dictionary[StringName, int] = {}


func reset_mission() -> void:
	shots.clear()
	hits.clear()
	downs.clear()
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


func used_lethal() -> bool:
	return shots.get(&"lethal", 0) > 0 or downs.get(&"lethal", 0) > 0


func used_tranquilizer() -> bool:
	return shots.get(&"tranquilizer", 0) > 0


func used_melee() -> bool:
	return hits.get(&"melee", 0) > 0 or downs.get(&"takedown", 0) > 0


func summary() -> String:
	return "Used lethal: %s, tranquilizer: %s, melee: %s | downs %s | shots %s" % [
		used_lethal(), used_tranquilizer(), used_melee(), downs, shots]
