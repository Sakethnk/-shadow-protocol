class_name SecurityDoor
extends StaticBody2D
## Door that SOVEREIGN seals during a lockdown. Open (no collision) normally; when Awareness
## reaches the lockdown threshold, marked doors close and lock. They reopen when it drops back below.

## Only marked doors respond to SOVEREIGN.
@export var marked: bool = true
@export var open_color: Color = Color(0.3, 0.8, 0.45, 0.25)
@export var locked_color: Color = Color(0.85, 0.15, 0.15, 1.0)
@export var collision: CollisionShape2D
@export var panel: ColorRect
@export var status_label: Label

var locked: bool = false


func _ready() -> void:
	SovereignAI.threshold_crossed.connect(_on_threshold_crossed)
	set_locked(false)


func set_locked(value: bool) -> void:
	locked = value
	collision.set_deferred("disabled", not value)
	panel.color = locked_color if value else open_color
	status_label.text = "LOCKED" if value else ""


func _on_threshold_crossed(threshold: float, rising: bool) -> void:
	if marked and threshold == SovereignAI.lockdown_threshold:
		set_locked(rising)
