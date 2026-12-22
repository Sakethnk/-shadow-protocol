extends Node
## Autoload "SaveSystem": saves progress to user://save.json and loads it when the game starts.
## Saves automatically at checkpoints and at mission end. Holds the last checkpoint (scene, position,
## Hunt's health and ammo, gadget charges) and restarts from it after death or from the pause menu.
## Also stores the settings: master volume, fullscreen, language, help language, puzzle difficulty.

signal checkpoint_reached(checkpoint_id: String)
## Hunt and the guards listen to this: Hunt returns to the checkpoint, guards to their patrol.
signal checkpoint_restart
signal game_saved

@export var save_path: String = "user://save.json"
@export var save_version: int = 1

## Empty until Hunt touches a checkpoint.
var checkpoint: Dictionary = {}
var settings: Dictionary = {
	"master_volume": 1.0,
	"fullscreen": false,
	"language": "en",
	"help_language": "te",
	"difficulty": "normal",
}


func _ready() -> void:
	load_game()
	apply_settings()


func save_game() -> bool:
	var data: Dictionary = GameState.to_dict()
	data["version"] = save_version
	data["checkpoint"] = checkpoint
	data["settings"] = settings
	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("Could not write save file %s" % save_path)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	game_saved.emit()
	return true


func load_game() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not parsed is Dictionary:
		push_warning("Save file %s is damaged; starting fresh." % save_path)
		return
	GameState.from_dict(parsed)
	checkpoint = parsed.get("checkpoint", {})
	settings.merge(parsed.get("settings", {}), true)


func reach_checkpoint(checkpoint_id: String, spot: Vector2, player_state: Dictionary) -> void:
	checkpoint = {
		"scene": get_tree().current_scene.scene_file_path,
		"id": checkpoint_id,
		"position": [spot.x, spot.y],
		"player": player_state,
		"gadget_charges": GameState.gadget_charges.duplicate(),
		"objective": MissionFlow.objective_id,
	}
	save_game()
	checkpoint_reached.emit(checkpoint_id)


## The saved checkpoint if it belongs to the level that is running, otherwise {}.
func get_current_checkpoint() -> Dictionary:
	var scene: Node = get_tree().current_scene
	if scene != null and checkpoint.get("scene", "") == scene.scene_file_path:
		return checkpoint
	return {}


## Forgets the checkpoint if it is in this level (starting the mission over).
func clear_checkpoint_for(scene_path: String) -> void:
	if checkpoint.get("scene", "") == scene_path:
		checkpoint = {}


func get_checkpoint_id() -> String:
	return str(get_current_checkpoint().get("id", ""))


## Respawn after death, or "Restart from checkpoint" in the pause menu.
func restart_from_checkpoint() -> void:
	get_tree().paused = false
	SovereignAI.reset_awareness()
	GameState.gadget_charges = get_current_checkpoint().get("gadget_charges", GameState.gadget_charges)
	checkpoint_restart.emit()


func complete_mission(mission_id: String, unlocks_mission: String) -> void:
	GameState.set_flag("mission_complete:" + mission_id, true)
	if unlocks_mission != "" and not GameState.unlocked_missions.has(unlocks_mission):
		GameState.unlocked_missions.append(unlocks_mission)
	save_game()


## Wipes all progress and writes a fresh save file.
func erase_save() -> void:
	GameState.reset_progress()
	checkpoint = {}
	save_game()


func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	apply_settings()
	save_game()


## "easy", "normal" or "hard" (puzzle help level).
func get_difficulty() -> String:
	return str(settings.get("difficulty", "normal"))


func apply_settings() -> void:
	var language: String = str(settings.get("language", "en"))
	if language != Localization.language:
		Localization.set_language(language)
	var help_language: String = str(settings.get("help_language", "te"))
	if help_language != Localization.help_language:
		Localization.set_help_language(help_language)
	var volume: float = clampf(float(settings.get("master_volume", 1.0)), 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	var fullscreen: bool = bool(settings.get("fullscreen", false))
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	var is_fullscreen: bool = mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen != is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
