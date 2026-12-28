extends RefCounted
## Run once per batch of spawns, on the authoritative match only.
## Reserve destinations during slides, so a second death cannot reuse a moving drop's spot.

const STEP := ItemDrop.SPACING + 0.5 # Keep a small margin for world-space rounding.
const MAX_RINGS := 8

var _cells := {}
var _bounds: Rect2
var _game: DemoMatch


static func resolve(game: DemoMatch) -> void:
	var layout := new()
	layout._game = game
	layout._bounds = Rect2(Vector2.ZERO, game.arena.get_node("MinimalVisuals").map_size).grow(-ItemDrop.ICON_RADIUS)
	# Natural locations get priority. Neither the marker nor its respawn timer moves.
	var loose: Array[ItemDrop] = []
	for drop: ItemDrop in game.get_tree().get_nodes_in_group(ItemDrop.GROUP):
		if drop.is_queued_for_deletion() or not game.is_ancestor_of(drop):
			continue
		if drop.get_parent() is ItemDropLocation:
			layout._place(drop)
		else:
			loose.append(drop)
	for drop in loose:
		layout._place(drop)


func _cell(point: Vector2) -> Vector2i:
	return Vector2i((point / ItemDrop.SPACING).floor())


func _reserve(drop: ItemDrop) -> void:
	var key := _cell(drop.resting_point())
	if not _cells.has(key):
		_cells[key] = []
	_cells[key].append(drop)


func _overlap(point: Vector2, ignore: ItemDrop = null) -> ItemDrop:
	var key := _cell(point)
	for y in range(-1, 2):
		for x in range(-1, 2):
			var cell := key + Vector2i(x, y)
			if not _cells.has(cell):
				continue
			for other: ItemDrop in _cells[cell]:
				if other != ignore and point.distance_squared_to(other.resting_point()) < ItemDrop.SPACING ** 2:
					return other
	return null


func _free(drop: ItemDrop, point: Vector2, moving: ItemDrop = null) -> bool:
	if not _bounds.has_point(_game.arena.to_local(point)) or _overlap(point, moving) != null:
		return false
	var origin := drop.global_position
	return (_game.navigation.point_is_clear(point)
		and _game.combat.wall_hit(origin, point, DemoMatch.WORLD_MASK).is_empty()
		and _game.navigation.can_travel(origin, point))


func _place(drop: ItemDrop) -> void:
	var start := drop.resting_point()
	var other := _overlap(start)
	if other != null:
		var dest := _separate(drop, other, start)
		drop.slide_to(dest)
	_reserve(drop)


func _separate(drop: ItemDrop, other: ItemDrop, start: Vector2) -> Vector2:
	var anchor := other.resting_point()
	var axis := anchor.direction_to(start) if anchor != start else Vector2.RIGHT
	# Split the displacement when both are loose and the path is clear on both sides.
	if not other.get_parent() is ItemDropLocation:
		var mid := (anchor + start) * 0.5
		var offset := axis * (STEP * 0.5)
		if _free(other, mid - offset, other) and _free(drop, mid + offset, other):
			_cells[_cell(anchor)].erase(other)
			other.slide_to(mid - offset)
			_reserve(other)
			return mid + offset
	var closest := anchor + axis * STEP
	if _free(drop, closest):
		return closest
	# Search outwards for packed inventory spills and corners. Never cross a wall.
	for ring in range(MAX_RINGS + 1):
		var samples := 8 * maxi(1, ring)
		# A third/fourth item fits between a split pair and stays within pickup reach.
		var radius := STEP * ring if ring > 0 else STEP * 0.9
		for i in samples:
			var direction := Vector2.from_angle(TAU * i / samples)
			var candidate := start + direction * radius
			if _free(drop, candidate):
				return candidate
	# A sealed space may have no legal spot. Keep the payload accessible.
	return start
