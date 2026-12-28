extends RefCounted
## Convex pieces in cast-local coordinates. A wall wholly within a spell
## creates a hole, so peeling off one outside strip per edge avoids filling it.
const TERRAIN := 5


static func _box(h: Vector2) -> PackedVector2Array:
	return PackedVector2Array([-h, Vector2(h.x,-h.y), h, Vector2(-h.x,h.y)])


static func _outline(shape: Shape2D) -> PackedVector2Array:
	if shape is RectangleShape2D:
		return _box(shape.size * 0.5)
	if shape is ConvexPolygonShape2D:
		return shape.points
	var points := PackedVector2Array()
	if shape is CircleShape2D:
		for i in 48:
			points.append(Vector2.from_angle(i * TAU / 48) * shape.radius)
	else:
		return _box(shape.get_rect().size * 0.5)
	return points


static func _valid(p: PackedVector2Array) -> bool:
	if p.size() < 3:
		return false
	var area := 0.0
	for i in p.size():
		area += p[i-1].cross(p[i])
	return absf(area) > 0.1


static func _subtract(poly: PackedVector2Array, wall: PackedVector2Array, out: Array) -> void:
	if Geometry2D.intersect_polygons(poly, wall).is_empty():
		out.append(poly)
		return
	var rest := poly
	for i in wall.size():
		var start := wall[i-1]
		var edge := wall[i] - start
		var keep := PackedVector2Array()
		var inside := PackedVector2Array()
		for j in rest.size():
			var a := rest[j-1]
			var b := rest[j]
			var da := edge.cross(a - start)
			var db := edge.cross(b - start)
			if (da < 0 and db > 0) or (db < 0 and da > 0):
				var cut := a.lerp(b, da / (da - db))
				keep.append(cut)
				inside.append(cut)
			if db <= 0:
				keep.append(b)
			if db >= 0:
				inside.append(b)
		if _valid(keep):
			out.append(keep)
		if not _valid(inside):
			break
		rest = inside


static func pieces(combat: DemoCombat, spell: SpellCardDefinition, point: Vector2, angle := 0.0) -> Array:
	var query := PhysicsShapeQueryParameters2D.new()
	if spell.is_rectangle():
		var shape := RectangleShape2D.new()
		shape.size = spell.half_extents() * 2.0
		query.shape = shape
	else:
		var circle := CircleShape2D.new()
		circle.radius = spell.effective_radius()
		query.shape = circle
	query.transform = Transform2D(angle, point)
	query.collision_mask = TERRAIN
	var result := [_outline(query.shape)]
	for hit in combat.get_world_2d().direct_space_state.intersect_shape(query, 128):
		var body: CollisionObject2D = hit.collider
		var owner := body.shape_find_owner(hit.shape)
		var transform := query.transform.affine_inverse() * body.global_transform * body.shape_owner_get_transform(owner)
		for index in body.shape_owner_get_shape_count(owner):
			if body.shape_owner_get_shape_index(owner, index) != hit.shape:
				continue
			var wall := transform * _outline(body.shape_owner_get_shape(owner, index))
			if Geometry2D.is_polygon_clockwise(wall):
				wall.reverse()
			var next := []
			for piece in result:
				_subtract(piece, wall, next)
			result = next
			if result.is_empty():
				return []
	return result


static func touches(parts: Array, point: Vector2, radius: float) -> bool:
	for poly: PackedVector2Array in parts:
		if Geometry2D.is_point_in_polygon(point, poly):
			return true
		for i in poly.size():
			if Geometry2D.get_closest_point_to_segment(point, poly[i-1], poly[i]).distance_squared_to(point) <= radius * radius:
				return true
	return false
