extends CanvasLayer
## Earpiece radio box at the bottom of the screen: speaker portrait colour, name and typed text.
## The game keeps running. A line stays up for a moment after it finishes typing.
## Driven by the DialogueManager autoload. The "Explain in my language" button (or H / gamepad Back,
## handled by DialogueManager) pauses and explains the line.

signal line_finished
signal explain_requested

## Seconds a line stays after typing finishes.
@export var hold_time: float = 1.4
## Extra seconds per character, so long lines stay longer.
@export var hold_per_character: float = 0.025
@export var panel: Control
@export var portrait: ColorRect
@export var name_label: Label
@export var line_text: DialogueText
@export var explain_button: Button

var _hold: float = -1.0


func _ready() -> void:
	line_text.typing_finished.connect(_on_typing_finished)
	explain_button.pressed.connect(explain_requested.emit)
	hide_box()


func show_line(speaker: String, style: Dictionary, text: String) -> void:
	panel.visible = true
	name_label.text = speaker
	portrait.color = Color.html(str(style.get("portrait", "#8a93a6")))
	_hold = -1.0
	explain_button.text = Localization.explain_button_text() + "  [H]"
	line_text.show_line(text, Color.html(str(style.get("text", "#ffffff"))), bool(style.get("glitch", false)))


func hide_box() -> void:
	panel.visible = false
	_hold = -1.0


func _on_typing_finished() -> void:
	_hold = hold_time + hold_per_character * line_text.text.length()


func _process(delta: float) -> void:
	if _hold < 0.0:
		return
	_hold -= delta
	if _hold <= 0.0:
		_hold = -1.0
		line_finished.emit()
