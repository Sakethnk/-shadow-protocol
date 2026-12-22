@tool
class_name DialogueTrigger
extends Area2D
## Starts a dialogue when Agent Hunt walks in. Set the size in the Inspector (it previews in the editor).
## One-shot triggers remember in the save file that they have played.

@export_file("*.json") var dialogue_file: String = ""
## Play only once (remembered across saves). Off = plays every time Hunt enters.
@export var one_shot: bool = true
## Repeatable triggers wait this long before they can play again.
@export var repeat_cooldown: float = 3.0
@export var size: Vector2 = Vector2(120.0, 120.0):
	set(value):
		size = value
		_shape.size = value
		if _collision != null:
			_collision.position.y = -value.y * 0.5
		queue_redraw()
@export var editor_color: Color = Color(0.3, 0.8, 1.0, 0.15)

var _shape: RectangleShape2D = RectangleShape2D.new()
var _collision: CollisionShape2D
var _cooldown: float = 0.0


func _ready() -> void:
	_collision = CollisionShape2D.new()
	_collision.shape = _shape
	_collision.position.y = -size.y * 0.5
	_shape.size = size
	add_child(_collision)
	if Engine.is_editor_hint():
		return
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_cooldown -= delta


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2(-size.x * 0.5, -size.y), size), editor_color)


func _on_body_entered(body: Node2D) -> void:
	if not body is Player or _cooldown > 0.0:
		return
	if one_shot:
		if GameState.get_flag(_played_flag()):
			return
		GameState.set_flag(_played_flag(), true)
	_cooldown = repeat_cooldown
	DialogueManager.play.call_deferred(dialogue_file)


func _played_flag() -> String:
	return "dialogue_played:" + dialogue_file.get_file().get_basename()
