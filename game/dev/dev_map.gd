extends "res://game/ui/hud_minimap.gd"

signal picked(point: Vector2)

var game: DemoMatch

# This overview has its own single drawing pass and no scrolling HUD layers.
func _ready() -> void:
	pass

func setup(world: DemoMatch) -> void:
	game = world
	bind_arena(game.arena)
	custom_minimum_size = Vector2(560, 240)
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	mouse_filter = Control.MOUSE_FILTER_STOP


func _scale_map() -> float:
	return minf(size.x / arena_size.x, size.y / arena_size.y)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var point: Vector2 = (event.position - size * 0.5) / _scale_map() + arena_size * 0.5
		if Rect2(Vector2.ZERO, arena_size).has_point(point):
			picked.emit(_arena.to_global(point))
		accept_event()


func _draw() -> void:
	if not is_instance_valid(game):
		return
	var factor := _scale_map()
	var origin := (size - arena_size * factor) * 0.5
	draw_rect(Rect2(origin, arena_size * factor), GROUND)
	draw_set_transform(origin,0,Vector2.ONE * factor)
	for team in 2:
		draw_colored_polygon(_team_areas[team], TEAM_GROUND[team])
	for polygon in _water:
		draw_colored_polygon(polygon, WATER)
	for rect in _cover:
		draw_primitive(rect, PackedColorArray([COVER]), PackedVector2Array())
	draw_set_transform(origin)
	for team in 2:
		draw_circle(_capture_zones[team] * factor, 6, TEAM_COLORS[team], false, 2, true)
		var flag := game.flags[team]
		var pos := _arena.to_local(flag.global_position) * factor
		draw_line(pos, pos+Vector2(0,-12), TEAM_COLORS[team], 2)
		draw_rect(Rect2(pos+Vector2(0,-12),Vector2(9,6)), TEAM_COLORS[team])
	for node: ItemDrop in get_tree().get_nodes_in_group(ItemDrop.GROUP):
		if node.is_queued_for_deletion() or not game.is_ancestor_of(node):
			continue
		var point := _arena.to_local(node.global_position) * factor
		draw_circle(point, 2.5, ItemDrop.COLORS[node.definition.drop_rank-1])
	for pawn in game.combat.pawns:
		if pawn.alive:
			var point := _arena.to_local(pawn.global_position) * factor
			draw_circle(point, 4, TEAM_COLORS[pawn.team_id])
			if pawn == game.player:
				draw_circle(point, 7, Color.WHITE, false, 2, true)
	if is_instance_valid(game.boss):
		var point := _arena.to_local(game.boss.global_position) * factor
		draw_circle(point, 6, GOLD)
		draw_circle(point, 3, Color.BLACK)
	draw_set_transform(Vector2.ZERO)
