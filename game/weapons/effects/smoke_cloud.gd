class_name SmokeCloud
extends Node2D

const EffectView := preload("res://game/weapons/effects/effect_view.gd")

var definition: GrenadeDefinition
var age := 0.0
var _puffs: Array[Vector2] = []
var _art := preload("res://assets/Chosen assets from raw assets and gen assets/Demo equipment/smoke_puff.png")


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 9
	for index in 31:
		var angle := index * 2.39996
		_puffs.append(Vector2.from_angle(angle) * sqrt(index / 31.0))


func _process(delta: float) -> void:
	age += delta
	if age >= definition.duration:
		queue_free()
	else:
		queue_redraw()


func current_radius() -> float:
	return _expansion() * definition.radius if age < definition.duration else 0.0


func contains(point: Vector2) -> bool:
	return global_position.distance_squared_to(point) < current_radius() ** 2


func _expansion() -> float:
	return clampf(age / 0.38, 0.1, 1.0)


func _draw() -> void:
	if not EffectView.intersects(self, definition.radius * 1.5 + 8):
		return
	var expansion := _expansion()
	var fade := clampf((definition.duration - age) / 0.8, 0.0, 1.0)
	for index in _puffs.size():
		var drift := _puffs[index] * definition.radius * 0.81 * expansion
		var size := definition.radius * (0.73 + 0.07 * sin(index * 1.71 + age)) * expansion
		drift += Vector2.from_angle(index + age * 1.25) * 5.0 * expansion
		var tint := Color(0.73, 0.81, 0.83, 0.96 * fade)
		draw_texture_rect(_art, Rect2(drift - Vector2.ONE * size * 0.5, Vector2.ONE * size), false, tint)
