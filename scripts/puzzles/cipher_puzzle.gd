extends PuzzleBase
## Cipher terminal: shows an encrypted message; the player types the decrypted text.
## JSON: "cipher": "caesar" with "shift", "vigenere" with "key" (a word hidden elsewhere in the level), or
## "substitution" with "key" = the 26 secret letters for A..Z (the key sheet). A substitution puzzle can
## set "requires_intel": the intel id of the key sheet; until it is collected the sheet shows "?".
## Write only the plain "answer"; the encrypted text is made from it. Spaces and punctuation are ignored
## when checking. "show_wheel": true shows the Caesar cipher wheel helper.
## A letter grid shows each secret letter, what the wheel decodes it to (live) and the typed letter.
## Difficulty (Settings): Easy shows the shift / keyword, sets the wheel to the right shift, colours
## typed letters and highlights a letter's answer on the wheel when the mouse is over it.
## Normal is the standard puzzle. Hard hides the shift number and the "wheel says" row.
## Substitution: Easy and Normal sort the key sheet by secret letter (Easy also decodes live);
## Hard shows the sheet as written (real letter on top), so each letter must be looked up backwards.

@export var grid: CipherGrid
@export var grid_caption: Label
@export var shift_info: Label
@export var answer_edit: LineEdit
@export var submit_button: Button
@export var wheel: CipherWheel
@export var key_table: CipherKeyTable
@export var warning_color: Color = Color(1.0, 0.65, 0.3)

var _difficulty: String = "normal"
var _hovered: int = -1
var _has_sheet: bool = true
## Substitution: the real letter for each secret letter.
var _decoded: PackedStringArray = []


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


## key = the 26 secret letters for A..Z.
static func substitute(text: String, key: String) -> String:
	var result: String = ""
	for character: String in text.to_upper():
		var code: int = character.unicode_at(0)
		result += key[code - 65] if code >= 65 and code <= 90 and code - 65 < key.length() else character
	return result


static func _letters_only(text: String) -> String:
	var result: String = ""
	for character: String in text.to_upper():
		var code: int = character.unicode_at(0)
		if code >= 65 and code <= 90:
			result += character
	return result


func _init() -> void:
	_decoded.resize(26)
	_decoded.fill("?")


func _setup() -> void:
	_difficulty = SaveSystem.get_difficulty()
	var easy: bool = _difficulty == "easy"
	var answer: String = str(data.get("answer", ""))
	key_table.visible = data.get("cipher", "caesar") == "substitution"
	if key_table.visible:
		_setup_substitution(answer, easy)
		return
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
	_connect_inputs()


func _connect_inputs() -> void:
	grid.letter_hovered.connect(_on_letter_hovered)
	answer_edit.text_changed.connect(_refresh.unbind(1))
	submit_button.pressed.connect(_submit)
	answer_edit.text_submitted.connect(_on_text_submitted)
	_refresh()


func _setup_substitution(answer: String, easy: bool) -> void:
	var key: String = _letters_only(str(data.get("key", "")))
	var intel: String = str(data.get("requires_intel", ""))
	_has_sheet = intel == "" or GameState.collected_intel.has(intel)
	wheel.visible = false
	key_table.build(key, _difficulty != "hard", _has_sheet)
	shift_info.visible = easy or not _has_sheet
	if _has_sheet:
		shift_info.text = JsonData.ui("cipher_sheet_info")
		shift_info.remove_theme_color_override(&"font_color")
	else:
		shift_info.text = JsonData.ui("cipher_sheet_missing")
		shift_info.add_theme_color_override(&"font_color", warning_color)
	grid.show_wheel_row = easy and _has_sheet
	grid.color_typed = easy
	grid.build(substitute(answer, key), PackedStringArray())
	grid_caption.text = JsonData.ui("cipher_grid_caption_sheet" if grid.show_wheel_row else "cipher_grid_caption")
	for real: int in key.length():
		_decoded[key.unicode_at(real) - 65] = char(65 + real)
	_connect_inputs()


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
	if key_table.visible:
		grid.set_decoded(_decoded)
	else:
		grid.set_wheel_shift(wheel.shift)
	var next_letter: int = grid.set_typed(_letters_only(answer_edit.text), _letters_only(str(data.get("answer", ""))))
	var lit: int = _hovered if _hovered >= 0 else next_letter
	wheel.highlight(lit)
	key_table.highlight(lit if _has_sheet and _difficulty != "hard" else -1)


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
