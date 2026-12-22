class_name Note
extends Interactable
## A note, sign or scribble Hunt can read with E. Its text is a dialogue file
## (usually style "conversation" with speaker "Note"), so all writing stays in data/dialogue/.

@export_file("*.json") var dialogue_file: String = ""


func interact() -> void:
	DialogueManager.play(dialogue_file)
	interacted.emit()
