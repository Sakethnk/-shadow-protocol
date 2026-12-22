class_name Interactor
extends Area2D
## Finds what Agent Hunt can interact with nearby (takedown targets, lockers, Interactables, bodies)
## and shows a prompt above the best one. The player's states read the results.

@export var player: Player
@export var takedown_prompt: String = "E"
@export var locker_prompt: String = "E"
@export var body_prompt: String = "Hold E"

var takedown_target: Enemy
var locker: Locker
var interactable: Interactable
var body: Enemy

var _prompt_target: Node2D


## Call once per physics frame. prompts_allowed is false while Hunt is busy (attacking, rolling...).
func refresh(prompts_allowed: bool) -> void:
	takedown_target = null
	locker = null
	interactable = null
	body = null
	var best_takedown: float = INF
	var best_body: float = INF
	for node: Node2D in get_overlapping_bodies():
		var enemy: Enemy = node as Enemy
		if enemy == null:
			continue
		var distance: float = absf(enemy.global_position.x - player.global_position.x)
		if enemy.is_dead:
			if distance < best_body:
				best_body = distance
				body = enemy
		elif distance < best_takedown and enemy.can_be_taken_down_by(player):
			best_takedown = distance
			takedown_target = enemy
	var best_interactable: float = INF
	for area: Area2D in get_overlapping_areas():
		var found: Locker = area as Locker
		if found != null:
			locker = found
		var usable: Interactable = area as Interactable
		if usable != null and usable.can_interact():
			var distance: float = absf(usable.global_position.x - player.global_position.x)
			if distance < best_interactable:
				best_interactable = distance
				interactable = usable
	_update_prompt(prompts_allowed)


func _update_prompt(prompts_allowed: bool) -> void:
	var target: Node2D = null
	var text: String = ""
	if prompts_allowed:
		if takedown_target != null:
			target = takedown_target
			text = takedown_prompt
		elif locker != null:
			target = locker
			text = locker_prompt
		elif interactable != null:
			target = interactable
			text = interactable.prompt_text
		elif body != null:
			target = body
			text = body_prompt
	if _prompt_target != target and is_instance_valid(_prompt_target):
		_set_prompt(_prompt_target, "")
	_prompt_target = target
	if target != null:
		_set_prompt(target, text)


func _set_prompt(target: Node2D, text: String) -> void:
	var enemy: Enemy = target as Enemy
	if enemy != null:
		enemy.set_prompt(text)
		return
	var found: Locker = target as Locker
	if found != null:
		found.set_prompt(text)
		return
	var usable: Interactable = target as Interactable
	if usable != null:
		usable.set_prompt(text)
