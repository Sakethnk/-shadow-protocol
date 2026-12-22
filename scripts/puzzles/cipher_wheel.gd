class_name CipherWheel
extends Control
## Caesar cipher wheel helper. The outer ring is the plain alphabet, the inner ring is rotated
## by the shift. Rotate it with the arrow buttons until the inner letters decode the message.

@export var outer_radius: float = 92.0
@export var inner_radius: float = 66.0
@export var font_size: int = 15
@export var outer_color: Color = Color(0.85, 0.9, 1.0)
@export var inner_color: Color = Color(1.0, 0.8, 0.35)
@export var ring_color: Color = Color(0.4, 0.5, 0.65)
@export var highlight_color: Color = Color(0.3, 1.0, 0.5, 0.35)
@export var left_button: Button
@export var right_button: Button
@export var shift_label: Label

var shift: int = 0


func _ready() -> void:
	left_button.pressed.connect(rotate_wheel.bind(-1))
	right_button.pressed.connect(rotate_wheel.bind(1))
	_update_label()


func rotate_wheel(step: int) -> void:
	shift = posmod(shift + step, 26)
	_update_label()
	queue_redraw()


func _update_label() -> void:
	shift_label.text = JsonData.ui("cipher_wheel_label") % [shift, char(65 + shift)]


func _draw() -> void:
	var center: Vector2 = Vector2(size.x * 0.5, outer_radius + 16.0)
	var font: Font = get_theme_default_font()
	draw_arc(center, outer_radius + 14.0, 0.0, TAU, 64, ring_color, 2.0)
	draw_arc(center, (outer_radius + inner_radius) * 0.5, 0.0, TAU, 64, ring_color, 1.0)
	draw_arc(center, inner_radius - 14.0, 0.0, TAU, 64, ring_color, 2.0)
	# Highlight the slot at the top (A on the outer ring).
	draw_circle(center + Vector2(0.0, -(outer_radius + inner_radius) * 0.5), 18.0, highlight_color)
	for i: int in 26:
		var direction: Vector2 = Vector2.from_angle(-PI * 0.5 + TAU * i / 26.0)
		_draw_letter(font, center + direction * outer_radius, char(65 + i), outer_color)
		_draw_letter(font, center + direction * inner_radius, char(65 + (i + shift) % 26), inner_color)


func _draw_letter(font: Font, at: Vector2, letter: String, color: Color) -> void:
	var text_size: Vector2 = font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, at + Vector2(-text_size.x * 0.5, text_size.y * 0.3), letter,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
