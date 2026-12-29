class_name BloodOoze
extends Node2D

const FRAMES := preload("res://game/weapons/effects/blood_impact_frames.tres")

const LIFETIME := 0.8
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
	rotation = direction.angle()
	for i in count:
		var fan := 2.25 if i % 4 == 0 else 1.15
		ends.append(direction.rotated(randf_range(-fan, fan)) * randf_range(48, 126))
	var art := AnimatedSprite2D.new()
	art.sprite_frames = FRAMES
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.scale = Vector2.ONE * clampf(1.8 + 0.05 * float(count), 1.8, 2.6)
	add_child(art)
	art.play(&"splat")


func _process(delta: float) -> void:
	age += delta
	if age >= LIFETIME:
		queue_free()
