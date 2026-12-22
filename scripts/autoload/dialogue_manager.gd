extends Node
## Autoload "DialogueManager": plays dialogue from JSON files in data/dialogue/.
## Style "earpiece": radio box at the bottom, the game keeps running, lines play one after another.
## Style "conversation": the game pauses, lines can branch with "goto" and offer 2-4 "choices".
## Lines and choices can set story flags ("set_flags") and change trust ("trust") in GameState.
## Speaker colours and the SOVEREIGN glitch come from data/dialogue/speakers.json.

signal conversation_started(path: String)
signal conversation_finished(path: String)

@export var speakers_path: String = "res://data/dialogue/speakers.json"
@export var earpiece_scene: PackedScene = preload("res://scenes/ui/earpiece_box.tscn")
@export var conversation_scene: PackedScene = preload("res://scenes/ui/conversation_box.tscn")

var _earpiece: CanvasLayer
var _conversation: CanvasLayer
var _earpiece_queue: Array[Dictionary] = []
var _earpiece_busy: bool = false

var _lines: Array = []
var _index: int = -1
var _path: String = ""
var _active: bool = false
var _was_paused: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_earpiece = earpiece_scene.instantiate() as CanvasLayer
	_conversation = conversation_scene.instantiate() as CanvasLayer
	add_child(_earpiece)
	add_child(_conversation)
	_earpiece.line_finished.connect(_next_earpiece_line)
	_conversation.advance_requested.connect(_on_advance_requested)
	_conversation.choice_selected.connect(_on_choice_selected)


## Plays a dialogue file. Its "style" decides earpiece or conversation.
func play(path: String) -> void:
	var data: Dictionary = JsonData.load_dict(path)
	var lines: Array = data.get("lines", [])
	if lines.is_empty():
		push_warning("Dialogue file has no lines: %s" % path)
		return
	if data.get("style", "earpiece") == "conversation":
		_start_conversation(path, lines)
	else:
		for line: Variant in lines:
			if line is Dictionary:
				_queue_earpiece(line)


## One earpiece line from code (puzzle hints, for example). The text itself should come from JSON.
func say(speaker: String, text: String) -> void:
	_queue_earpiece({"speaker": speaker, "text": text})


func is_conversation_active() -> bool:
	return _active


func get_speaker_style(speaker: String) -> Dictionary:
	var speakers: Dictionary = JsonData.load_dict(speakers_path)
	return speakers.get(speaker, speakers.get("default", {}))


# --- Earpiece ---

func _queue_earpiece(line: Dictionary) -> void:
	_earpiece_queue.append(line)
	if not _earpiece_busy:
		_next_earpiece_line()


func _next_earpiece_line() -> void:
	if _earpiece_queue.is_empty():
		_earpiece_busy = false
		_earpiece.hide_box()
		return
	_earpiece_busy = true
	var line: Dictionary = _earpiece_queue.pop_front()
	_apply_effects(line)
	var speaker: String = str(line.get("speaker", ""))
	_earpiece.show_line(speaker, get_speaker_style(speaker), str(line.get("text", "")))


# --- Conversation ---

func _start_conversation(path: String, lines: Array) -> void:
	if _active:
		push_warning("A conversation is already playing; ignored %s" % path)
		return
	_active = true
	_path = path
	_lines = lines
	_index = 0
	_was_paused = get_tree().paused
	get_tree().paused = true
	conversation_started.emit(path)
	_show_current_line()


func _show_current_line() -> void:
	if _index < 0 or _index >= _lines.size():
		_end_conversation()
		return
	var line: Dictionary = _lines[_index]
	_apply_effects(line)
	var choices: Array[String] = []
	for choice: Variant in line.get("choices", []):
		choices.append(str(choice.get("text", "...")))
	var speaker: String = str(line.get("speaker", ""))
	_conversation.show_line(speaker, get_speaker_style(speaker), str(line.get("text", "")), choices)


func _on_advance_requested() -> void:
	_go_to(str(_lines[_index].get("goto", "")))


func _on_choice_selected(choice_index: int) -> void:
	var choice: Dictionary = _lines[_index]["choices"][choice_index]
	_apply_effects(choice)
	_go_to(str(choice.get("goto", "")))


## "" = next line, "end" = finish, anything else = the line with that "id".
func _go_to(target: String) -> void:
	if target == "":
		_index += 1
	elif target == "end":
		_index = -1
	else:
		_index = -1
		for i: int in _lines.size():
			if _lines[i].get("id", "") == target:
				_index = i
				break
		if _index == -1:
			push_warning("Dialogue %s: no line with id '%s'" % [_path, target])
	_show_current_line()


func _end_conversation() -> void:
	_conversation.hide_box()
	_active = false
	get_tree().paused = _was_paused
	conversation_finished.emit(_path)


func _apply_effects(entry: Dictionary) -> void:
	var flags: Dictionary = entry.get("set_flags", {})
	for flag: Variant in flags:
		GameState.set_flag(str(flag), flags[flag])
	var trust: Dictionary = entry.get("trust", {})
	for trust_name: Variant in trust:
		GameState.add_trust(str(trust_name), float(trust[trust_name]))
