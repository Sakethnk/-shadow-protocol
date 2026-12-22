extends PuzzleBase
## Keypad lock: enter the code ("code" in the JSON, usually 4 digits) found on notes in the level.
## Use the on-screen buttons (mouse or gamepad) or type digits, Backspace and Enter.

@export var display: Label
@export var pad: GridContainer
@export var empty_digit: String = "_"

var _entry: String = ""
var _code: String = ""


func _setup() -> void:
	_code = str(data.get("code", "0000"))
	for key: String in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0", "OK"]:
		var button: Button = Button.new()
		button.text = key
		button.custom_minimum_size = Vector2(64.0, 44.0)
		button.pressed.connect(_press.bind(key))
		pad.add_child(button)
	_update_display()


func _focus_first() -> void:
	(pad.get_child(0) as Button).grab_focus()


func _press(key: String) -> void:
	if key == "C":
		_entry = ""
	elif key == "OK":
		_submit()
		return
	elif _entry.length() < _code.length():
		_entry += key
	_update_display()


func _submit() -> void:
	var correct: bool = _entry == _code
	check_answer(correct)
	if not correct:
		_entry = ""
		_update_display()


func _update_display() -> void:
	var shown: String = ""
	for i: int in _code.length():
		shown += (_entry[i] if i < _entry.length() else empty_digit) + " "
	display.text = shown.strip_edges()


func _reveal_solution() -> void:
	_entry = _code
	_update_display()


## Keyboard digits, Backspace and Enter are read here, before the focused button sees them,
## so Enter submits instead of pressing whichever keypad button has focus.
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo:
		var digit: int = -1
		if key.physical_keycode >= KEY_0 and key.physical_keycode <= KEY_9:
			digit = key.physical_keycode - KEY_0
		elif key.keycode >= KEY_KP_0 and key.keycode <= KEY_KP_9:
			digit = key.keycode - KEY_KP_0
		if digit >= 0:
			get_viewport().set_input_as_handled()
			_press(str(digit))
			return
		if key.physical_keycode == KEY_BACKSPACE:
			get_viewport().set_input_as_handled()
			_entry = _entry.left(-1)
			_update_display()
			return
		if key.physical_keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			_submit()
