@tool
extends Control

@export_enum("Pistol", "Melee", "Cards", "Grenade", "Flag", "Clock", "Tank", "Crate", "Arrow", "Objective") var icon := 0:
	set(value):
		icon = value
		queue_redraw()
@export var ink := Color("#eff8fc"):
	set(value):
		ink = value
		queue_redraw()


var direction := Vector2.RIGHT:
	set(value):
		if not direction.is_equal_approx(value):
			direction = value
			queue_redraw()


func _draw() -> void:
	var factor := minf(size.x / 30.0, size.y / 24.0)
	if factor <= 0.0:
		return
	draw_set_transform((size - Vector2(30, 24) * factor) / 2.0, 0.0, Vector2.ONE * factor)
	match icon:
		0, 1, 2, 3:
			draw_placeholder(self, icon, Vector2(15, 12), ink)
		9:
			draw_arc(Vector2(15, 12), 9.2, 0, TAU, 32, ink, 2.2, true)
			draw_circle(Vector2(15, 12), 3, ink, true, -1.0, true)
			for dir in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
				draw_line(Vector2(15, 12) + dir * 7, Vector2(15, 12) + dir * 12, ink, 2.0, true)
		4:
			draw_line(Vector2(6, 2), Vector2(6, 22), ink, 2.0, true)
			_fill([Vector2(6, 3), Vector2(15, 3), Vector2(18, 5), Vector2(25, 5),
				Vector2(25, 15), Vector2(17, 15), Vector2(14, 13), Vector2(6, 13)])
		5:
			draw_arc(Vector2(15, 12), 8.5, 0.0, TAU, 28, ink, 1.6, true)
			draw_polyline(PackedVector2Array([Vector2(15, 7), Vector2(15, 12), Vector2(19, 15)]), ink, 1.6, true)
		6:
			draw_rect(Rect2(3, 12, 24, 6), ink)
			draw_rect(Rect2(9, 7, 12, 6), ink)
			draw_line(Vector2(16, 8), Vector2(28, 5), ink, 2.0, true)
		7:
			draw_rect(Rect2(4, 6, 22, 13), ink, false, 1.7)
			draw_line(Vector2(4, 10), Vector2(26, 10), ink, 1.7, true)
			draw_line(Vector2(11, 8), Vector2(11, 13), ink, 1.7, true)
			draw_line(Vector2(19, 8), Vector2(19, 13), ink, 1.7, true)

		8:
			var middle := Vector2(15, 12)
			if direction.is_zero_approx():
				draw_circle(middle, 5, ink, false, 2.0, true)
				draw_circle(middle, 1.8, ink, true, -1.0, true)
				return
			var along := direction.normalized()
			var normal := along.orthogonal()
			draw_line(middle - along * 7, middle + along * 7, ink, 2.0, true)
			draw_polyline(PackedVector2Array([middle + normal * 4, middle + along * 7, middle - normal * 4]), ink, 2.0, true)


func _fill(points: PackedVector2Array) -> void:
	draw_colored_polygon(points, ink)


# One set of hollow silhouettes for both the loadout and the radial selector.
static func draw_placeholder(canvas: CanvasItem, kind: int, center: Vector2, color: Color) -> void:
	var strokes: Array
	match kind:
		0:
			strokes = [[-12,-6,-10,-8,9,-8,11,-6,11,-2,1,-2,-1,3,-5,3,-7,9,-13,9,-10,-2,-12,-2,-12,-6],[-8,-7,-9,-4],[-5,-7,-6,-4],[3,-5,10,-5],[-5,3,-3,-2],[-10,6,-8,6],[7,-8,7,-10]]
		1:
			strokes = [[-5,1,4,-8,12,-10,10,-3,1,5],[-7,-2,4,8],[-5,2,-12,8,-9,11,-2,5],[0,1,8,-6],[-8,5,-5,8]]
		2:
			strokes = [[-6,-7,7,-7,9,-5,9,10,-6,10,-6,-7],[-10,6,-10,-10,4,-10],[1,-4,5,1,1,7,-3,1,1,-4]]
		_:
			strokes = [[-5,-5,3,-5,7,-1,7,5,3,10,-5,10,-9,5,-9,-1,-5,-5],[-4,-5,-4,-9,5,-9,11,-3,11,1],[-8,0,6,0],[-8,5,6,5],[-4,-4,-4,9],[2,-4,2,9]]
	for coords in strokes:
		var line := PackedVector2Array()
		for i in range(0, coords.size(), 2):
			line.append(center + Vector2(coords[i], coords[i + 1]))
		canvas.draw_polyline(line, Color("#03101b9c"), 2.6, true)
		canvas.draw_polyline(line, color.lightened(0.22), 1.35, true)
