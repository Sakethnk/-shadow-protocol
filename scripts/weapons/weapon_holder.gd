class_name WeaponHolder
extends Node2D
## Agent Hunt's guns: which weapons he owns, clips and spare ammo, firing, reloading and switching.
## Switch with 1/2/3 or D-pad left/right, reload with R. Sits at shoulder height; bullets leave
## muzzle_distance along the aim direction. The Aim state calls aim() and try_fire().

signal ammo_changed(weapon: WeaponData, clip: int, reserve: int, reloading: bool)
## A reload or shot couldn't happen; reason is HUD text from data/ui_text.json.
signal action_refused(reason: String)

@export var starting_weapons: Array[WeaponData] = []
## Spare rounds at the start, per ammo id. Clips start full.
@export var starting_reserve: Dictionary[StringName, int] = {}
## Hurtbox layers bullets can hit (3 = enemies).
@export_flags_2d_physics var target_mask: int = 4
@export var muzzle_distance: float = 22.0
@export var bullet_scene: PackedScene
@export var muzzle_flash_scene: PackedScene
@export var laser: LaserSight

var weapons: Array[WeaponData] = []
var current: WeaponData

var _clips: Dictionary[StringName, int] = {}
var _reserves: Dictionary[StringName, int] = {}
var _cooldown: float = 0.0
var _reload_timer: float = 0.0


func _ready() -> void:
	for weapon: WeaponData in starting_weapons:
		_add_weapon(weapon, weapon.clip_size)
	for ammo_id: StringName in starting_reserve:
		_reserves[ammo_id] = starting_reserve[ammo_id]
	if not weapons.is_empty():
		current = weapons[0]


func _physics_process(delta: float) -> void:
	_cooldown -= delta
	if _reload_timer > 0.0:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_finish_reload()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reload"):
		start_reload()
	elif event.is_action_pressed("weapon_1"):
		select_slot(1)
	elif event.is_action_pressed("weapon_2"):
		select_slot(2)
	elif event.is_action_pressed("weapon_3"):
		select_slot(3)
	elif event.is_action_pressed("weapon_next"):
		cycle(1)
	elif event.is_action_pressed("weapon_prev"):
		cycle(-1)


func has_weapon() -> bool:
	return current != null


func is_automatic() -> bool:
	return current != null and current.automatic


func set_aiming(aiming: bool) -> void:
	if not aiming:
		laser.hide_line()


## Updates the laser sight. Call every frame while aiming.
func aim(direction: Vector2) -> void:
	laser.show_line(muzzle_position(direction), direction)


func muzzle_position(direction: Vector2) -> Vector2:
	return global_position + direction.normalized() * muzzle_distance


## Fires one shot if the gun is ready. An empty clip starts a reload instead.
func try_fire(direction: Vector2) -> bool:
	if current == null or _cooldown > 0.0 or _reload_timer > 0.0:
		return false
	if _clips[current.ammo_id] <= 0:
		if _reserves.get(current.ammo_id, 0) <= 0:
			action_refused.emit(JsonData.ui("ammo_out"))
		start_reload()
		return false
	_clips[current.ammo_id] -= 1
	_cooldown = current.fire_interval
	var spread: float = deg_to_rad(current.spread_degrees)
	var shot: Vector2 = direction.normalized().rotated(randf_range(-spread, spread))
	var origin: Vector2 = muzzle_position(direction)
	Bullet.spawn(bullet_scene, get_tree(), origin, shot, current, target_mask)
	FlashEffect.spawn(muzzle_flash_scene, get_tree(), origin, shot.angle())
	if current.noise_radius > 0.0:
		NoiseBus.make_noise(global_position, current.noise_radius)
	if current.awareness_per_shot > 0.0:
		SovereignAI.report_sighting(global_position, current.awareness_per_shot)
	MissionStats.record_shot(current.get_method())
	emit_status()
	return true


func start_reload() -> void:
	if current == null or _reload_timer > 0.0:
		return
	if _clips[current.ammo_id] >= current.clip_size:
		action_refused.emit(JsonData.ui("ammo_clip_full"))
		return
	if _reserves.get(current.ammo_id, 0) <= 0:
		action_refused.emit(JsonData.ui("ammo_no_spare"))
		return
	_reload_timer = current.reload_time
	emit_status()


func select_slot(slot: int) -> void:
	for weapon: WeaponData in weapons:
		if weapon.slot == slot:
			_switch_to(weapon)
			return


func cycle(step: int) -> void:
	if weapons.size() < 2:
		return
	var index: int = weapons.find(current)
	_switch_to(weapons[posmod(index + step, weapons.size())])


## Picks up ammo, or the weapon itself. Returns false if Hunt couldn't carry any of it.
func collect(weapon: WeaponData, amount: int, gives_weapon: bool) -> bool:
	if gives_weapon and not weapons.has(weapon):
		var in_clip: int = mini(amount, weapon.clip_size)
		_add_weapon(weapon, in_clip)
		_add_reserve(weapon, amount - in_clip)
		_switch_to(weapon)
		return true
	var taken: int = _add_reserve(weapon, amount)
	emit_status()
	return taken > 0


## Owned weapons and ammo, for checkpoints (JSON-friendly: resource paths and plain numbers).
func get_state() -> Dictionary:
	var paths: Array[String] = []
	for weapon: WeaponData in weapons:
		paths.append(weapon.resource_path)
	return {
		"weapons": paths,
		"current": current.resource_path if current != null else "",
		"clips": _clips.duplicate(),
		"reserves": _reserves.duplicate(),
	}


func set_state(state: Dictionary) -> void:
	weapons.clear()
	_clips.clear()
	_reserves.clear()
	for path: Variant in state.get("weapons", []):
		var weapon: WeaponData = load(str(path)) as WeaponData
		if weapon != null:
			_add_weapon(weapon, 0)
	var clips: Dictionary = state.get("clips", {})
	for id: Variant in clips:
		_clips[StringName(str(id))] = int(clips[id])
	var reserves: Dictionary = state.get("reserves", {})
	for id: Variant in reserves:
		_reserves[StringName(str(id))] = int(reserves[id])
	var current_path: String = str(state.get("current", ""))
	current = load(current_path) as WeaponData if current_path != "" else null
	if current == null and not weapons.is_empty():
		current = weapons[0]
	_reload_timer = 0.0
	_cooldown = 0.0
	emit_status()


## Tells listeners (the HUD) the current weapon and ammo.
func emit_status() -> void:
	if current == null:
		ammo_changed.emit(null, 0, 0, false)
	else:
		ammo_changed.emit(current, _clips[current.ammo_id], _reserves.get(current.ammo_id, 0), _reload_timer > 0.0)


func _switch_to(weapon: WeaponData) -> void:
	_reload_timer = 0.0
	_cooldown = 0.0
	current = weapon
	emit_status()


func _add_weapon(weapon: WeaponData, clip: int) -> void:
	weapons.append(weapon)
	weapons.sort_custom(func(a: WeaponData, b: WeaponData) -> bool: return a.slot < b.slot)
	_clips[weapon.ammo_id] = clip


func _add_reserve(weapon: WeaponData, amount: int) -> int:
	var have: int = _reserves.get(weapon.ammo_id, 0)
	var taken: int = clampi(amount, 0, weapon.max_reserve - have)
	_reserves[weapon.ammo_id] = have + taken
	return taken


func _finish_reload() -> void:
	var id: StringName = current.ammo_id
	var taken: int = mini(current.clip_size - _clips[id], _reserves.get(id, 0))
	_clips[id] += taken
	_reserves[id] -= taken
	emit_status()
