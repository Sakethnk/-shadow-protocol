extends PuzzleBase
## Cipher terminal: shows an encrypted message; the player types the decrypted text.
## JSON: "cipher": "caesar" with "shift", or "vigenere" with "key" (a word hidden elsewhere in the level).
## Write only the plain "answer"; the encrypted text is made from it. Spaces and punctuation are ignored
## when checking. "show_wheel": true shows the Caesar cipher wheel helper.

@export var ciphertext_label: Label
@export var answer_edit: LineEdit
@export var submit_button: Button
@export var wheel: CipherWheel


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
	var answer: String = str(data.get("answer", ""))
	var is_caesar: bool = data.get("cipher", "caesar") == "caesar"
	if is_caesar:
		ciphertext_label.text = caesar(answer, int(data.get("shift", 3)))
	else:
		ciphertext_label.text = vigenere(answer, str(data.get("key", "")))
	wheel.visible = is_caesar and bool(data.get("show_wheel", true))
	submit_button.pressed.connect(_submit)
	answer_edit.text_submitted.connect(_on_text_submitted)


func _focus_first() -> void:
	answer_edit.grab_focus()


func _on_text_submitted(_text: String) -> void:
	_submit()


func _submit() -> void:
	check_answer(_letters_only(answer_edit.text) == _letters_only(str(data.get("answer", ""))))


func _reveal_solution() -> void:
	answer_edit.text = str(data.get("answer", ""))
