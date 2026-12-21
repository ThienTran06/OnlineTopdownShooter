class_name ChargeOrb
extends Node2D

var _definition: GunDefinition
var _charge: ChargeShotDefinition
var _projectile_scene: PackedScene
var _impact_scene: PackedScene
var _flesh_impact_scene: PackedScene
var _surface_pixel_scene: PackedScene
var _shooter: RID
var _attack: Dictionary
var _direction: Vector2
var _remaining_time: float
var _sweep: ShapeCast2D
var _trail: Line2D
var _trail_origin: Vector2


func launch(gun: Gun, shooter: CharacterBody2D, direction: Vector2, muzzle_preview_position: Vector2) -> void:
	_definition = gun.definition
	_charge = _definition.charge_shot
	_projectile_scene = gun.projectile_scene
	_impact_scene = gun.impact_scene
	_flesh_impact_scene = gun.flesh_impact_scene
	_surface_pixel_scene = gun.surface_pixel_scene
	_shooter = shooter.get_rid()
	_attack = HitDamage.origin(shooter, &"charge_orb", false, _definition)
	if shooter.has_method(&"reveal_use"):
		shooter.reveal_use()
	_direction = direction
	_remaining_time = _charge.orb_lifetime
	global_position = shooter.global_position

	var circle := CircleShape2D.new()
	circle.radius = _charge.orb_diameter * 0.5
	_sweep = ShapeCast2D.new()
	_sweep.enabled = false
	_sweep.shape = circle
	_sweep.collision_mask = gun.shot_collision_mask
	_sweep.max_results = 1
	add_child(_sweep)
	_sweep.add_exception_rid(_shooter)
	for node in get_tree().get_nodes_in_group(&"demo_pawns"):
		var pawn := node as DemoPawn
		if pawn != null and pawn.team_id == _attack["team"]:
			_sweep.add_exception(pawn)

	# Sweep out to the preview so a close wall cannot be skipped at launch.
	if not _advance(muzzle_preview_position - global_position):
		add_visual(self, _charge, _charge.orb_diameter)
		if _definition.trail_enabled and _definition.trail_length > 0.0:
			_trail_origin = global_position
			_trail = Line2D.new()
			_trail.name = "Trail"
			_trail.top_level = true
			_trail.z_index = 1
			_trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
			_trail.end_cap_mode = Line2D.LINE_CAP_ROUND
			add_child(_trail)
			_trail.global_transform = Transform2D.IDENTITY
			Projectile.configure_trail(_trail, _trail_origin, _definition)


func _physics_process(delta: float) -> void:
	var step_time := minf(delta, _remaining_time)
	_remaining_time -= step_time
	if not _advance(_direction * _charge.orb_speed * step_time):
		_update_trail()
		if _remaining_time <= 0.0:
			_detonate()


func _advance(displacement: Vector2) -> bool:
	_sweep.target_position = Vector2.ZERO
	_sweep.force_shapecast_update()
	if _sweep.is_colliding():
		_detonate(_sweep.get_collider(0) as CollisionObject2D)
		return true

	_sweep.target_position = _sweep.to_local(global_position + displacement)
	_sweep.force_shapecast_update()
	if _sweep.is_colliding():
		global_position += displacement * _sweep.get_closest_collision_safe_fraction()
		_detonate(_sweep.get_collider(0) as CollisionObject2D)
		return true
	global_position += displacement
	return false


func _detonate(target: CollisionObject2D = null) -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	_finish_trail()

	var burst_point := global_position
	var excluded_target := RID()
	if target != null and (target.has_method(&"take_damage") or target.has_method(&"apply_hit")):
		burst_point = target.global_position
		excluded_target = target.get_rid()
		HitDamage.apply(target, _attack, _charge.orb_hit_damage, burst_point, _direction)

	var world := get_parent()
	Projectile.show_impact(world, _impact_scene, _definition, burst_point, _direction)
	var hits := {}
	var angle := randf_range(0.0, TAU)
	for index in _charge.shard_count:
		var direction := Vector2.from_angle(angle + TAU * index / _charge.shard_count)
		var shard := _projectile_scene.instantiate() as Projectile
		shard.share_volley(hits, _charge.max_shard_hits_per_target, excluded_target)
		world.add_child(shard)
		shard.launch(
			burst_point, direction, _definition, _shooter, _sweep.collision_mask,
			_impact_scene, _flesh_impact_scene, _surface_pixel_scene, _attack
		)


func _update_trail() -> void:
	if _trail != null:
		var length := minf(global_position.distance_to(_trail_origin), _definition.trail_length)
		_trail.points = PackedVector2Array([global_position - _direction * length, global_position])


func _finish_trail() -> void:
	if _trail == null or _definition.trail_linger_duration <= 0.0 or global_position.is_equal_approx(_trail_origin):
		return
	_update_trail()
	_trail.reparent(get_parent())
	var fade := _trail.create_tween()
	fade.tween_property(_trail, "modulate:a", 0.0, _definition.trail_linger_duration)
	fade.tween_callback(_trail.queue_free)


static func add_visual(parent: Node2D, charge: ChargeShotDefinition, diameter: float) -> AnimatedSprite2D:
	var art := AnimatedSprite2D.new()
	art.sprite_frames = charge.orb_frames
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.z_index = 5
	parent.add_child(art)
	art.play(&"swirl")
	size_visual(art, diameter)
	if charge.spin_speed > 0.0:
		art.create_tween().set_loops().tween_property(art, "rotation", TAU, 360.0 / charge.spin_speed).from(0.0)
	return art


static func size_visual(art: AnimatedSprite2D, diameter: float) -> void:
	var frame := art.sprite_frames.get_frame_texture(&"swirl", 0)
	art.global_scale = Vector2.ONE * (diameter / frame.get_width())
