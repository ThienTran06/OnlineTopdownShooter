class_name BloodOoze
extends Node2D

const EffectView := preload("res://game/weapons/effects/effect_view.gd")

const FLIGHT := 0.16
const REST := 0.3
var victim: DemoPawn
var direction := Vector2.RIGHT
var ends := PackedVector2Array()
var age := 0.0


static func damage_range(items: Array) -> Vector2:
	var limits := Vector2(INF, 0)
	for item in items:
		if item is GunDefinition:
			limits.x = minf(limits.x, item.damage)
			limits.y = maxf(limits.y, item.damage)
	return limits if limits.is_finite() else Vector2(0, 1)


static func quantity(damage: float, limits: Vector2) -> int:
	var fraction := (damage - limits.x) / maxf(1.0, limits.y - limits.x)
	return clampi(3 + roundi(12 * fraction), 3, 15)


func trigger(origin: Vector2, incoming: Vector2, count: int) -> void:
	z_index = 6
	global_position = origin
	if not incoming.is_zero_approx():
		direction = incoming.normalized()
	for i in count:
		var fan := 2.25 if i % 4 == 0 else 1.15
		ends.append(direction.rotated(randf_range(-fan, fan)) * randf_range(48, 126))
	queue_redraw()


func _process(delta: float) -> void:
	age += delta
	if age >= FLIGHT + REST:
		queue_free()
	elif age < FLIGHT or z_index != 1:
		if age >= FLIGHT:
			# Always paint the last settled frame, also when the camera returns.
			z_index = 1
		elif not EffectView.intersects(self, 180.0):
			return
		queue_redraw()


func _draw() -> void:
	var t := minf(1, age / FLIGHT)
	for i in ends.size():
		var p := ends[i] * (1 - (1-t)*(1-t)) + Vector2.UP * sin(PI*t) * (12 + 5*(i%3))
		var size := 7 if i % 3 == 0 else 5
		var cell := Rect2(p.snapped(Vector2(3,3)), Vector2(size, size))
		draw_rect(cell.grow(1.5), Color("#610e24"))
		draw_rect(cell, Color("#ff3947") if t < 1.0 else Color("#be1433"))
