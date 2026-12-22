class_name DialogueText
extends Label
## Typewriter text for dialogue boxes. Optional glitch effect (used for SOVEREIGN):
## letters flicker into noise symbols and the text brightness stutters.

signal typing_finished

@export var characters_per_second: float = 45.0
@export var glitch_interval: float = 0.08
## Chance per glitch tick that some letters turn into noise.
@export_range(0.0, 1.0) var glitch_chance: float = 0.35
## How many letters get scrambled on a glitch tick.
@export var glitch_letters: int = 2
@export var glitch_symbols: String = "#%&@$/\\|*<>"

var _full_text: String = ""
var _shown: float = 0.0
var _typing: bool = false
var _glitch: bool = false
var _glitch_timer: float = 0.0


func show_line(line_text: String, color: Color, glitch: bool) -> void:
	_full_text = line_text
	text = line_text
	add_theme_color_override(&"font_color", color)
	_glitch = glitch
	self_modulate.a = 1.0
	_shown = 0.0
	visible_characters = 0
	_typing = true


func is_typing() -> bool:
	return _typing


## Shows the whole line at once.
func skip() -> void:
	if _typing:
		_typing = false
		visible_characters = -1
		typing_finished.emit()


func _process(delta: float) -> void:
	if _typing:
		_shown += characters_per_second * delta
		visible_characters = int(_shown)
		if visible_characters >= _full_text.length():
			skip()
	if _glitch:
		_update_glitch(delta)


func _update_glitch(delta: float) -> void:
	_glitch_timer -= delta
	if _glitch_timer > 0.0:
		return
	_glitch_timer = glitch_interval
	if randf() < glitch_chance and _full_text.length() > 0:
		var scrambled: String = _full_text
		for i: int in glitch_letters:
			var index: int = randi() % scrambled.length()
			if scrambled[index] != " ":
				scrambled[index] = glitch_symbols[randi() % glitch_symbols.length()]
		text = scrambled
		self_modulate.a = randf_range(0.6, 0.9)
	else:
		text = _full_text
		self_modulate.a = 1.0
