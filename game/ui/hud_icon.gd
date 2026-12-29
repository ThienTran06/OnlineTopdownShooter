@tool
extends Control

const SlotArt := preload("res://game/ui/empty_slot_art.gd")
const ETG_RETICLE := preload("res://assets/Chosen assets from raw assets and gen assets/UI/ETG/reticle_crosshair_002.png")
const ETG_CHEST := preload("res://assets/Chosen assets from raw assets and gen assets/UI/ETG/chest_brown.png")
const EDGE := Color("#041022ef")
const RIFLE := 10

@export_enum("Pistol", "Melee", "Cards", "Grenade", "Flag", "Clock", "Tank", "Crate", "Arrow", "Objective", "Rifle") var icon := 0:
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


var cached := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func cache_state() -> int:
	return icon


func paint_empty(canvas: Control) -> void:
	SlotArt.draw_on(canvas, icon, size * 0.5, minf(size.x / 36.0, size.y / 32.0))


func _draw() -> void:
	if icon in [0, 1, 2, 3, RIFLE]:
		if not cached:
			paint_empty(self)
		return
	var factor := minf(size.x / 30.0, size.y / 24.0)
	if factor <= 0.0:
		return
	draw_set_transform((size - Vector2(30, 24) * factor) / 2.0, 0.0, Vector2.ONE * factor)
	match icon:
		9:
			draw_texture_rect(ETG_RETICLE, Rect2(3, 0, 24, 24), false, ink)
		4:
			var flag := PackedVector2Array([Vector2(6, 3), Vector2(15, 3), Vector2(18, 5), Vector2(25, 5),
				Vector2(25, 15), Vector2(17, 15), Vector2(14, 13), Vector2(6, 13), Vector2(6, 3)])
			draw_polyline(flag, EDGE, 4.0, true)
			draw_line(Vector2(6, 1), Vector2(6, 24), EDGE, 6.0, true)
			draw_colored_polygon(flag, ink)
			draw_line(Vector2(6, 2), Vector2(6, 22), ink, 2.5, true)
		5:
			draw_arc(Vector2(15, 12), 8.5, 0.0, TAU, 28, ink, 1.6, true)
			draw_polyline(PackedVector2Array([Vector2(15, 7), Vector2(15, 12), Vector2(19, 15)]), ink, 1.6, true)
		6:
			draw_rect(Rect2(3, 12, 24, 6), ink)
			draw_rect(Rect2(9, 7, 12, 6), ink)
			draw_line(Vector2(16, 8), Vector2(28, 5), ink, 2.0, true)
		7:
			draw_texture_rect(ETG_CHEST, Rect2(2.5, 2.0, 25.0, 20.0), false)
		8:
			var middle := Vector2(15, 12)
			if direction.is_zero_approx():
				draw_circle(middle, 7, EDGE, true, -1.0, true)
				draw_circle(middle, 5, ink, false, 2.0, true)
				draw_circle(middle, 1.8, ink, true, -1.0, true)
				return
			var along := direction.normalized()
			var normal := along.orthogonal()
			var tip := middle + along * 8
			var chevron := PackedVector2Array([middle + normal * 5, tip, middle - normal * 5])
			for outline in [true, false]:
				var color := EDGE if outline else ink
				var width := 6.0 if outline else 2.5
				draw_line(middle - along * 8, tip, color, width, true)
				draw_polyline(chevron, color, width, true)
