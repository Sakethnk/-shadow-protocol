class_name TutorialDemo
extends RichTextLabel
## Animated worked example for puzzle tutorials. Builds a list of frames from a tutorial step and
## shows them one after another:
## - "secret" (+ "shift" or "key"): each secret letter steps back through the alphabet to its real letter.
## - "secret" + "alphabet" (the 26 secret letters for A..Z): each secret letter is found on the key sheet
##   and the real letter under it is written down.
## - "clues" + "code": the code slots fill in digit by digit, from each clue in turn.
## - "fields": each document line gets a tick or a cross, with the reason for the fake ones.

@export var frame_time: float = 0.5
@export var highlight_color: Color = Color(1.0, 0.85, 0.3)
@export var label_color: Color = Color(0.6, 0.7, 0.8)
@export var ok_color: Color = Color(0.45, 1.0, 0.55)
@export var wrong_color: Color = Color(1.0, 0.45, 0.4)
@export var ok_mark: String = "✓"
@export var wrong_mark: String = "✗"
@export var empty_slot: String = "_"
## Font size of the key sheet in substitution examples (26 columns must fit).
@export var sheet_font_size: int = 15

var _frames: PackedStringArray = []
var _frame: int = 0
var _timer: float = 0.0
var _animating: bool = false


## animate = false shows only the starting picture (used for practice rounds).
func play(step: Dictionary, animate: bool = true) -> void:
	_frames = _build(step)
	_frame = 0
	_timer = frame_time
	_animating = animate
	text = _frames[0]


func _process(delta: float) -> void:
	if not _animating or _frame >= _frames.size() - 1:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = frame_time
		_frame += 1
		text = _frames[_frame]


func _build(step: Dictionary) -> PackedStringArray:
	if step.has("secret") and step.has("alphabet"):
		return _sheet_frames(step)
	if step.has("secret"):
		return _shift_frames(step)
	if step.has("clues"):
		return _fill_frames(step)
	if step.has("fields"):
		return _check_frames(step)
	return PackedStringArray([""])


# --- Ciphers: letters stepping back ---

func _shift_frames(step: Dictionary) -> PackedStringArray:
	var secret: String = str(step["secret"]).to_upper()
	var key: String = str(step.get("key", "")).to_upper()
	var shifts: Array[int] = []
	var real: PackedStringArray = []
	for i: int in secret.length():
		shifts.append(key.unicode_at(i % key.length()) - 65 if key != "" else int(step.get("shift", 0)))
		real.append(empty_slot)
	var frames: PackedStringArray = [_shift_view(secret, key, shifts, real, -1, "")]
	for i: int in secret.length():
		var trail: String = secret[i]
		if shifts[i] == 0:
			real[i] = secret[i]
			frames.append(_shift_view(secret, key, shifts, real, i, trail + " (0)"))
		for s: int in range(1, shifts[i] + 1):
			real[i] = char(65 + posmod(secret.unicode_at(i) - 65 - s, 26))
			trail += " → " + real[i]
			frames.append(_shift_view(secret, key, shifts, real, i, trail))
	return frames


func _shift_view(secret: String, key: String, shifts: Array[int], real: PackedStringArray,
		current: int, trail: String) -> String:
	var view: String = "[center][table=%d]" % (secret.length() + 1)
	view += _label_cell("tutorial_row_secret")
	for i: int in secret.length():
		view += "[cell]  %s  [/cell]" % secret[i]
	if key != "":
		view += _label_cell("tutorial_row_key")
		for i: int in secret.length():
			view += "[cell]  %s=%d  [/cell]" % [key[i % key.length()], shifts[i]]
	view += _label_cell("tutorial_row_real")
	for i: int in secret.length():
		view += "[cell]  %s  [/cell]" % (_color(real[i], highlight_color) if i == current else real[i])
	view += "[/table][/center]"
	if trail != "":
		view += "\n[center]%s[/center]" % _color(trail, highlight_color)
	return view


# --- Substitution: looking letters up on the key sheet ---

func _sheet_frames(step: Dictionary) -> PackedStringArray:
	var secret: String = str(step["secret"]).to_upper()
	var alphabet: String = str(step["alphabet"]).to_upper()
	var real: PackedStringArray = []
	for i: int in secret.length():
		real.append(empty_slot)
	var frames: PackedStringArray = [_sheet_view(secret, alphabet, real, -1, false)]
	for i: int in secret.length():
		frames.append(_sheet_view(secret, alphabet, real, i, false))
		real[i] = char(65 + maxi(alphabet.find(secret[i]), 0))
		frames.append(_sheet_view(secret, alphabet, real, i, true))
	return frames


## The key sheet sorted by secret letter, with the current letter's column lit, then the word.
func _sheet_view(secret: String, alphabet: String, real: PackedStringArray, current: int, found: bool) -> String:
	var lit: String = secret[current] if current >= 0 else ""
	var view: String = "[center][font_size=%d][table=27]" % sheet_font_size
	var top: String = _label_cell("tutorial_row_secret")
	var bottom: String = _label_cell("tutorial_row_real")
	for code: int in range(65, 91):
		var secret_letter: String = char(code)
		var real_letter: String = char(65 + maxi(alphabet.find(secret_letter), 0))
		var on: bool = secret_letter == lit
		top += "[cell] %s [/cell]" % (_color(secret_letter, highlight_color) if on else secret_letter)
		bottom += "[cell] %s [/cell]" % (_color(real_letter, highlight_color) if on and found else real_letter)
	view += top + bottom + "[/table][/font_size][/center]\n\n"
	view += "[center][table=%d]" % (secret.length() + 1)
	view += _label_cell("tutorial_row_secret")
	for i: int in secret.length():
		view += "[cell]  %s  [/cell]" % (_color(secret[i], highlight_color) if i == current else secret[i])
	view += _label_cell("tutorial_row_real")
	for i: int in secret.length():
		view += "[cell]  %s  [/cell]" % (_color(real[i], highlight_color) if i == current and found else real[i])
	return view + "[/table][/center]"


# --- Keypad: code slots filling from clues ---

func _fill_frames(step: Dictionary) -> PackedStringArray:
	var clues: Array = step["clues"]
	var code: String = str(step.get("code", ""))
	var slots: PackedStringArray = []
	for i: int in code.length():
		slots.append(empty_slot)
	var frames: PackedStringArray = [_fill_view(clues, -1, slots, -1)]
	var per_clue: int = ceili(float(code.length()) / maxf(clues.size(), 1.0))
	for i: int in code.length():
		if code[i] == empty_slot:
			continue
		slots[i] = code[i]
		frames.append(_fill_view(clues, mini(i / per_clue, clues.size() - 1), slots, i))
	return frames


func _fill_view(clues: Array, current_clue: int, slots: PackedStringArray, current_slot: int) -> String:
	var view: String = ""
	for i: int in clues.size():
		var clue: String = tr(str(clues[i]))
		view += "[center]%s[/center]\n" % (_color(clue, highlight_color) if i == current_clue else clue)
	var shown: PackedStringArray = []
	for i: int in slots.size():
		shown.append(_color(slots[i], highlight_color) if i == current_slot else slots[i])
	return view + "\n[center][font_size=40]%s[/font_size][/center]" % "  ".join(shown)


# --- Forgery: checking each line ---

func _check_frames(step: Dictionary) -> PackedStringArray:
	var fields: Array = step["fields"]
	var frames: PackedStringArray = []
	for checked: int in fields.size() + 1:
		var view: String = ""
		for i: int in fields.size():
			var line: String = "%s:  %s" % [tr(str(fields[i].get("label", ""))), tr(str(fields[i].get("value", "")))]
			if i < checked:
				var wrong: bool = bool(fields[i].get("wrong", false))
				line += "   " + _color(wrong_mark if wrong else ok_mark, wrong_color if wrong else ok_color)
				if wrong:
					line += "\n" + _color(tr(str(fields[i].get("reason", ""))), wrong_color)
			view += "[center]%s[/center]\n" % line
		frames.append(view)
	return frames


func _label_cell(ui_key: String) -> String:
	return "[cell]%s  [/cell]" % _color(JsonData.ui(ui_key), label_color)


func _color(value: String, color: Color) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(false), value]
