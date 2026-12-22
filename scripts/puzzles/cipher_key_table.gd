class_name CipherKeyTable
extends GridContainer
## The key sheet for a substitution cipher: two rows of letters. Either sorted by secret letter
## (find the secret letter on top, read the real letter under it) or, on Hard, written the way the
## sheet was made: real letters on top, the secret letter each one becomes underneath.
## One column can be highlighted. Always laid out left to right.

@export var cell_width: float = 21.0
@export var font_size: int = 16
@export var label_font_size: int = 13
@export var secret_color: Color = Color(1.0, 0.85, 0.4)
@export var real_color: Color = Color(0.55, 1.0, 0.65)
@export var label_color: Color = Color(0.6, 0.7, 0.8)
@export var highlight_color: Color = Color(0.3, 1.0, 0.5, 0.3)
@export var unknown_letter: String = "?"

## Column index (0-25) for each secret letter, so highlight() can find it.
var _column_of_secret: Dictionary[int, int] = {}
var _panels: Array[PanelContainer] = []
var _highlight_style: StyleBoxFlat


## key: the 26 secret letters for A..Z. secret_first: sort by secret letter (easier).
## known: false = the player hasn't found the sheet yet, so letters show as "?".
func build(key: String, secret_first: bool, known: bool) -> void:
	for child: Node in get_children():
		child.queue_free()
	_panels.clear()
	_column_of_secret.clear()
	_highlight_style = StyleBoxFlat.new()
	_highlight_style.bg_color = highlight_color
	columns = 27
	var pairs: Array[Vector2i] = []  # x = secret letter, y = real letter
	for real: int in 26:
		pairs.append(Vector2i(key.unicode_at(real) - 65 if real < key.length() else real, real))
	if secret_first:
		pairs.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x)
	var top_secret: bool = secret_first
	_add_row(JsonData.ui("tutorial_row_secret" if top_secret else "tutorial_row_real"), pairs, top_secret, known)
	_add_row(JsonData.ui("tutorial_row_real" if top_secret else "tutorial_row_secret"), pairs, not top_secret, known)
	for i: int in pairs.size():
		_column_of_secret[pairs[i].x] = i


## Lights up the column of this secret letter (0 = A), or nothing for -1.
func highlight(secret_letter: int) -> void:
	var column: int = _column_of_secret.get(secret_letter, -1)
	for i: int in _panels.size():
		var lit: bool = i % 26 == column
		_panels[i].add_theme_stylebox_override(&"panel", _highlight_style if lit else StyleBoxEmpty.new())


func _add_row(title: String, pairs: Array[Vector2i], show_secret: bool, known: bool) -> void:
	add_child(_make_label(title + " ", label_font_size, label_color, 0.0))
	for pair: Vector2i in pairs:
		var letter: String = char(65 + (pair.x if show_secret else pair.y)) if known else unknown_letter
		var panel: PanelContainer = PanelContainer.new()
		panel.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(_make_label(letter, font_size, secret_color if show_secret else real_color, cell_width))
		add_child(panel)
		_panels.append(panel)


func _make_label(value: String, size: int, color: Color, width: float) -> Label:
	var label: Label = Label.new()
	label.text = value
	label.custom_minimum_size = Vector2(width, 0.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	return label
