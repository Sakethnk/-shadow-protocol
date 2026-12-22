extends Control
## Codex menu, opened from the pause menu. Three tabs: "Intel" (story files), "Codex" (spy history
## and international relations) and "Tutorials" (replay any puzzle tutorial from data/tutorials/).
## Entries come from data/codex.json; ones not found yet show as "???".
## Left/right switches tabs, Esc or Back closes.

signal closed

@export var locked_title: String = "???"
@export var tabs: TabContainer
@export var intel_list: ItemList
@export var intel_text: Label
@export var codex_list: ItemList
@export var codex_text: Label
@export var back_button: Button
@export var tutorial_list: ItemList
@export var tutorial_text: Label
@export var play_button: Button
@export var tutorials_folder: String = "res://data/tutorials/"
@export var tutorial_scene: PackedScene = preload("res://scenes/puzzles/puzzle_tutorial.tscn")

var _intel_entries: Array = []
var _codex_entries: Array = []
## Tutorial ids, sorted by their "order" field.
var _tutorials: Array[String] = []


func _ready() -> void:
	intel_list.item_selected.connect(_on_item_selected.bind(&"intel"))
	codex_list.item_selected.connect(_on_item_selected.bind(&"codex"))
	back_button.pressed.connect(close)
	tutorial_list.item_selected.connect(_on_tutorial_selected)
	tutorial_list.item_activated.connect(_play_tutorial.unbind(1))
	play_button.pressed.connect(_play_tutorial)
	tabs.tab_changed.connect(_on_tab_changed)
	visible = false


func open() -> void:
	visible = true
	_intel_entries = GameState.get_entries(&"intel")
	_codex_entries = GameState.get_entries(&"codex")
	_fill(intel_list, intel_text, _intel_entries, GameState.collected_intel)
	_fill(codex_list, codex_text, _codex_entries, GameState.codex_entries)
	_fill_tutorials()
	_on_tab_changed(tabs.current_tab)


func close() -> void:
	visible = false
	closed.emit()


func _fill(list: ItemList, text: Label, entries: Array, unlocked: Array[String]) -> void:
	list.clear()
	for entry: Variant in entries:
		var found: bool = unlocked.has(str(entry.get("id", "")))
		list.add_item(tr(str(entry.get("title", ""))) if found else locked_title)
	text.text = JsonData.ui("codex_empty") if unlocked.is_empty() else ""
	if not unlocked.is_empty():
		for i: int in entries.size():
			if unlocked.has(str(entries[i].get("id", ""))):
				list.select(i)
				_show(entries[i], true, text)
				break


func _on_item_selected(index: int, kind: StringName) -> void:
	var entries: Array = _intel_entries if kind == &"intel" else _codex_entries
	var unlocked: Array[String] = GameState.collected_intel if kind == &"intel" else GameState.codex_entries
	var entry: Dictionary = entries[index]
	_show(entry, unlocked.has(str(entry.get("id", ""))), intel_text if kind == &"intel" else codex_text)


func _show(entry: Dictionary, found: bool, text: Label) -> void:
	text.text = "%s\n\n%s" % [tr(str(entry.get("title", ""))), tr(str(entry.get("text", "")))] if found else JsonData.ui("codex_locked")


func _fill_tutorials() -> void:
	_tutorials.clear()
	tutorial_list.clear()
	var files: Array[String] = []
	for file: String in DirAccess.get_files_at(tutorials_folder):
		if file.get_extension() == "json":
			files.append(file.get_basename())
	files.sort_custom(func(a: String, b: String) -> bool: return _tutorial(a).get("order", 99) < _tutorial(b).get("order", 99))
	for id: String in files:
		_tutorials.append(id)
		tutorial_list.add_item(tr(str(_tutorial(id).get("title", id))))
	tutorial_text.text = JsonData.ui("codex_tutorial_pick")
	if not _tutorials.is_empty():
		tutorial_list.select(0)
		_on_tutorial_selected(0)


func _tutorial(id: String) -> Dictionary:
	return JsonData.load_dict(tutorials_folder + id + ".json")


func _on_tutorial_selected(index: int) -> void:
	var steps: Array = _tutorial(_tutorials[index]).get("steps", [])
	tutorial_text.text = tr(str(steps[0].get("text", ""))) if not steps.is_empty() else ""


func _play_tutorial() -> void:
	var selected: PackedInt32Array = tutorial_list.get_selected_items()
	if selected.is_empty():
		return
	var tutorial: PuzzleTutorial = tutorial_scene.instantiate() as PuzzleTutorial
	add_child(tutorial)
	tutorial.finished.connect(tutorial_list.grab_focus)
	tutorial.open(_tutorials[selected[0]], true)


func _on_tab_changed(tab: int) -> void:
	[intel_list, codex_list, tutorial_list][tab].grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		var step: int = 1 if event.is_action_pressed("ui_right") else -1
		tabs.current_tab = posmod(tabs.current_tab + step, tabs.get_tab_count())
