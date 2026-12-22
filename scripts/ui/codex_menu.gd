extends Control
## Codex menu, opened from the pause menu. Two tabs: "Intel" (story files) and "Codex"
## (spy history and international relations). Entries come from data/codex.json; ones not
## found yet show as "???". Left/right switches tabs, Esc or Back closes.

signal closed

@export var locked_title: String = "???"
@export var tabs: TabContainer
@export var intel_list: ItemList
@export var intel_text: Label
@export var codex_list: ItemList
@export var codex_text: Label
@export var back_button: Button

var _intel_entries: Array = []
var _codex_entries: Array = []


func _ready() -> void:
	intel_list.item_selected.connect(_on_item_selected.bind(&"intel"))
	codex_list.item_selected.connect(_on_item_selected.bind(&"codex"))
	back_button.pressed.connect(close)
	tabs.tab_changed.connect(_on_tab_changed)
	visible = false


func open() -> void:
	visible = true
	_intel_entries = GameState.get_entries(&"intel")
	_codex_entries = GameState.get_entries(&"codex")
	_fill(intel_list, intel_text, _intel_entries, GameState.collected_intel)
	_fill(codex_list, codex_text, _codex_entries, GameState.codex_entries)
	_on_tab_changed(tabs.current_tab)


func close() -> void:
	visible = false
	closed.emit()


func _fill(list: ItemList, text: Label, entries: Array, unlocked: Array[String]) -> void:
	list.clear()
	for entry: Variant in entries:
		var found: bool = unlocked.has(str(entry.get("id", "")))
		list.add_item(str(entry.get("title", "")) if found else locked_title)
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
	text.text = "%s\n\n%s" % [entry.get("title", ""), entry.get("text", "")] if found else JsonData.ui("codex_locked")


func _on_tab_changed(tab: int) -> void:
	(intel_list if tab == 0 else codex_list).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		tabs.current_tab = 1 - tabs.current_tab
