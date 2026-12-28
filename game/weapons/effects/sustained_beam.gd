class_name SustainedBeam
extends Node2D

const EffectView := preload("res://game/weapons/effects/effect_view.gd")

var is_firing := false
var _gun: Gun
var _shooter: CharacterBody2D
var _style: SustainedBeamDefinition
var _before_fire: Callable
var _attack: Dictionary
var _charge_time := 0.0
var _animation_time := 0.0
var _ribbon_phase := 0.0
var _length := 0.0
var _contact := Vector2.ZERO
var _has_contact := false
var _contact_id := 0
var _damage_time := 0.0
var _debris_in := 0.0
var _beam_audio: AudioStreamPlayer2D


func begin(gun: Gun, shooter: CharacterBody2D, style: SustainedBeamDefinition, before_fire: Callable) -> void:
	_gun = gun
	_shooter = shooter
	_style = style
	_before_fire = before_fire
	_attack = HitDamage.origin(shooter, &"sustained_beam", false, gun.definition)
	top_level = true
	z_index = 6
	_follow_muzzle()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_gun):
		queue_free()
		return
	if _shooter is DemoPawn and _shooter.get_parent() is DemoMatch and not _shooter.get_parent().allowed_followup(_shooter):
		_gun.cancel_trigger()
		return
	_follow_muzzle()
	_animation_time += delta
	var charge_progress := clampf(_charge_time / _style.charge_duration, 0.0, 1.0)
	_ribbon_phase = fposmod(_ribbon_phase + delta * (13.0 if is_firing else lerpf(4.0, 8.0, charge_progress)), TAU)
	if not is_firing:
		var time_to_charge := _style.charge_duration - _charge_time
		_charge_time += delta
		if delta + 0.000001 < time_to_charge:
			queue_redraw()
			return
		is_firing = true
		_beam_audio = OutpostAudio.start_beam_loop(self, _shooter, _gun.definition)
		# Release the shot into the world so hiding the wielder does not hide the beam.
		if _shooter is DemoPawn:
			reparent(_shooter.get_parent())
		if _before_fire.is_valid():
			_before_fire.call()
		delta = maxf(0.0, delta - time_to_charge)

	var burn_time := _gun.spend_beam_ammo(delta, _style.ammo_per_second)
	if burn_time > 0.0:
		if _shooter is DemoPawn:
			_shooter.note_fire(_gun.muzzle.global_position)
		_trace(burn_time)
	if _gun.magazine_ammo == 0:
		_gun.cancel_trigger()
	else:
		queue_redraw()


func _follow_muzzle() -> void:
	global_transform = Transform2D(_gun.global_transform.y.angle(), _gun.muzzle.global_position)


func _trace(delta: float) -> void:
	var space := get_world_2d().direct_space_state
	var muzzle := global_position
	var shooter_rid := _shooter.get_rid()
	var hit := space.intersect_ray(Projectile.make_hit_query(_shooter.global_position, muzzle, _gun.shot_collision_mask, shooter_rid))
	if hit.is_empty():
		var reach := minf(_length + _style.extension_speed * delta, _gun.definition.projectile_range)
		var end := to_global(Vector2(reach, 0.0))
		hit = space.intersect_ray(Projectile.make_hit_query(muzzle, end, _gun.shot_collision_mask, shooter_rid))
		_length = reach if hit.is_empty() else muzzle.distance_to(hit["position"])
	else:
		_length = 0.0

	_has_contact = not hit.is_empty()
	var target_id: int = hit.get("collider_id", 0)
	if target_id != _contact_id:
		_contact_id = target_id
		_damage_time = 0.0
	if not _has_contact:
		return
	_contact = to_local(hit["position"])
	_debris_in -= delta
	var target: Object = hit["collider"]
	if _debris_in <= 0.0 and not target.has_method(&"take_damage") and not target.has_method(&"apply_hit"):
		Projectile.surface_debris(_shooter.get_parent(), _gun.surface_pixel_scene, _gun.definition, hit, global_transform.x)
		_debris_in = 0.12
	if target.has_method(&"take_damage") or target.has_method(&"apply_hit"):
		_damage_time += delta
		while _damage_time + 0.000001 >= _style.damage_tick:
			_damage_time -= _style.damage_tick
			HitDamage.apply(target, _attack, _style.damage_per_second * _style.damage_tick, hit["position"], global_transform.x)


func track_aim(target: Vector2, shooter_position: Vector2, current: float, delta: float) -> float:
	if delta <= 0.0:
		return current
	var direction := target - shooter_position
	if direction.length_squared() <= 1.0:
		return current
	return rotate_toward(current, direction.angle() - PI / 2.0, deg_to_rad(_style.turn_speed) * delta)


func _draw() -> void:
	if _style == null or not is_instance_valid(_gun):
		return
	if not EffectView.intersects(self, maxf(175.0, _style.width * 2.5), _length):
		return
	var charge := clampf(_charge_time / _style.charge_duration, 0.0, 1.0)
	var pulse := 1.0 + sin(_animation_time * 29.0) * 0.14
	if _gun.is_visible_in_tree():
		var weapon_length := minf(115.0, global_position.distance_to(_gun.global_position))
		_draw_ribbon(-weapon_length, 0.0, 10.0 + charge * 5.0, 40.0, 3.0)
		_draw_core((5.0 + charge * 5.0) * pulse)
	if not is_firing:
		return
	if _length > 0.0:
		var end := Vector2(_length, 0.0)
		draw_line(Vector2.ZERO, end, Color(_style.edge_color, 0.24), _style.width * 1.45)
		draw_line(Vector2.ZERO, end, _style.edge_color, _style.width)
		draw_line(Vector2.ZERO, end, _style.body_color, _style.width * 0.72)
		draw_line(Vector2.ZERO, end, _style.core_color, _style.width * 0.35)
		if _style.ribbon_enabled:
			_draw_ribbon(0.0, _length, _style.width * 0.72, 235.0, 6.0)
	if _has_contact:
		_draw_contact(pulse)


func _draw_ribbon(start: float, end: float, radius: float, wavelength: float, width: float) -> void:
	var count := clampi(ceili((end - start) / (wavelength / 14.0)), 2, 150)
	var points := PackedVector2Array()
	for index in range(count + 1):
		var x := lerpf(start, end, float(index) / count)
		points.append(Vector2(x, sin(x * TAU / wavelength - _ribbon_phase) * radius).round())
	draw_polyline(points, Color(_style.edge_color, 0.62), width + 3.0)
	draw_polyline(points, Color(_style.body_color, 0.6), width * 0.6)
	var highlight := PackedVector2Array()
	for index in count:
		var x := (points[index].x + points[index + 1].x) * 0.5
		if cos(x * TAU / wavelength - _ribbon_phase) >= 0.0:
			if highlight.is_empty():
				highlight.append(points[index])
			highlight.append(points[index + 1])
		elif not highlight.is_empty():
			draw_polyline(highlight, _style.core_color, width)
			highlight.clear()
	if not highlight.is_empty():
		draw_polyline(highlight, _style.core_color, width)


func _draw_core(radius: float) -> void:
	var diamond := PackedVector2Array([Vector2(-radius, 0.0), Vector2(0.0, -radius), Vector2(radius, 0.0), Vector2(0.0, radius)])
	draw_primitive(diamond, [_style.edge_color], [])
	var inner := PackedVector2Array()
	for point in diamond:
		inner.append(point * 0.62)
	draw_primitive(inner, [_style.core_color], [])


func _draw_contact(pulse: float) -> void:
	var scale := _style.width * 0.65 * pulse
	var outline := PackedVector2Array([
		Vector2(0, -0.8), Vector2(-1.5, -1.55), Vector2(-0.58, -0.35),
		Vector2(-2.6, 0.0), Vector2(-0.58, 0.35),
		Vector2(-1.5, 1.55), Vector2(0, 0.8),
	])
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for point in outline:
		outer.append(_contact + point * scale)
		inner.append(_contact + point * scale * 0.71)
	draw_colored_polygon(outer, _style.edge_color)
	draw_colored_polygon(inner, _style.core_color)
