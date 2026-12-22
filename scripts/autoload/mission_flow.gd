extends Node
## Autoload "MissionFlow": the mission being played (data/missions/<id>.json) and its current
## objective. Objectives are listed in order in the JSON; advance_to() only ever moves forward.
## The HUD shows the objective text and an arrow to the ObjectiveTarget with the same id.
## Mission text is English in the JSON and shown in the current language.

signal objective_changed(objective_id: String)
signal mission_started(mission_id: String)
## A short message for the HUD pop-up (e.g. "Ghost room cleared").
signal toast_requested(text: String)

const TARGET_GROUP: StringName = &"objective_targets"

@export var missions_folder: String = "res://data/missions/"

var mission_id: String = ""
var data: Dictionary = {}
var objective_id: String = ""


## All missions in missions_folder, sorted by their "order".
func list_missions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for file: String in ResourceLoader.list_directory(missions_folder):
		if file.get_extension() == "json":
			var mission: Dictionary = JsonData.load_dict(missions_folder + file)
			if not mission.is_empty():
				result.append(mission)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("order", 0)) < int(b.get("order", 0)))
	return result


func load_mission(id: String) -> Dictionary:
	return JsonData.load_dict(missions_folder + id + ".json")


func is_unlocked(mission: Dictionary) -> bool:
	return bool(mission.get("unlocked_by_default", false)) or GameState.unlocked_missions.has(str(mission.get("id", "")))


## Called by the mission select before loading a mission. fresh = start over: forgets the mission's
## checkpoint and its story flags (those containing the mission's "flag_prefix").
func prepare(id: String, fresh: bool) -> void:
	var mission: Dictionary = load_mission(id)
	if fresh:
		SaveSystem.clear_checkpoint_for(str(mission.get("scene", "")))
		clear_mission_flags(mission)
		SaveSystem.save_game()


func clear_mission_flags(mission: Dictionary) -> void:
	var prefix: String = str(mission.get("flag_prefix", ""))
	if prefix == "":
		return
	for flag: String in GameState.flags.keys():
		if flag.contains(prefix):
			GameState.flags.erase(flag)


## True if the saved checkpoint belongs to this mission's level.
func has_checkpoint(mission: Dictionary) -> bool:
	return str(SaveSystem.checkpoint.get("scene", "")) == str(mission.get("scene", "-"))


func toast(text: String) -> void:
	toast_requested.emit(text)


## Called by a mission level when it starts. fresh = a new attempt (not continuing from a checkpoint):
## clears the mission stats and gives the mission's starting gadgets.
func start(id: String, fresh: bool) -> void:
	mission_id = id
	data = load_mission(id)
	objective_id = ""
	if fresh:
		MissionStats.reset_mission()
		SovereignAI.reset_mission()
		GameState.mission_codex.clear()
		GameState.mission_intel.clear()
		var gadgets: Dictionary = data.get("start_gadgets", {})
		for gadget: Variant in gadgets:
			GameState.gadget_charges[str(gadget)] = int(gadgets[gadget])
	mission_started.emit(id)


func stop() -> void:
	mission_id = ""
	data = {}
	set_objective("")


## The mission's display name, city and so on, translated ("name", "city", "time").
func text(field: String) -> String:
	return tr(str(data.get(field, "")))


func _objectives() -> Array:
	return data.get("objectives", [])


func _index_of(id: String) -> int:
	var list: Array = _objectives()
	for i: int in list.size():
		if list[i].get("id", "") == id:
			return i
	return -1


## Sets the objective even if it is earlier in the list (used when loading a checkpoint).
func set_objective(id: String) -> void:
	if id == objective_id:
		return
	objective_id = id
	objective_changed.emit(id)


## Moves to this objective only if it comes later in the list than the current one.
func advance_to(id: String) -> void:
	if _index_of(id) > _index_of(objective_id):
		set_objective(id)


func objective_text() -> String:
	var index: int = _index_of(objective_id)
	return tr(str(_objectives()[index].get("text", ""))) if index >= 0 else ""


## The ObjectiveTarget node for the current objective (the arrow points at it), or null.
func objective_target() -> Node2D:
	if objective_id == "":
		return null
	for node: Node in get_tree().get_nodes_in_group(TARGET_GROUP):
		var target: ObjectiveTarget = node as ObjectiveTarget
		if target != null and target.objective_id == objective_id:
			return target
	return null
