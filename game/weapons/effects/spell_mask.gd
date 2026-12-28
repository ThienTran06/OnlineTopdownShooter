extends Node2D
## Paint only the visible portion of a spell sprite on both server and replica.
var parts := []


func _ready() -> void:
	clip_children = CanvasItem.CLIP_CHILDREN_ONLY


func _draw() -> void:
	for piece in parts:
		draw_colored_polygon(piece, Color.WHITE)
