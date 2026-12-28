extends RefCounted
## Godot 4.7.2 WebGL updates the Polygon2D index buffer on resize even when
## the vertices are unchanged (godotengine/godot#124726). Keep the scene's
## original points, draw order, transform and tint, using a 2D draw command.
static func prepare(shape: Polygon2D) -> void:
	if not OS.has_feature("web") or shape.polygon.is_empty():
		return
	var points := shape.polygon
	shape.polygon = PackedVector2Array()
	shape.draw.connect(func(): shape.draw_colored_polygon(points, shape.color))
	shape.queue_redraw()
