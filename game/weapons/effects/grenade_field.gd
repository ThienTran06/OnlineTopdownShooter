extends Node2D

const EffectView := preload("res://game/weapons/effects/effect_view.gd")
## Detonation applies the first pulse. Only a live fire patch repeats it.
## Replicas receive the same age and never run this node's physics process.
const Kind := GrenadeDefinition.Kind
var definition: GrenadeDefinition
var attack: Dictionary
var age := 0.0
var _pulse_index := 1
var flames := PackedVector2Array()
var _refresh := -1
var _painted_frame := -1
var _painted_flames := PackedVector2Array()


func _sample_ground() -> void:
	flames.clear()
	var world := get_world_2d().direct_space_state
	for i in 64:
		var p := (Vector2.from_angle(i * 2.39996) * definition.radius * sqrt((i + 0.5)/64.0) * 0.94).snapped(Vector2(4,4))
		p += Vector2.from_angle(i * 13.74) * definition.radius * 0.042
		var ray := PhysicsRayQueryParameters2D.create(global_position, global_position + p, 1)
		ray.hit_from_inside = true
		if world.intersect_ray(ray).is_empty():
			flames.append(p)


func _ready() -> void:
	z_index = 1 if definition.kind == Kind.INCENDIARY else 7


func _physics_process(delta: float) -> void:
	if definition.kind == Kind.INCENDIARY and _refresh != int(age * 4):
		_refresh = int(age * 4)
		_sample_ground()
	age += delta
	var lifetime := 0.65
	if definition.kind == Kind.INCENDIARY:
		lifetime = definition.duration
		while _pulse_index * definition.tick_seconds < lifetime - 0.00001 and _pulse_index * definition.tick_seconds <= age + 0.00001:
			_pulse_index += 1
			get_parent().grenade_pulse(global_position, definition, attack)
	if age >= lifetime:
		queue_free()
	else:
		refresh_art()


func refresh_art() -> void:
	if definition.kind == Kind.INCENDIARY:
		# Flames are already sampled at 20 Hz. Preserve smooth final fade and changes to cover.
		var frame := floori(age * 20)
		if _painted_frame == frame and definition.duration - age > 0.2 and _painted_flames == flames:
			return
		_painted_frame = frame
		_painted_flames = flames
	queue_redraw()


func _draw() -> void:
	var r := definition.radius
	if not EffectView.intersects(self, r * 1.6 + 64.0):
		_painted_frame = -1
		return
	if definition.kind == Kind.INCENDIARY:
		_draw_flames(r)
		return
	var frozen := definition.kind == Kind.CRYO
	var tint := Color("#64eaff") if frozen else Color("#ff5937")
	var light := Color("#d2ffff") if frozen else Color("#ffde72")
	var t := clampf(age / 0.65, 0, 1)
	var front := r * (1.0 - pow(1.0 - t, 5.0))
	draw_circle(Vector2.ZERO, front, Color(tint, 0.33 * (1.0-t)))
	draw_arc(Vector2.ZERO, front, 0, TAU, 40, Color(light, 1.0-t), 14*(1.0-t))
	draw_arc(Vector2.ZERO, front*0.84, 0, TAU, 32, Color(tint, 1.0-t), 6)
	if t < 0.3:
		draw_circle(Vector2.ZERO, r*(0.3-t), Color.WHITE)
	for i in 24:
		var dir := Vector2.from_angle(i*TAU/24)
		var tip := (dir*front*(0.62+0.38*sin(i*43.2)*sin(i*43.2))).snapped(Vector2(5,5))
		var size := (1.0-t)*r*0.15
		draw_line(tip-dir*size, tip, Color(tint, 1.0-t), 12)
		draw_line(tip-dir*size*0.65, tip, Color(light, 1.0-t), 5)
		if frozen and i % 2 == 0:
			for j in 3:
				var ray := dir.rotated(j * PI/3) * size * 0.48
				draw_line(tip-ray, tip+ray, Color(light, 1.0-t), 4)


func _draw_flames(r: float) -> void:
	var fade := clampf((definition.duration - age) * 5, 0, 1)
	var time := floorf(age*20) / 20.0
	var step := maxf(3, roundf(r / 42))
	for i in flames.size():
		var p := flames[i].snapped(Vector2.ONE * step)
		var t := fposmod(time * (1.6 + 0.13*(i%6)) + i*0.38197, 1)
		var heat := sin(PI*t)
		var sway := roundf(sin(i+time*7))
		var h := 2 + roundi(heat * (3+i%5))
		var rad := 3 + i%3
		var tail := 1 if i%2 else -1
		var base := 0.68 + 0.32*heat
		# Stagger the hot tips and keep a dark, low bed of embers between them.
		draw_set_transform(p, 0, Vector2.ONE*step)
		draw_rect(Rect2(-rad,-3,rad*2,6), Color(0.78,0.065,0.01,0.32*fade))
		draw_rect(Rect2(1-rad,-4,rad*2-2,8), Color(0.99,0.18,0.015,0.44*fade))
		draw_rect(Rect2(-3,-2,6,4), Color(0.93,0.075,0.01,base*fade))
		draw_rect(Rect2(-2,-h*0.65,4,h*0.65+2), Color(1,0.21,0.015,base*fade))
		draw_rect(Rect2(sway-1,-h,2,h-1), Color(1,0.36,0.02,heat*fade))
		draw_rect(Rect2(sway+tail,-h-1,1,3),Color(1,0.47,0.06,heat*fade))
		draw_rect(Rect2(-1,-h*0.45,2,h*0.45+1), Color(1,0.68,0.06,base*fade))
		draw_rect(Rect2(2*tail,-2-heat*3,1,4), Color(1,0.42,0.03,fade*(1-heat*0.5)))
		if i % 3 != 1:
			draw_rect(Rect2(0,-1,1,2),Color(1,0.98,0.63,heat*fade))
		draw_rect(Rect2(sway*3,-h-roundf(6*t),1,1),Color(1,0.77,0.14,(1-t)*fade))
	draw_set_transform(Vector2.ZERO)
