class_name BossBar
extends CanvasLayer
## Boss health bar at the top of the screen with the boss's name. Appears when the fight starts,
## turns red in the last phase and disappears when the boss is beaten.

@export var boss: BossKade
@export var root: Control
@export var name_label: Label
@export var bar: ProgressBar
@export var calm_color: Color = Color(0.85, 0.25, 0.2)
@export var rage_color: Color = Color(1.0, 0.1, 0.05)

var _fill: StyleBoxFlat


func _ready() -> void:
	root.visible = false
	_fill = (bar.get_theme_stylebox(&"fill") as StyleBoxFlat).duplicate()
	bar.add_theme_stylebox_override(&"fill", _fill)
	name_label.text = boss.display_name
	boss.fight_started.connect(_on_fight_started)
	boss.health_changed.connect(_on_health_changed)
	boss.phase_changed.connect(_on_phase_changed)
	boss.died.connect(_hide)
	SaveSystem.checkpoint_restart.connect(_hide)


func _on_fight_started() -> void:
	root.visible = true
	_fill.bg_color = calm_color
	_on_health_changed(boss.health, boss.max_health)


func _on_health_changed(current: float, maximum: float) -> void:
	bar.max_value = maximum
	bar.value = current


func _on_phase_changed(phase: int) -> void:
	_fill.bg_color = rage_color if phase >= 3 else calm_color


func _hide() -> void:
	root.visible = false
