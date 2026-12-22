extends Node
## Autoload "GameState": the player's progress across missions. Story flags, trust values,
## unlocked missions and gadgets, skill points, collected intel and Codex entries.
## SaveSystem writes all of this to user://save.json and reads it back on start.

signal flag_changed(flag: String, value: Variant)
signal trust_changed(trust_name: String, value: float)
## kind is &"intel" or &"codex".
signal entry_unlocked(kind: StringName, id: String, title: String)
signal skill_points_changed(points: int)

@export var codex_path: String = "res://data/codex.json"
@export var trust_min: float = -100.0
@export var trust_max: float = 100.0
## Diplomacy factions, all starting at 0 trust.
@export var factions: Array[String] = ["Northern Accord", "Meridian Union", "Eastern Compact", "Free Ports League"]
@export var starting_missions: Array[String] = ["test_room"]

var flags: Dictionary = {}
var trust: Dictionary = {}
var unlocked_missions: Array[String] = []
var unlocked_gadgets: Array[String] = []
var skill_points: int = 0
var collected_intel: Array[String] = []
var codex_entries: Array[String] = []
## Placeholder until gadgets exist: charges per gadget id. Saved with checkpoints.
var gadget_charges: Dictionary = {}
## Codex entries unlocked during the current mission, for the debrief quiz.
var mission_codex: Array[String] = []
## Intel collected during the current mission, for the mission rating.
var mission_intel: Array[String] = []


func _ready() -> void:
	reset_progress()


func reset_progress() -> void:
	flags.clear()
	trust.clear()
	for faction: String in factions:
		trust[faction] = 0.0
	unlocked_missions = starting_missions.duplicate()
	unlocked_gadgets.clear()
	skill_points = 0
	collected_intel.clear()
	codex_entries.clear()
	gadget_charges.clear()
	mission_codex.clear()
	mission_intel.clear()


func set_flag(flag: String, value: Variant = true) -> void:
	flags[flag] = value
	flag_changed.emit(flag, value)


func get_flag(flag: String, default: Variant = false) -> Variant:
	return flags.get(flag, default)


func add_trust(trust_name: String, amount: float) -> void:
	trust[trust_name] = clampf(float(trust.get(trust_name, 0.0)) + amount, trust_min, trust_max)
	trust_changed.emit(trust_name, trust[trust_name])


func add_skill_points(amount: int) -> void:
	skill_points += amount
	skill_points_changed.emit(skill_points)


## Unlocks a story file from codex.json's "intel" list. Returns false if already collected.
func collect_intel(id: String) -> bool:
	if id == "" or collected_intel.has(id):
		return false
	collected_intel.append(id)
	if not mission_intel.has(id):
		mission_intel.append(id)
	entry_unlocked.emit(&"intel", id, get_entry(&"intel", id).get("title", id))
	return true


## Unlocks an entry from codex.json's "codex" list. Returns false if already unlocked.
func unlock_codex(id: String) -> bool:
	if id == "" or codex_entries.has(id):
		return false
	codex_entries.append(id)
	if not mission_codex.has(id):
		mission_codex.append(id)
	entry_unlocked.emit(&"codex", id, get_entry(&"codex", id).get("title", id))
	return true


## All entries of one kind (&"intel" or &"codex") from codex.json.
func get_entries(kind: StringName) -> Array:
	return JsonData.load_dict(codex_path).get(String(kind), [])


func get_entry(kind: StringName, id: String) -> Dictionary:
	for entry: Variant in get_entries(kind):
		if entry is Dictionary and entry.get("id", "") == id:
			return entry
	return {}


func to_dict() -> Dictionary:
	return {
		"flags": flags,
		"trust": trust,
		"unlocked_missions": unlocked_missions,
		"unlocked_gadgets": unlocked_gadgets,
		"skill_points": skill_points,
		"collected_intel": collected_intel,
		"codex_entries": codex_entries,
		"gadget_charges": gadget_charges,
	}


func from_dict(data: Dictionary) -> void:
	reset_progress()
	flags = data.get("flags", {})
	for trust_name: Variant in data.get("trust", {}):
		trust[str(trust_name)] = float(data["trust"][trust_name])
	unlocked_missions = _strings(data.get("unlocked_missions", starting_missions))
	unlocked_gadgets = _strings(data.get("unlocked_gadgets", []))
	skill_points = int(data.get("skill_points", 0))
	collected_intel = _strings(data.get("collected_intel", []))
	codex_entries = _strings(data.get("codex_entries", []))
	gadget_charges = data.get("gadget_charges", {})


func _strings(values: Variant) -> Array[String]:
	var result: Array[String] = []
	if values is Array:
		for value: Variant in values:
			result.append(str(value))
	return result
