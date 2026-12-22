class_name CipherWheel
extends Control
## Caesar cipher wheel helper. Outer ring: the secret letter (fixed alphabet). Inner ring: the real
## letter it decodes to at the current shift. Rotate with the arrow buttons; each outer letter sits
## next to its decoded letter. One slot can be highlighted (the letter being typed or hovered).

signal shift_changed(shift: int)

@export var outer_radius: float = 92.0
@export var inner_radius: float = 66.0
@export var font_size: int = 15
@export var outer_color: Color = Color(1.0, 0.85, 0.4)
@export var inner_color: Color = Color(0.55, 1.0, 0.65)
@export var ring_color: Color = Color(0.4, 0.5, 0.65)
@export var highlight_color: Color = Color(0.3, 1.0, 0.5, 0.35)
@export var highlight_radius: float = 15.0
@export var left_button: Button
@export var right_button: Button
@export var shift_label: Label

var shift: int = 0
## False on Hard: the label shows only the letter pair, not the shift number.
var show_number: bool = true
## Secret letter whose slot is highlighted (0 = A), or -1 for none.
var highlighted: int = -1


func _ready() -> void:
	left_button.pressed.connect(rotate_wheel.bind(-1))
	right_button.pressed.connect(rotate_wheel.bind(1))
	_update_label()


func rotate_wheel(step: int) -> void:
	set_shift(shift + step)


func set_shift(value: int) -> void:
	shift = posmod(value, 26)
	_update_label()
	queue_redraw()
	shift_changed.emit(shift)


func highlight(secret_letter: int) -> void:
	highlighted = secret_letter
	queue_redraw()


## "Shift 3:  D → A": secret D decodes to real A at this rotation.
func _update_label() -> void:
	var pair: Array = [char(65 + shift), "A"]
	if show_number:
		shift_label.text = JsonData.ui("cipher_wheel_label") % ([shift] + pair)
	else:
		shift_label.text = JsonData.ui("cipher_wheel_label_hard") % pair


func _draw() -> void:
	var center: Vector2 = Vector2(size.x * 0.5, outer_radius + 16.0)
	var font: Font = get_theme_default_font()
	draw_arc(center, outer_radius + 14.0, 0.0, TAU, 64, ring_color, 2.0)
	draw_arc(center, (outer_radius + inner_radius) * 0.5, 0.0, TAU, 64, ring_color, 1.0)
	draw_arc(center, inner_radius - 14.0, 0.0, TAU, 64, ring_color, 2.0)
	for i: int in 26:
		var direction: Vector2 = Vector2.from_angle(-PI * 0.5 + TAU * i / 26.0)
		if i == highlighted:
			draw_circle(center + direction * outer_radius, highlight_radius, highlight_color)
			draw_circle(center + direction * inner_radius, highlight_radius, highlight_color)
		_draw_letter(font, center + direction * outer_radius, char(65 + i), outer_color)
		_draw_letter(font, center + direction * inner_radius, char(65 + posmod(i - shift, 26)), inner_color)


func _draw_letter(font: Font, at: Vector2, letter: String, color: Color) -> void:
	var text_size: Vector2 = font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, at + Vector2(-text_size.x * 0.5, text_size.y * 0.3), letter,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
