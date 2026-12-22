extends Node
## Autoload "SovereignAI": the rogue AI watching through the cameras.
## Holds Awareness (0-100), reacts when it crosses its thresholds, learns Hunt's takedown habits
## and speaks lines from data/sovereign_lines.json.
## Tunables are @export so they show in the Remote scene tree while the game runs.

signal awareness_changed(value: float)
## Emitted each time Awareness crosses suspicious_threshold, lockdown_threshold or alert_threshold.
signal threshold_crossed(threshold: float, rising: bool)
## A line for the HUD to show on screen.
signal line_spoken(text: String)
## Hunt used one takedown type too often; guards are now wary.
signal pattern_learned(kind: StringName)

@export_group("Awareness")
@export var max_awareness: float = 100.0
## Seconds without a camera sighting before Awareness starts to drop.
@export var decay_delay: float = 2.0
## Awareness lost per second once it is dropping.
@export var decay_rate: float = 4.0

@export_group("Thresholds")
## Nearby guards become Suspicious and check Hunt's last seen spot.
@export var suspicious_threshold: float = 25.0
## Marked security doors lock; the nearest guard is sent to Hunt's last seen spot.
@export var lockdown_threshold: float = 50.0
## Every guard goes Alert and SOVEREIGN taunts.
@export var alert_threshold: float = 80.0
## At suspicious_threshold, guards this close to the last seen spot react.
@export var suspicious_radius: float = 700.0

@export_group("Learning")
## A takedown type used more than this many times in a mission makes guards wary.
@export var predictable_after: int = 5

@export_group("Lines")
@export_file("*.json") var lines_path: String = "res://data/sovereign_lines.json"

var awareness: float = 0.0
var last_seen_position: Vector2 = Vector2.ZERO
## True once SOVEREIGN has learned a habit: guards glance at hiding spots more often.
var guards_wary: bool = false
var takedown_counts: Dictionary[StringName, int] = {}

var _since_seen: float = 0.0
## True during story alarms: Awareness doesn't drop until release_hold() or a reset.
var _held: bool = false
var _lines: Dictionary = {}
var _last_line: String = ""


func _ready() -> void:
	_load_lines()
	reset_mission()


func _physics_process(delta: float) -> void:
	_since_seen += delta
	if not _held and _since_seen >= decay_delay and awareness > 0.0:
		_set_awareness(awareness - decay_rate * delta)


## Start of a mission: forget everything.
func reset_mission() -> void:
	takedown_counts.clear()
	guards_wary = false
	_held = false
	_since_seen = decay_delay
	_set_awareness(0.0)


## Respawn at a checkpoint: Awareness back to 0 (learned habits are kept).
func reset_awareness() -> void:
	_held = false
	_since_seen = decay_delay
	_set_awareness(0.0)


## Story moments: jump straight to a value (crossing thresholds reacts as usual, with spot as
## Hunt's last seen position). hold = true keeps it there until release_hold().
func force_awareness(value: float, spot: Vector2, hold: bool = false) -> void:
	last_seen_position = spot
	_since_seen = 0.0
	_held = hold
	_set_awareness(value)


func release_hold() -> void:
	_held = false


## Called by cameras each frame they see Hunt. amount is already multiplied by delta.
func report_sighting(spot: Vector2, amount: float) -> void:
	last_seen_position = spot
	_since_seen = 0.0
	_set_awareness(awareness + amount)


## Called by Hunt's Takedown state with the kind of spot it was done from.
func register_takedown(kind: StringName) -> void:
	takedown_counts[kind] = takedown_counts.get(kind, 0) + 1
	if not guards_wary and takedown_counts[kind] > predictable_after:
		guards_wary = true
		pattern_learned.emit(kind)
		speak(&"predictable")


## Shows a random line from the given group in the lines file.
func speak(group: StringName) -> void:
	var options: Array = _lines.get(String(group), [])
	if options.is_empty():
		return
	var text: String = str(options.pick_random())
	if options.size() > 1:
		while text == _last_line:
			text = str(options.pick_random())
	_last_line = text
	line_spoken.emit(text)


func _set_awareness(value: float) -> void:
	var old: float = awareness
	awareness = clampf(value, 0.0, max_awareness)
	if is_equal_approx(old, awareness):
		return
	awareness_changed.emit(awareness)
	for threshold: float in [suspicious_threshold, lockdown_threshold, alert_threshold]:
		if old < threshold and awareness >= threshold:
			threshold_crossed.emit(threshold, true)
			_react(threshold)
		elif old >= threshold and awareness < threshold:
			threshold_crossed.emit(threshold, false)


func _react(threshold: float) -> void:
	if threshold == suspicious_threshold:
		for guard: Enemy in _living_guards():
			if guard.global_position.distance_to(last_seen_position) <= suspicious_radius:
				guard.investigate(last_seen_position)
	elif threshold == lockdown_threshold:
		var nearest: Enemy = null
		for guard: Enemy in _living_guards():
			if nearest == null or _dist(guard) < _dist(nearest):
				nearest = guard
		if nearest != null:
			nearest.investigate(last_seen_position)
		speak(&"lockdown")
	elif threshold == alert_threshold:
		MissionStats.record_detection()
		for guard: Enemy in _living_guards():
			guard.raise_alarm(last_seen_position)
		speak(&"alert")


func _living_guards() -> Array[Enemy]:
	var guards: Array[Enemy] = []
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var guard: Enemy = node as Enemy
		if guard != null and not guard.is_dead:
			guards.append(guard)
	return guards


func _dist(guard: Enemy) -> float:
	return guard.global_position.distance_to(last_seen_position)


func _load_lines() -> void:
	var text: String = FileAccess.get_file_as_string(lines_path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		_lines = parsed
	else:
		push_warning("SOVEREIGN: could not read lines from %s" % lines_path)
