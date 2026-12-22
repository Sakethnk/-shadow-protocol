extends CanvasLayer
## On-screen HUD: Agent Hunt's health, weapon and ammo, the SOVEREIGN awareness meter and SOVEREIGN's lines,
## plus pop-ups for new intel, Codex entries and checkpoints, the noise coin count and the current
## objective with an arrow pointing to it. Contains the pause menu.
## Listens to the player's signals and to the SovereignAI, GameState, SaveSystem and MissionFlow autoloads.

@export var player: Player
@export var health_bar: ProgressBar
@export var health_label: Label
@export var weapon_label: Label
@export var ammo_label: Label
@export var refusal_label: Label
@export var empty_ammo_color: Color = Color(1.0, 0.35, 0.3)
## Seconds a "NO SPARE AMMO" / "CLIP FULL" message stays next to the ammo count.
@export var refusal_show_time: float = 1.2
@export var toast_label: Label
## Seconds an "INTEL ACQUIRED" / "CHECKPOINT" pop-up stays on screen.
@export var toast_show_time: float = 2.5

@export var coin_label: Label

@export_group("Objective")
@export var objective_panel: Control
@export var objective_label: Label
@export var objective_arrow: ObjectiveArrow

@export_group("SOVEREIGN")
@export var awareness_bar: ProgressBar
@export var line_label: Label
@export var calm_color: Color = Color(0.25, 0.55, 1.0)
@export var alarm_color: Color = Color(1.0, 0.15, 0.1)
## Seconds a SOVEREIGN line stays fully visible before fading.
@export var line_show_time: float = 3.5
@export var line_fade_time: float = 0.6

var _awareness_fill: StyleBoxFlat
var _line_tween: Tween
var _refusal_tween: Tween
var _toast_tween: Tween
var _toast_queue: Array[String] = []


func _ready() -> void:
	player.health_changed.connect(_on_health_changed)
	_on_health_changed(player.health, player.max_health)
	player.weapons.ammo_changed.connect(_on_ammo_changed)
	player.weapons.action_refused.connect(_on_action_refused)
	refusal_label.modulate.a = 0.0
	player.weapons.emit_status()
	player.gadgets.charges_changed.connect(_on_charges_changed)
	player.gadgets.action_refused.connect(_on_action_refused)
	coin_label.visible = false
	MissionFlow.objective_changed.connect(_on_objective_changed.unbind(1))
	MissionFlow.toast_requested.connect(_show_toast)
	_on_objective_changed()
	# Own copy of the fill style so the colour can change at runtime.
	_awareness_fill = (awareness_bar.get_theme_stylebox(&"fill") as StyleBoxFlat).duplicate()
	awareness_bar.add_theme_stylebox_override(&"fill", _awareness_fill)
	awareness_bar.max_value = SovereignAI.max_awareness
	SovereignAI.awareness_changed.connect(_on_awareness_changed)
	SovereignAI.line_spoken.connect(_on_line_spoken)
	_on_awareness_changed(SovereignAI.awareness)
	line_label.modulate.a = 0.0
	toast_label.modulate.a = 0.0
	GameState.entry_unlocked.connect(_on_entry_unlocked)
	SaveSystem.checkpoint_reached.connect(_on_checkpoint_reached)
	Localization.language_changed.connect(_on_language_changed)


func _on_health_changed(current: float, maximum: float) -> void:
	health_bar.max_value = maximum
	health_bar.value = current
	health_label.text = "%d / %d" % [ceili(current), ceili(maximum)]


func _on_ammo_changed(weapon: WeaponData, clip: int, reserve: int, reloading: bool) -> void:
	if weapon == null:
		weapon_label.text = JsonData.ui("hud_unarmed")
		ammo_label.text = ""
		return
	weapon_label.text = tr(weapon.display_name).to_upper()
	ammo_label.text = JsonData.ui("hud_reloading") if reloading else "%d / %d" % [clip, reserve]
	ammo_label.modulate = empty_ammo_color if clip == 0 and not reloading else Color.WHITE


func _on_action_refused(reason: String) -> void:
	refusal_label.text = reason
	if _refusal_tween != null:
		_refusal_tween.kill()
	refusal_label.modulate.a = 1.0
	_refusal_tween = create_tween()
	_refusal_tween.tween_interval(refusal_show_time)
	_refusal_tween.tween_property(refusal_label, "modulate:a", 0.0, 0.3)


func _on_language_changed(_code: String) -> void:
	player.weapons.emit_status()
	player.gadgets.emit_status()
	_on_objective_changed()


## Shown once Hunt has (or has had) noise coins.
func _on_charges_changed(gadget_id: String, charges: int) -> void:
	if gadget_id != GadgetThrower.COIN:
		return
	coin_label.visible = charges > 0 or GameState.gadget_charges.has(gadget_id)
	coin_label.text = JsonData.ui("hud_coins") % charges


func _on_objective_changed() -> void:
	var text: String = MissionFlow.objective_text()
	objective_panel.visible = text != ""
	objective_label.text = text
	objective_arrow.target = MissionFlow.objective_target()


func _on_entry_unlocked(kind: StringName, _id: String, title: String) -> void:
	_show_toast(JsonData.ui("toast_intel" if kind == &"intel" else "toast_codex") % tr(title))


func _on_checkpoint_reached(_id: String) -> void:
	_show_toast(JsonData.ui("toast_checkpoint"))


## Pop-ups queue up so two unlocks at once are both readable.
func _show_toast(text: String) -> void:
	_toast_queue.append(text)
	if _toast_tween == null or not _toast_tween.is_running():
		_next_toast()


func _next_toast() -> void:
	if _toast_queue.is_empty():
		return
	toast_label.text = _toast_queue.pop_front()
	toast_label.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(toast_show_time)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.4)
	_toast_tween.finished.connect(_next_toast)


func _on_awareness_changed(value: float) -> void:
	awareness_bar.value = value
	_awareness_fill.bg_color = calm_color.lerp(alarm_color, value / SovereignAI.max_awareness)


func _on_line_spoken(text: String) -> void:
	line_label.text = JsonData.ui("hud_sovereign_line") % tr(text)
	if _line_tween != null:
		_line_tween.kill()
	line_label.modulate.a = 1.0
	_line_tween = create_tween()
	_line_tween.tween_interval(line_show_time)
	_line_tween.tween_property(line_label, "modulate:a", 0.0, line_fade_time)
