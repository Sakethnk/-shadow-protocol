extends PuzzleBase
## Cipher terminal: shows an encrypted message; the player types the decrypted text.
## JSON: "cipher": "caesar" with "shift", or "vigenere" with "key" (a word hidden elsewhere in the level).
## Write only the plain "answer"; the encrypted text is made from it. Spaces and punctuation are ignored
## when checking. "show_wheel": true shows the Caesar cipher wheel helper.
## A letter grid shows each secret letter, what the wheel decodes it to (live) and the typed letter.
## Difficulty (Settings): Easy shows the shift / keyword, sets the wheel to the right shift, colours
## typed letters and highlights a letter's answer on the wheel when the mouse is over it.
## Normal is the standard puzzle. Hard hides the shift number and the "wheel says" row.

@export var grid: CipherGrid
@export var grid_caption: Label
@export var shift_info: Label
@export var answer_edit: LineEdit
@export var submit_button: Button
@export var wheel: CipherWheel

var _difficulty: String = "normal"
var _hovered: int = -1


static func caesar(text: String, shift: int) -> String:
	var result: String = ""
	for character: String in text.to_upper():
		var code: int = character.unicode_at(0)
		if code >= 65 and code <= 90:
			result += char(65 + posmod(code - 65 + shift, 26))
		else:
			result += character
	return result


static func vigenere(text: String, key: String) -> String:
	var key_letters: String = _letters_only(key)
	if key_letters.is_empty():
		return text.to_upper()
	var result: String = ""
	var key_index: int = 0
	for character: String in text.to_upper():
		var code: int = character.unicode_at(0)
		if code >= 65 and code <= 90:
			var shift: int = key_letters.unicode_at(key_index % key_letters.length()) - 65
			result += char(65 + (code - 65 + shift) % 26)
			key_index += 1
		else:
			result += character
	return result


static func _letters_only(text: String) -> String:
	var result: String = ""
	for character: String in text.to_upper():
		var code: int = character.unicode_at(0)
		if code >= 65 and code <= 90:
			result += character
	return result


func _setup() -> void:
	_difficulty = SaveSystem.get_difficulty()
	var easy: bool = _difficulty == "easy"
	var answer: String = str(data.get("answer", ""))
	var is_caesar: bool = data.get("cipher", "caesar") == "caesar"
	var shift: int = int(data.get("shift", 3))
	var key: String = _letters_only(str(data.get("key", "")))
	wheel.visible = is_caesar and bool(data.get("show_wheel", true))
	wheel.show_number = _difficulty != "hard"
	shift_info.visible = easy
	shift_info.text = JsonData.ui("cipher_shift_info") % shift if is_caesar else JsonData.ui("cipher_key_info") % key
	grid.show_wheel_row = wheel.visible and _difficulty != "hard"
	grid.color_typed = easy
	grid.build(caesar(answer, shift) if is_caesar else vigenere(answer, key), _key_line(answer, key, easy and not is_caesar))
	grid_caption.text = JsonData.ui("cipher_grid_caption_wheel" if grid.show_wheel_row else "cipher_grid_caption")
	wheel.set_shift(shift if easy and wheel.visible else 0)
	wheel.shift_changed.connect(_refresh.unbind(1))
	grid.letter_hovered.connect(_on_letter_hovered)
	answer_edit.text_changed.connect(_refresh.unbind(1))
	submit_button.pressed.connect(_submit)
	answer_edit.text_submitted.connect(_on_text_submitted)
	_refresh()


## On Easy Vigenere: under each letter, its key letter and how far it moves back ("L 11").
func _key_line(answer: String, key: String, show: bool) -> PackedStringArray:
	var line: PackedStringArray = []
	if not show or key.is_empty():
		return line
	for i: int in _letters_only(answer).length():
		var key_letter: String = key[i % key.length()]
		line.append("%s %d" % [key_letter, key_letter.unicode_at(0) - 65])
	return line


func _refresh() -> void:
	grid.set_wheel_shift(wheel.shift)
	var next_letter: int = grid.set_typed(_letters_only(answer_edit.text), _letters_only(str(data.get("answer", ""))))
	wheel.highlight(_hovered if _hovered >= 0 else next_letter)


## Easy only: the mouse over a secret letter lights up its slot on the wheel (set to the right shift).
func _on_letter_hovered(letter: int) -> void:
	if _difficulty == "easy":
		_hovered = letter
		_refresh()


func _focus_first() -> void:
	answer_edit.grab_focus()


func _on_text_submitted(_text: String) -> void:
	_submit()


func _submit() -> void:
	check_answer(_letters_only(answer_edit.text) == _letters_only(str(data.get("answer", ""))))


func _reveal_solution() -> void:
	answer_edit.text = str(data.get("answer", ""))
	_refresh()
