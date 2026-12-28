extends StaticBody2D
## Same layer as permanent cover. Movement and shots both stop here. Do not scale the physical shape for the FX.
var _size: Vector2
var _elapsed := 0.0
var _duration: float


var parts := []
var facets := preload("res://game/weapons/effects/ice_facets.gd").new()


func setup(spell: SpellCardDefinition, pieces: Array) -> void:
	collision_layer = 1
	collision_mask = 0
	z_index = 4
	_size = spell.half_extents() * 2.0
	_duration = spell.wall_duration
	build(pieces)
	if DisplayServer.get_name() != "headless":
		OutpostAudio.play_world(get_parent() if get_parent() != null else self, global_position, &"card_ice_wall_cast", 0.03, 0.0, 2200.0)


func build(pieces: Array) -> void:
	parts = pieces
	clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	for piece in parts:
		var shape := ConvexPolygonShape2D.new()
		shape.points = piece
		var collider := CollisionShape2D.new()
		collider.shape = shape
		add_child(collider)
	add_child(facets)
	add_to_group(&"ice_walls")


func _draw() -> void:
	for piece in parts:
		draw_colored_polygon(piece, Color.WHITE)


func seconds_left() -> float:
	return maxf(0.0, _duration - _elapsed)


func overlaps_circle(point: Vector2, radius: float) -> bool:
	return preload("res://game/weapons/effects/spell_area.gd").touches(parts, to_local(point), radius)


func get_hit_surface() -> StringName:
	return &"ice"


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		OutpostAudio.play_world(get_parent() if get_parent() != null else self, global_position, &"card_ice_wall_shatter", 0.05, -1.0, 2000.0)
		queue_free()
		return
	if _elapsed < 0.65 or seconds_left() < 0.55 or Engine.get_physics_frames() % 4 == 0:
		facets.refresh()
