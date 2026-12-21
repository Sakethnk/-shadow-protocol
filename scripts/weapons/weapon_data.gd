class_name WeaponData
extends Resource
## One gun's tunables. Each weapon is a .tres file in data/weapons/ (edit them in the Inspector).
## Used by Agent Hunt's WeaponHolder and by the Gunner's Shoot state.

@export var display_name: String = "Pistol"
## Number key that selects it (1, 2, 3); also its order when cycling with the D-pad.
@export_range(1, 9) var slot: int = 1
## Ammo type. Pickups and reserves are counted per ammo id.
@export var ammo_id: StringName = &"9mm"

@export_group("Damage")
@export var damage: float = 18.0
@export var knockback: float = 80.0
## Above 0: hits do no damage, the guard is knocked out this many seconds later instead.
@export var tranquilize_time: float = 0.0
@export var hit_stop_frames: int = 2

@export_group("Firing")
## Seconds between shots.
@export var fire_interval: float = 0.3
## Hold fire to keep shooting.
@export var automatic: bool = false
## Random spread either side of the aim, in degrees.
@export var spread_degrees: float = 1.0
@export var bullet_speed: float = 1400.0
@export var max_range: float = 900.0
@export var bullet_color: Color = Color(1.0, 0.9, 0.5)

@export_group("Ammo")
@export var clip_size: int = 8
## Most spare rounds Hunt can carry for this weapon.
@export var max_reserve: int = 32
@export var reload_time: float = 1.1

@export_group("Stealth")
## Noise ring radius per shot. 0 = silent.
@export var noise_radius: float = 120.0
## SOVEREIGN Awareness added per shot.
@export var awareness_per_shot: float = 0.0


## For the mission rating: "tranquilizer" or "lethal".
func get_method() -> StringName:
	return &"tranquilizer" if tranquilize_time > 0.0 else &"lethal"
