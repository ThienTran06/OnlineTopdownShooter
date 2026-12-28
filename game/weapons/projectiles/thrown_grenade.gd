class_name ThrownGrenade
extends Node2D

var definition: GrenadeDefinition
var combat: DemoCombat
var attack: Dictionary
var velocity := Vector2.ZERO
var remaining := 0.0
var _flight := 0.0
var _air_time := 0.0
var _query := PhysicsShapeQueryParameters2D.new()
var _art: Sprite2D
var _trail := Line2D.new()
var _times: Array[float] = []
var _age := 0.0


func launch(direction: Vector2, power: float, seconds: float, cursor_distance := INF) -> void:
	remaining = seconds
	var fraction := lerpf(definition.minimum_power, 1.0, power)
	_air_time = definition.flight_time * sqrt(fraction)
	_flight = _air_time
	# Limit flat-ground speed so flight + braking distance fits throw_range.
	var brake := definition.friction
	var max_speed := sqrt((brake * _air_time) ** 2 + 2.0 * brake * minf(cursor_distance, definition.throw_range)) - brake * _air_time
	velocity = direction * minf(definition.throw_speed * fraction, max_speed)
	var shape := CircleShape2D.new()
	shape.radius = 12.0
	_query.shape = shape
	_query.collision_mask = 5


func _ready() -> void:
	z_index = 7
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_trail.top_level = true
	add_child(_trail)
	_trail.global_transform = Transform2D.IDENTITY
	_trail.z_index = 6
	Projectile.style_trail(_trail, definition.throw_trail_width, definition.throw_trail_color)
	_art = Sprite2D.new()
	_art.self_modulate = definition.art_tint
	_art.texture = definition.thrown_texture if definition.thrown_texture != null else definition.inventory_icon
	if _art.texture != null:
		var size := _art.texture.get_size()
		_art.scale = Vector2.ONE * (38.0 / maxf(size.x, size.y))
	add_child(_art)


func _physics_process(delta: float) -> void:
	var dt := minf(delta, remaining)
	var air := minf(_flight, dt)
	_flight -= air
	if not velocity.is_zero_approx():
		var before := velocity.length()
		var after := maxf(0, before - definition.friction * (dt - air))
		var braking_time := minf(dt - air, before / definition.friction)
		_sweep(air + braking_time * 0.5 * (1.0 + after / before))
		velocity *= after / before
		if _flight <= 0.0 and velocity.length() < definition.stop_speed:
			velocity = Vector2.ZERO
		_art.rotation += dt * velocity.length() * 0.011
	_art.position.y = -sin(PI * _flight / _air_time) * 50.0 if _air_time > 0.0 else 0.0
	z_index = 7 if _flight > 0.0 else 0
	_age += dt
	if definition.throw_trail_time > 0.0 and not velocity.is_zero_approx():
		_times.append(_age)
		_trail.add_point(_art.global_position)
	while not _times.is_empty() and _age - _times[0] >= definition.throw_trail_time:
		_times.pop_front()
		_trail.remove_point(0)
	remaining -= dt
	if remaining <= 0.000001:
		set_physics_process(false)
		combat.detonate(global_position, definition, attack)
		queue_free()


func _sweep(dt: float) -> void:
	var space := get_world_2d().direct_space_state
	for _contact in 4:
		var motion := velocity * dt
		if motion.length_squared() < 0.00001:
			break
		_query.transform = Transform2D(0.0, global_position)
		_query.motion = motion
		var fractions := space.cast_motion(_query)
		var start := global_position
		global_position += motion * fractions[0]
		if fractions[0] >= 1.0:
			break
		_query.transform = Transform2D(0.0, start + motion * fractions[1] + motion.normalized() * 0.1)
		_query.motion = Vector2.ZERO
		var contact := space.get_rest_info(_query)
		var normal: Vector2 = contact.get("normal", -motion.normalized())
		global_position += normal * 0.5
		velocity = velocity.bounce(normal) * definition.bounce
		OutpostAudio.play_grenade_bounce(combat, global_position)
		dt *= 1.0 - fractions[0]


func _draw() -> void:
	draw_circle(Vector2.ZERO, 17.0, Color(0, 0, 0, 0.48))
	if _art.texture == null:
		draw_rect(Rect2(-11, -11 + _art.position.y, 22, 22), Color("#bca75d"))
