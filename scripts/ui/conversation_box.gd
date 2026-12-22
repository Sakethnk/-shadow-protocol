extends CanvasLayer
## Conversation box: the game is paused while it's open. Shows the speaker, typed text and
## 2-4 choice buttons. Advance with Enter/Space/E, a click, or gamepad A. Pick choices with
## the mouse, arrow keys or D-pad + Enter/A, or number keys 1-4. Driven by DialogueManager.
## The "Explain in my language" button (or H / gamepad Back) asks for the explanation panel.

signal advance_requested
signal choice_selected(index: int)
signal explain_requested

@export var root: Control
@export var portrait: ColorRect
@export var name_label: Label
@export var line_text: DialogueText
@export var continue_hint: Control
@export var choice_list: VBoxContainer
@export var click_catcher: Control
@export var explain_button: Button

var _choices: Array[String] = []


func _ready() -> void:
	line_text.typing_finished.connect(_on_typing_finished)
	click_catcher.gui_input.connect(_on_click_catcher_input)
	explain_button.pressed.connect(explain_requested.emit)
	hide_box()


func show_line(speaker: String, style: Dictionary, text: String, choices: Array[String]) -> void:
	root.visible = true
	name_label.text = speaker
	portrait.color = Color.html(str(style.get("portrait", "#8a93a6")))
	_choices = choices
	_clear_choices()
	continue_hint.visible = false
	explain_button.text = Localization.explain_button_text() + "  [H]"
	line_text.show_line(text, Color.html(str(style.get("text", "#ffffff"))), bool(style.get("glitch", false)))


func hide_box() -> void:
	root.visible = false
	_clear_choices()


func _on_typing_finished() -> void:
	if _choices.is_empty():
		continue_hint.visible = true
		return
	for i: int in _choices.size():
		var button: Button = Button.new()
		button.text = "%d. %s" % [i + 1, _choices[i]]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(choice_selected.emit.bind(i))
		choice_list.add_child(button)
	(choice_list.get_child(0) as Button).grab_focus()


func _clear_choices() -> void:
	for child: Node in choice_list.get_children():
		child.queue_free()


func _showing_choices() -> bool:
	return not _choices.is_empty() and not line_text.is_typing()


func _unhandled_input(event: InputEvent) -> void:
	if not root.visible:
		return
	if event.is_action_pressed("explain"):
		get_viewport().set_input_as_handled()
		explain_requested.emit()
		return
	if _showing_choices():
		var key: InputEventKey = event as InputEventKey
		if key != null and key.pressed and not key.echo:
			var index: int = key.physical_keycode - KEY_1
			if index >= 0 and index < _choices.size():
				get_viewport().set_input_as_handled()
				choice_selected.emit(index)
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_advance()


func _on_click_catcher_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and not _showing_choices():
		_advance()


func _advance() -> void:
	if line_text.is_typing():
		line_text.skip()
	else:
		advance_requested.emit()
