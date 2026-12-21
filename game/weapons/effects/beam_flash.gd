class_name BeamFlash
extends Node2D

var endpoint: Vector2
var _style: BeamDefinition


func show_between(start: Vector2, end: Vector2, style: BeamDefinition) -> void:
	global_position = start
	endpoint = end
	_style = style
	z_index = 3
	queue_redraw()

	var fade := create_tween()
	fade.tween_interval(style.duration * 0.2)
	fade.tween_property(self, "modulate:a", 0.0, style.duration * 0.8)
	fade.tween_callback(queue_free)


func _draw() -> void:
	if _style == null:
		return
	var end := to_local(endpoint)
	draw_line(Vector2.ZERO, end, Color(_style.edge_color, 0.25), _style.width * 1.55)
	draw_line(Vector2.ZERO, end, _style.edge_color, _style.width)
	draw_line(Vector2.ZERO, end, _style.body_color, _style.width * 0.68)
	draw_line(Vector2.ZERO, end, _style.core_color, _style.width * 0.28)
