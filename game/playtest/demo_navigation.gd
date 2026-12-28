class_name DemoNavigation
extends RefCounted

const STEP := 216
const MASK := 5
const SEARCH_RADIUS := 1150.0
const BUCKET_SIZE := STEP * 3.0
const COVER_RADIUS := 560.0
const LINKS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 1)]

var _space: PhysicsDirectSpaceState2D
var _graph := AStar2D.new()
var _query := PhysicsShapeQueryParameters2D.new()
var _points := PackedVector2Array()
var _buckets: Dictionary[Vector2i, PackedInt32Array] = {}


func build(arena: Node2D, bounds: Vector2, actor_radius: float) -> void:
	_graph.clear()
	_points.clear()
	_buckets.clear()
	_space = arena.get_world_2d().direct_space_state
	var circle := CircleShape2D.new()
	circle.radius = actor_radius + 6.0
	_query.shape = circle
	_query.collision_mask = MASK
	var nodes := {}
	for y in range(STEP / 2, int(bounds.y), STEP):
		for x in range(STEP / 2, int(bounds.x), STEP):
			var world := arena.to_global(Vector2(x, y))
			if point_is_clear(world):
				var index := _points.size()
				_add_point(world)
				nodes[Vector2i(x, y)] = index
	for cell: Vector2i in nodes:
		var from: int = nodes[cell]
		for offset: Vector2i in LINKS:
			var key := cell + offset * STEP
			if nodes.has(key):
				var to: int = nodes[key]
				if can_travel(_points[from], _points[to]):
					_graph.connect_points(from, to)
	_add_landmarks(arena)


func _add_point(point: Vector2) -> void:
	var index := _points.size()
	_points.append(point)
	_graph.add_point(index, point)
	var key := Vector2i((point / BUCKET_SIZE).floor())
	if not _buckets.has(key):
		_buckets[key] = PackedInt32Array()
	_buckets[key].append(index)


# Only index the static point positions. Paths and cover still test today's
# colliders (including temporary ice). Keep point order for equidistant ties.
func _nearby(point: Vector2, radius: float) -> PackedInt32Array:
	var extent := Vector2.ONE * radius
	var first := Vector2i(((point - extent) / BUCKET_SIZE).floor())
	var last := Vector2i(((point + extent) / BUCKET_SIZE).floor())
	var result := PackedInt32Array()
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var key := Vector2i(x, y)
			if _buckets.has(key):
				result.append_array(_buckets[key])
	result.sort()
	return result


func point_is_clear(point: Vector2) -> bool:
	_query.motion = Vector2.ZERO
	_query.transform = Transform2D(0.0, point)
	return _space.intersect_shape(_query, 1).is_empty()


func can_travel(start: Vector2, end: Vector2) -> bool:
	_query.transform = Transform2D(0.0, start)
	_query.motion = end - start
	var result := _space.cast_motion(_query)
	return result.size() >= 2 and result[0] >= 0.999


func destination_path(start: Vector2, target: Vector2) -> PackedVector2Array:
	var clear_target := point_is_clear(target)
	if clear_target and can_travel(start, target):
		return PackedVector2Array([target])
	var from := _connection(start)
	var to := _connection(target)
	if from < 0 or to < 0:
		return PackedVector2Array()
	var route := _graph.get_point_path(from, to)
	if not route.is_empty() and clear_target and can_travel(route[-1], target):
		route.append(target)
	return route


func nearby_cover(origin: Vector2, threat: Vector2, combat: DemoCombat) -> Vector2:
	var best := Vector2.INF
	var distance := COVER_RADIUS ** 2
	for index in _nearby(origin, COVER_RADIUS):
		var point := _points[index]
		var d := origin.distance_squared_to(point)
		if d >= distance or combat.wall_hit(threat, point).is_empty():
			continue
		if can_travel(origin, point):
			distance = d
			best = point
	return best


func _connection(position: Vector2) -> int:
	var best := -1
	var distance := SEARCH_RADIUS ** 2
	var candidates := _nearby(position, SEARCH_RADIUS)
	# Usually just one cast: check the closest node before testing alternatives.
	for index in candidates:
		var d := _points[index].distance_squared_to(position)
		if d < distance:
			best = index
			distance = d
	if best < 0 or can_travel(position, _points[best]):
		return best
	var blocked := best
	best = -1
	distance = SEARCH_RADIUS ** 2
	for index in candidates:
		var d := _points[index].distance_squared_to(position)
		if index != blocked and d < distance and can_travel(position, _points[index]):
			best = index
			distance = d
	return best


func _add_landmarks(arena: Node2D) -> void:
	var landmarks: Array[Node] = arena.get_node("Crossings").get_children()
	for team in ["Blue", "Red"]:
		var objective := arena.get_node("Objectives/" + team)
		landmarks.append_array(objective.get_node("GateMarkers").get_children())
		landmarks.append_array(objective.get_node("Spawns").get_children())
		landmarks.append(objective.get_node("CaptureZone"))
		landmarks.append(objective.get_node("FlagBase"))
	for landmark: Node2D in landmarks:
		var point := landmark.global_position
		if not point_is_clear(point):
			continue
		var index := _points.size()
		var neighbors := _nearby(point, STEP * 2.5)
		_add_point(point)
		for nearby in neighbors:
			if point.distance_squared_to(_points[nearby]) <= (STEP * 2.5) ** 2 and can_travel(point, _points[nearby]):
				_graph.connect_points(index, nearby)


# Find a clear patrol post on the intended side of the formation even near a wall.
func open_post(anchor: Vector2, offset: Vector2) -> Vector2:
	var target := anchor+offset
	if point_is_clear(target) and can_travel(anchor,target):
		return target
	var nearest := Vector2.INF
	var best := INF
	for i in _nearby(target, 800.0):
		var point := _points[i]
		var d := target.distance_squared_to(point)
		if d >= best or (point-anchor).dot(offset.normalized()) < 190:
			continue
		if can_travel(anchor,point):
			nearest = point
			best = d
	if nearest.is_finite():
		return nearest
	# A friendly carrier may be in a doorway. Keep each side distinct and route
	# around the obstruction through the normal navigation graph.
	var link := _connection(target)
	return _points[link] if link >= 0 else target
