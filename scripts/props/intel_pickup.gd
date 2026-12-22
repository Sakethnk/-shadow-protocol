class_name IntelPickup
extends Area2D
## A small glowing folder. Hunt collects it by walking over it: it unlocks a story file
## (intel_id, from the "intel" list in data/codex.json) and optionally a Codex entry (codex_id).
## The HUD shows a pop-up. Already-collected intel doesn't appear again.

@export var intel_id: String = ""
@export var codex_id: String = ""
@export var glow_speed: float = 3.0
@export var bob_height: float = 3.0
@export var folder: Control
@export var glow: CanvasItem

var _time: float = 0.0
var _folder_y: float = 0.0


func _ready() -> void:
	if GameState.collected_intel.has(intel_id):
		queue_free()
		return
	_folder_y = folder.position.y
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	glow.modulate.a = 0.35 + 0.35 * sin(_time * glow_speed)
	folder.position.y = _folder_y + sin(_time * glow_speed * 0.7) * bob_height


func _on_body_entered(body: Node2D) -> void:
	if not body is Player:
		return
	GameState.collect_intel(intel_id)
	GameState.unlock_codex(codex_id)
	queue_free()
