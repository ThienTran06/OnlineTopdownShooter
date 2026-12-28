class_name FragShard
extends Node2D

var _direction: Vector2
var _remaining: float
var _travelled := 0.0
var _definition: GrenadeDefinition
var _attack: Dictionary
var _target_hits: Dictionary
var _trail := Line2D.new()
var _excluded: Array[RID] = []
var _ray := PhysicsRayQueryParameters2D.new()


func setup(direction: Vector2, definition: GrenadeDefinition, attack: Dictionary, target_hits: Dictionary) -> void:
	_direction = direction
	_definition = definition
	_attack = attack
	_target_hits = target_hits
	_remaining = definition.shard_range
	_ray.collision_mask = 3
	_ray.hit_from_inside = true
	rotation = direction.angle()
	z_index = 7
	_trail.show_behind_parent = true
	Projectile.style_trail(_trail, definition.trail_width, definition.trail_color)
	add_child(_trail)


func _physics_process(delta: float) -> void:
	var step := minf(_definition.shard_speed * delta, _remaining)
	var destination := global_position + _direction * step
	_ray.from = global_position
	_ray.to = destination
	var space := get_world_2d().direct_space_state
	# A shard spawned inside an actor must not absorb every other shard there.
	while true:
		var hit := space.intersect_ray(_ray)
		if hit.is_empty():
			break
		var target: Object = hit["collider"]
		var id := target.get_instance_id()
		if target is DemoPawn and (_target_hits.get(id, 0) >= _definition.max_hits_per_target or (target.team_id == _attack.team and id != _attack.source)):
			_excluded.append(hit["rid"])
			_ray.exclude = _excluded
			continue
		if _target_hits.get(id, 0) < _definition.max_hits_per_target:
			if HitDamage.apply(target, _attack, _definition.shard_damage, hit["position"], _direction):
				_target_hits[id] = _target_hits.get(id, 0) + 1
		destination = hit["position"]
		_remaining = 0.0
		break
	_travelled += global_position.distance_to(destination)
	global_position = destination
	_remaining -= step
	var tail := minf(_travelled, _definition.trail_length)
	_trail.points = PackedVector2Array([Vector2(-tail, 0), Vector2.ZERO])
	if _remaining <= 0.0:
		set_physics_process(false)
		self_modulate.a = 0.0
		if _definition.trail_linger > 0.0 and tail > 0.1:
			var fade := create_tween()
			fade.tween_property(_trail, "modulate:a", 0.0, _definition.trail_linger)
			fade.tween_callback(queue_free)
		else:
			queue_free()


func _draw() -> void:
	draw_rect(Rect2(-10, -4, 15, 8), Color("#ff863b"))
	draw_rect(Rect2(-6, -3, 14, 6), Color("#ffdb71"))
	draw_rect(Rect2(0, -2, 8, 4), Color("#fff9db"))
