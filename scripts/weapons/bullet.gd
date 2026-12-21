class_name Bullet
extends Node2D
## Fast projectile. Each frame it raycasts along the distance it travels, so it never skips through
## thin walls. Walls (world_mask) stop it; the first Hurtbox on its target mask takes the hit.
## Invincible hurtboxes (dodging, hiding in a locker, bodies) are passed through.

@export var trail_length: float = 18.0
@export var trail_width: float = 2.0
@export_flags_2d_physics var world_mask: int = 1
@export var hit_effect_scene: PackedScene
## Damage carrier handed to the Hurtbox (never monitors anything itself).
@export var hitbox: Hitbox

var velocity: Vector2 = Vector2.ZERO
var target_mask: int = 0
var color: Color = Color.WHITE

var _max_range: float = 900.0
var _travelled: float = 0.0
var _hit_stop_frames: int = 0


## Creates a bullet in the current scene and sends it on its way.
static func spawn(scene: PackedScene, tree: SceneTree, origin: Vector2, direction: Vector2,
		weapon: WeaponData, mask: int) -> Bullet:
	var bullet: Bullet = scene.instantiate() as Bullet
	tree.current_scene.add_child(bullet)
	bullet.launch(origin, direction, weapon, mask)
	return bullet


func launch(origin: Vector2, direction: Vector2, weapon: WeaponData, mask: int) -> void:
	global_position = origin
	velocity = direction.normalized() * weapon.bullet_speed
	target_mask = mask
	color = weapon.bullet_color
	_max_range = weapon.max_range
	_hit_stop_frames = weapon.hit_stop_frames
	hitbox.damage = weapon.damage
	hitbox.knockback = weapon.knockback
	hitbox.direction = 1 if direction.x >= 0.0 else -1
	hitbox.method = weapon.get_method()
	hitbox.tranquilize_time = weapon.tranquilize_time


func _physics_process(delta: float) -> void:
	var step: Vector2 = velocity * delta
	if _cast(global_position, global_position + step):
		return
	global_position += step
	_travelled += step.length()
	if _travelled >= _max_range:
		queue_free()
	queue_redraw()


## Returns true if the bullet hit something and is finished.
func _cast(from: Vector2, to: Vector2) -> bool:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var exclude: Array[RID] = []
	for attempt: int in 6:
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
				from, to, world_mask | target_mask, exclude)
		query.collide_with_areas = true
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			return false
		var hurtbox: Hurtbox = hit["collider"] as Hurtbox
		if hurtbox != null:
			if hurtbox.receive_hit(hitbox):
				GameFeel.hit_stop(_hit_stop_frames)
				_finish(hit["position"])
				return true
		elif _is_wall(hit["collider"]):
			_finish(hit["position"])
			return true
		exclude.append(hit["rid"])
	return false


## Only bodies on the world layer stop bullets (not character bodies or other areas).
func _is_wall(collider: Object) -> bool:
	var body: PhysicsBody2D = collider as PhysicsBody2D
	return body != null and body.collision_layer & world_mask != 0


func _finish(point: Vector2) -> void:
	if hit_effect_scene != null:
		FlashEffect.spawn(hit_effect_scene, get_tree(), point, velocity.angle() + PI)
	queue_free()


func _draw() -> void:
	var tail: Vector2 = -velocity.normalized() * trail_length
	draw_line(tail, Vector2.ZERO, color, trail_width)
