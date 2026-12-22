class_name CipherGrid
extends HFlowContainer
## Letter-by-letter view of a cipher message. Each column shows the secret letter, what the cipher wheel
## (or the key sheet) turns it into (updates live), the letter the player typed, and optionally a
## line under it (the key letter on Easy Vigenere). The next letter to type is highlighted.
## Emits letter_hovered with the secret letter (0 = A ... 25 = Z) when the mouse is over a column,
## and -1 when it leaves. Words wrap as a whole; always laid out left to right.

signal letter_hovered(secret_letter: int)

@export var cell_width: float = 26.0
@export var secret_font_size: int = 24
@export var row_font_size: int = 18
@export var extra_font_size: int = 12
@export var secret_color: Color = Color(1.0, 0.85, 0.4)
@export var wheel_color: Color = Color(0.55, 0.75, 1.0)
@export var typed_color: Color = Color(1, 1, 1)
@export var right_color: Color = Color(0.45, 1.0, 0.55)
@export var wrong_color: Color = Color(1.0, 0.45, 0.4)
@export var extra_color: Color = Color(0.7, 0.7, 0.75)
@export var current_color: Color = Color(0.3, 0.9, 0.5, 0.25)
@export var empty_letter: String = "_"

var show_wheel_row: bool = true
## On Easy: typed letters turn green when right, red when wrong.
var color_typed: bool = false

## One entry per letter column: {"letter": int, "panel": PanelContainer, "wheel": Label, "typed": Label}.
var _columns: Array[Dictionary] = []
var _current_style: StyleBoxFlat


func build(secret: String, extras: PackedStringArray) -> void:
	for child: Node in get_children():
		child.queue_free()
	_columns.clear()
	_current_style = StyleBoxFlat.new()
	_current_style.bg_color = current_color
	var word: HBoxContainer = null
	for character: String in secret.to_upper():
		if character == " ":
			word = null
			continue
		if word == null:
			word = HBoxContainer.new()
			word.add_theme_constant_override(&"separation", 2)
			add_child(word)
		var code: int = character.unicode_at(0) - 65
		var is_letter: bool = code >= 0 and code < 26
		var extra: String = extras[_columns.size()] if is_letter and _columns.size() < extras.size() else ""
		word.add_child(_make_column(character, code if is_letter else -1, extra))


func set_wheel_shift(shift: int) -> void:
	var decoded: PackedStringArray = []
	for letter: int in 26:
		decoded.append(char(65 + posmod(letter - shift, 26)))
	set_decoded(decoded)


## The middle row from a lookup: decoded[secret letter] = the real letter it stands for.
func set_decoded(decoded: PackedStringArray) -> void:
	for column: Dictionary in _columns:
		var wheel: Label = column["wheel"]
		wheel.visible = show_wheel_row
		wheel.text = decoded[int(column["letter"])]


## Shows the typed letters under the secret ones and highlights the next one.
## Returns the secret letter of that next column (-1 when all are typed).
func set_typed(typed: String, answer: String) -> int:
	var next_letter: int = -1
	for i: int in _columns.size():
		var column: Dictionary = _columns[i]
		var label: Label = column["typed"]
		label.text = typed[i] if i < typed.length() else empty_letter
		var color: Color = typed_color
		if color_typed and i < typed.length() and i < answer.length():
			color = right_color if typed[i] == answer[i] else wrong_color
		label.add_theme_color_override(&"font_color", color)
		var is_next: bool = i == typed.length()
		(column["panel"] as PanelContainer).add_theme_stylebox_override(&"panel", _current_style if is_next else StyleBoxEmpty.new())
		if is_next:
			next_letter = int(column["letter"])
	return next_letter


func _make_column(character: String, letter: int, extra: String) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 0)
	panel.add_child(box)
	box.add_child(_make_label(character, secret_font_size, secret_color))
	var wheel: Label = _make_label("", row_font_size, wheel_color)
	var typed: Label = _make_label(empty_letter if letter >= 0 else "", row_font_size, typed_color)
	box.add_child(wheel)
	box.add_child(typed)
	if extra != "":
		box.add_child(_make_label(extra, extra_font_size, extra_color))
	if letter >= 0:
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.mouse_entered.connect(letter_hovered.emit.bind(letter))
		panel.mouse_exited.connect(letter_hovered.emit.bind(-1))
		_columns.append({"letter": letter, "panel": panel, "wheel": wheel, "typed": typed})
	return panel


func _make_label(value: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = value
	label.custom_minimum_size = Vector2(cell_width, 0.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	return label
