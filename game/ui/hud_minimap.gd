@tool
extends Control

const TEAM_COLORS := [Color("#54dcff"), Color("#ff817d")]
const TEAM_GROUND := [Color("#25404d"), Color("#493439")]
const COVER := Color("#586d77")
const WATER := Color("#174e61")
const GROUND := Color("#283f3c")
const GRID := Color(0.64, 0.84, 0.84, 0.13)

@export_range(1500.0, 18000.0, 100.0) var visible_world_width := 4900.0:
	set(value):
		visible_world_width = value
		queue_redraw()
@export var arena_size := Vector2(17370, 7335)

var overview := false
var _arena: Node2D
var _bridges: Array[Rect2] = []
var _island: Array[Rect2] = []
var _cover: Array[PackedVector2Array] = []
var _water: Array[PackedVector2Array] = []
var _flags: Array[Vector2] = []
var _team_areas: Array[PackedVector2Array] = []
var _capture_zones: Array[Vector2] = []
const SONAR_PERIOD := 3.0
const SONAR_DURATION := 0.95
var _carrier_teams := [-1, -1]
var _carried_here := [false, false]
var _pings := [0.0, 0.0]
var _local_team := 0
var _heading := 0.0
var _position := Vector2.ZERO
var _contacts := PackedVector3Array()
var _boss_point := Vector2.INF
const GOLD := Color("#ffd45a")


# All children inherit this Control's clip. Panning moves the terrain; it
# does not rebuild its polygons, grid, flag icons or the contact circles.
var _terrain: Node2D
var _pins: Node2D
var _ring: Node2D
var _arrow: Node2D
var _marks: Array[Node2D] = []
var _marker_keys := [[], []]
var _top: Node2D
var _layout: Array = []
var _ring_team := -1
var _crown: Node2D
var _pointer: Node2D


func _layer(key: String, paint: Callable) -> Node2D:
	var node := Node2D.new()
	node.name = key
	add_child(node)
	if paint.is_valid():
		node.draw.connect(paint)
	return node


func _ready() -> void:
	_terrain = _layer("Terrain", _draw_terrain)
	_pins = _layer("Contacts", Callable())
	_ring = _layer("Viewer", _draw_viewer)
	_arrow = _layer("Facing", _draw_arrow)
	for i in 2:
		_marks.append(_layer("Flag%d" % i, _paint_flag.bind(i)))
	_pointer = _layer("BossBearing", _paint_pointer)
	_crown = _layer("Boss", _paint_crown)
	_top = _layer("Border", _paint_top)


func set_contacts(viewer: DemoPawn, pawns: Array[DemoPawn], boss: Node2D) -> void:
	if _arena == null:
		return
	var points := PackedVector3Array()
	for unit in pawns:
		if unit == viewer or not unit.alive:
			continue
		if unit.team_id != viewer.team_id and (unit.is_stealthed() or unit.revealed_for <= 0.0):
			continue
		var fixed := unit.team_id != viewer.team_id and unit.radar_point.is_finite()
		var p := _arena.to_local(unit.radar_point if fixed else unit.global_position)
		var d := (p - _focus()).abs() * size.x / visible_world_width
		if d.x <= size.x * 0.5 and d.y <= size.y * 0.5:
			points.append(Vector3(p.x, p.y, unit.team_id))
	var marker := _arena.to_local(boss.global_position) if is_instance_valid(boss) and not boss.is_queued_for_deletion() else Vector2.INF
	if points != _contacts or marker != _boss_point:
		_contacts = points
		_boss_point = marker
		queue_redraw()


func _draw_boss() -> void:
	var offset := (_boss_point - _focus()) * size.x / visible_world_width
	var outside := offset.abs().x > size.x * 0.5 or offset.abs().y > size.y * 0.5
	var p := _edge_point(offset) if outside else (size * 0.5 + offset).clamp(Vector2(8, 8), size - Vector2(8, 8))
	if outside:
		var dir := offset.normalized()
		for team in _flags.size():
			if _carrier_teams[team] >= 0 and _offscreen(team) and _edge_point(_relative(team)).distance_to(p) < 19:
				p -= dir * 19
		_pointer.position = p
		_pointer.rotation = dir.angle()
	_pointer.visible = outside
	_crown.position = p


func _paint_pointer() -> void:
	_pointer.draw_primitive([Vector2(13,0), Vector2(6,4), Vector2(6,-4)], [GOLD], [])


func _paint_crown() -> void:
	var p := Vector2.ZERO
	_crown.draw_circle(p, 8.0, Color("#111925"))
	_crown.draw_circle(p, 7.0, GOLD, false, 1.4, true)
	_crown.draw_colored_polygon(PackedVector2Array([p + Vector2(-5,-3), p + Vector2(-2,0), p + Vector2(0,-4), p + Vector2(2,0), p + Vector2(5,-3), p + Vector2(3,3), p + Vector2(-3,3)]), GOLD)


func bind_arena(arena: Node2D) -> void:
	_layout.clear()
	_arena = arena
	_bridges.clear()
	_island.clear()
	var art := arena.get_node_or_null("MinimalVisuals")
	if art != null:
		arena_size = art.map_size
		if art.has_method("bridge_decks"):
			_bridges = art.bridge_decks()
		if art.has_method("boss_footprint"):
			_island = art.boss_footprint()
	_carrier_teams.fill(-1)
	_carried_here.fill(false)
	_pings.fill(0.0)
	_cover.clear()
	_water.clear()
	_flags.clear()
	_team_areas.clear()
	_capture_zones.clear()
	for group_name in ["Walls", "CoverCrates", "Furniture"]:
		var group := arena.get_node_or_null(group_name)
		if group == null:
			continue
		for child in group.find_children("*", "CollisionShape2D", true, false):
			var collider := child as CollisionShape2D
			var rect := collider.shape as RectangleShape2D
			if rect != null and not collider.disabled:
				_cover.append(_to_arena(collider, _corners(Rect2(-rect.size / 2.0, rect.size))))
	var river := arena.get_node_or_null("River")
	if river != null:
		for collider in river.find_children("*", "CollisionPolygon2D", true, false):
			var polygon := collider as CollisionPolygon2D
			if not polygon.disabled:
				_water.append(_to_arena(polygon, polygon.polygon))
	for team_path in ["Objectives/Blue", "Objectives/Red"]:
		var flag := arena.get_node_or_null(team_path + "/FlagBase") as Node2D
		var capture := arena.get_node_or_null(team_path + "/CaptureZone") as Node2D
		var collider := arena.get_node_or_null(team_path + "/TeamArea/Collider") as CollisionShape2D
		var area := PackedVector2Array()
		if collider != null and collider.shape is RectangleShape2D:
			var area_size: Vector2 = collider.shape.size
			area = _to_arena(collider, _corners(Rect2(-area_size / 2.0, area_size)))
		_team_areas.append(area)
		_flags.append(arena.to_local(flag.global_position) if flag != null else Vector2.INF)
		_capture_zones.append(arena.to_local(capture.global_position) if capture != null else Vector2.INF)
	queue_redraw()


func set_player_pose(world_position: Vector2, heading: float, team := 0) -> void:
	if _arena == null:
		return
	var point := _arena.to_local(world_position)
	if point.is_equal_approx(_position) and is_equal_approx(heading, _heading) and _local_team == team:
		return
	_local_team = team
	_position = point
	_heading = heading
	queue_redraw()


func set_flag_position(team: int, world_position: Vector2, carrier_team := -1, here := false) -> void:
	if _arena == null or team < 0 or team >= _flags.size():
		return
	var point := _arena.to_local(world_position) if world_position.is_finite() else Vector2.INF
	if _flags[team] == point and _carrier_teams[team] == carrier_team and _carried_here[team] == here:
		return
	if _carrier_teams[team] != carrier_team:
		_pings[team] = 0.0
	_flags[team] = point
	_carrier_teams[team] = carrier_team
	_carried_here[team] = here
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		return
	for team in _flags.size():
		if _carrier_teams[team] < 0 or _carrier_teams[team] == _local_team or not _offscreen(team):
			_pings[team] = 0.0
			continue
		var before: float = _pings[team]
		_pings[team] = fmod(before + delta, SONAR_PERIOD)
		if before <= SONAR_DURATION or _pings[team] <= SONAR_DURATION:
			queue_redraw()


func _focus() -> Vector2:
	return arena_size * 0.5 if overview else _position


func _relative(team: int) -> Vector2:
	return (_flags[team] - _focus()) * size.x / visible_world_width


func _offscreen(team: int) -> bool:
	var p := _relative(team).abs()
	return p.x > size.x * 0.5 or p.y > size.y * 0.5


func _edge_point(offset: Vector2) -> Vector2:
	# Intersect the actual bearing with the inset rectangle, including its corners.
	var bounds := (size * 0.5 - Vector2(14, 14)).max(Vector2.ONE)
	var ratio := (offset.abs() / bounds)
	return size * 0.5 + offset / maxf(1.0, maxf(ratio.x, ratio.y))


func set_ground_opacity(value: float) -> void:
	self_modulate.a = value
	if is_instance_valid(_terrain):
		_terrain.modulate.a = value


func _draw() -> void:
	if size.x < 1.0 or not is_instance_valid(_terrain):
		return
	if not overview:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#101d25"))
	var px := size.x / visible_world_width
	var origin := size * 0.5 - _focus() * px
	var layout := [size, px, overview, arena_size]
	if layout != _layout:
		_layout = layout
		_terrain.queue_redraw()
		_ring.queue_redraw()
		_top.queue_redraw()
	_terrain.position = origin
	_pins.position = origin
	for i in maxi(_contacts.size(), _pins.get_child_count()):
		if i == _pins.get_child_count():
			var pin := Node2D.new()
			_pins.add_child(pin)
			pin.draw.connect(_paint_contact.bind(pin))
		var dot := _pins.get_child(i) as Node2D
		dot.visible = i < _contacts.size()
		if dot.visible:
			var contact := _contacts[i]
			dot.position = Vector2(contact.x, contact.y) * px
			if dot.get_meta(&"team", -1) != int(contact.z):
				dot.set_meta(&"team", int(contact.z))
				dot.queue_redraw()
	if _local_team != _ring_team:
		_ring_team = _local_team
		_ring.queue_redraw()
	_ring.position = origin + _position * px
	_arrow.position = _ring.position
	_arrow.rotation = _heading
	var last_point := Vector2.INF
	for team in _marks.size():
		var icon := _marks[team]
		if team >= _flags.size() or not _flags[team].is_finite():
			icon.hide()
			continue
		var offset := _relative(team)
		var outside := _offscreen(team)
		if outside and _carrier_teams[team] < 0:
			icon.hide()
			continue
		icon.show()
		var at := _edge_point(offset) if outside else size * 0.5 + offset
		if outside and last_point.distance_to(at) < 19.0:
			at -= offset.normalized() * 20.0
		if outside:
			last_point = at
		icon.position = at
		var carrier: int = _carrier_teams[team]
		var flag_at := at
		if carrier >= 0 and not outside:
			flag_at.y += 12.0 if at.y < 20.0 else -17.0 if _carried_here[team] else -11.0
		var local_sign := flag_at.clamp(Vector2(6, 7), size - Vector2(7, 7)) - at
		var key := [outside, carrier, local_sign, offset.normalized() if outside else Vector2.ZERO, _local_team, _carried_here[team]]
		if key != _marker_keys[team] or (outside and carrier != _local_team):
			_marker_keys[team] = key
			icon.queue_redraw()
	_crown.visible = _boss_point.is_finite()
	if _crown.visible:
		_draw_boss()
	else:
		_pointer.hide()


func _draw_terrain() -> void:
	if _arena == null or size.x < 1:
		return
	var px := size.x / visible_world_width
	var extent := arena_size * px
	_terrain.draw_rect(Rect2(Vector2.ZERO, extent), GROUND)
	_terrain.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * px)
	for team in _team_areas.size():
		if not _team_areas[team].is_empty():
			_terrain.draw_primitive(_team_areas[team], PackedColorArray([TEAM_GROUND[team]]), PackedVector2Array())
	for polygon in _water:
		_terrain.draw_colored_polygon(polygon, Color("#086080") if overview else WATER)
	for deck in _bridges:
		_terrain.draw_rect(deck, Color("#243246"))
	for part in _island:
		_terrain.draw_rect(part, Color("#3b434d"))
	if not _island.is_empty():
		_terrain.draw_circle(_island[0].get_center(), 560, Color("#f2c44d66"), false, 22)
	_terrain.draw_set_transform(Vector2.ZERO)
	var step := px * 650.0
	for column in range(-ceili(size.x / step), ceili((extent.x + size.x) / step)):
		var x := column * step
		_terrain.draw_line(Vector2(x, -size.y), Vector2(x, extent.y + size.y), GRID)
	for row in range(-ceili(size.y / step), ceili((extent.y + size.y) / step)):
		var y := row * step
		_terrain.draw_line(Vector2(-size.x, y), Vector2(extent.x + size.x, y), GRID)
	_terrain.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * px)
	var color := PackedColorArray([Color("#8196a3") if overview else COVER])
	for rect in _cover:
		_terrain.draw_primitive(rect, color, PackedVector2Array())
	_terrain.draw_set_transform(Vector2.ZERO)
	for team in _capture_zones.size():
		if _capture_zones[team].is_finite():
			var capture := _capture_zones[team] * px
			var radius := 14.0 if overview else 5.0
			_terrain.draw_circle(capture, radius, Color(TEAM_COLORS[team], 0.20))
			_terrain.draw_arc(capture, radius, 0.0, TAU, 32, TEAM_COLORS[team], 2.2 if overview else 1.2, true)


func _paint_contact(pin: Node2D) -> void:
	pin.draw_circle(Vector2.ZERO, 4.7, Color("#091424"), true, -1, true)
	pin.draw_circle(Vector2.ZERO, 3.3, TEAM_COLORS[pin.get_meta(&"team", 0)], true, -1, true)


func _draw_viewer() -> void:
	if overview:
		_ring.draw_circle(Vector2.ZERO, 16, Color(TEAM_COLORS[_local_team], 0.3))
		_ring.draw_circle(Vector2.ZERO, 13, Color.WHITE, false, 1.5, true)
	_ring.draw_circle(Vector2.ZERO, 11.0, Color(0.08, 0.18, 0.24, 0.95), true, -1.0, true)
	_ring.draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 24, TEAM_COLORS[_local_team], 1.0, true)


func _draw_arrow() -> void:
	_arrow.draw_colored_polygon(PackedVector2Array([Vector2(7, 0), Vector2(-4, 4), Vector2(-2, 0), Vector2(-4, -4)]), Color.WHITE)


func _paint_top() -> void:
	if overview:
		_top.draw_rect(Rect2(Vector2.ZERO, size).grow(-1), Color("#91b8c9"), false, 2.0)
		for i in 2:
			var start := Vector2(size.x * i, 0)
			_top.draw_line(start, start + Vector2.DOWN * size.y, TEAM_COLORS[i], 10)


func _paint_flag(team: int) -> void:
	var key: Array = _marker_keys[team]
	if key.is_empty():
		return
	var icon := _marks[team]
	var at := Vector2.ZERO
	var outside: bool = key[0]
	var bearing: Vector2 = key[3]
	var ink: Color = TEAM_COLORS[team]
	var backing := Color("#081522")
	var carrier: int = _carrier_teams[team]
	if outside:
		# Only an enemy carrier sends a ping. The triangle stays between pulses.
		var elapsed: float = _pings[team]
		if carrier != _local_team and elapsed < SONAR_DURATION:
			for delay in [0.0, 0.19]:
				var u: float = (elapsed - delay) / (SONAR_DURATION - delay)
				if u >= 0.0 and u < 1.0:
					icon.draw_circle(at, 9.0 + u * 35.0, Color(TEAM_COLORS[carrier], (1.0 - u) * 0.9), false, 1.75, true)
		var normal := bearing.orthogonal()
		icon.draw_colored_polygon(PackedVector2Array([at + bearing * 13, at + bearing * 7 - normal * 4, at + bearing * 7 + normal * 4]), ink)
		icon.draw_circle(at, 8.6, backing, true, -1, true)
		icon.draw_circle(at, 8.1, TEAM_COLORS[carrier], false, 1.5, true)
	elif carrier >= 0 and not _carried_here[team]:
		icon.draw_circle(at, 5.2, backing, true, -1, true)
		icon.draw_circle(at, 3.5, TEAM_COLORS[carrier], true, -1, true)
	var sign_at: Vector2 = key[2]
	var pole := sign_at + Vector2(-3.5, -5)
	icon.draw_line(pole, pole + Vector2(0, 10), backing, 3.5, true)
	icon.draw_line(pole, pole + Vector2(0, 10), ink, 1.6, true)
	var cloth := PackedVector2Array([pole, pole + Vector2(9, 1), pole + Vector2(7, 3.5), pole + Vector2(9, 6), pole + Vector2(0, 5), pole])
	icon.draw_polyline(cloth, backing, 2.0, true)
	cloth.resize(5)
	icon.draw_colored_polygon(cloth, ink)


func _to_arena(node: Node2D, points: PackedVector2Array) -> PackedVector2Array:
	var transformed := PackedVector2Array()
	for point in points:
		transformed.append(_arena.to_local(node.to_global(point)))
	return transformed


func _corners(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
