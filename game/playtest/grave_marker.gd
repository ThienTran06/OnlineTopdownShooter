extends Node2D

const FONT := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Bold.ttf")
var pawn: DemoPawn
var life: int
var label: String


func place(victim: DemoPawn, offset: Vector2) -> void:
	pawn = victim
	life = pawn.life_serial
	label = pawn.callsign
	z_index = -14
	global_position = pawn.global_position
	modulate = Color("#d7e3e300")
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "global_position", global_position + offset, 0.21)
	tween.tween_property(self, "modulate:a", 0.58, 0.17)
	queue_redraw()


func _process(_delta: float) -> void:
	if not is_instance_valid(pawn) or pawn.alive or pawn.life_serial != life:
		queue_free()


func _draw() -> void:
	draw_rect(Rect2(-22, -26, 44, 42), Color.WHITE)
	draw_rect(Rect2(-16, -32, 32, 8), Color.WHITE)
	draw_rect(Rect2(-30, 16, 60, 9), Color.WHITE)
	var ink := Color("#23303f")
	draw_rect(Rect2(-3, -22, 6, 30), ink)
	draw_rect(Rect2(-12, -14, 24, 6), ink)
	draw_string(FONT, Vector2(-155, 59), label, HORIZONTAL_ALIGNMENT_CENTER, 310, 28)
