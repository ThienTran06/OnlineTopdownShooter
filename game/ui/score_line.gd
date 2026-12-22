@tool
extends Control
## One horizontal baseline per font size. Changing a score never shifts the other columns.
const FONT := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Bold.ttf")
const TEAM_INK := [Color("#60e0ff"), Color("#ff837a")]
const SCORE_INK := Color("#eef7ff")
const SHADOW := Color("#010812d0")
const TEAM_X := 87.0
const SCORE_X := 34.0
var scores := Vector2i.ZERO


func set_points(blue: int, red: int) -> void:
	if scores != Vector2i(blue, red):
		scores = Vector2i(blue, red)
		queue_redraw()


func _draw() -> void:
	var center := (size * 0.5).round()
	# Shear along X only, with the pivot at the centre of each word.
	for team in 2:
		var side := -1.0 if team == 0 else 1.0
		var team_name := "XANH" if team == 0 else "ĐỎ"
		_column(center + Vector2(side * TEAM_X, 0), team_name, 15, TEAM_INK[team])
		var value := str(scores[team]) if scores[team] >= 0 else "–"
		_column(center + Vector2(side * SCORE_X, 0), value, 30, SCORE_INK)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(center + Vector2(-8, 0), Vector2(16, 4)), SHADOW)
	draw_rect(Rect2(center + Vector2(-8, -2), Vector2(16, 4)), SCORE_INK)


func _column(at: Vector2, text: String, points: int, ink: Color) -> void:
	draw_set_transform_matrix(Transform2D(Vector2.RIGHT, Vector2(-0.13, 1.0), at))
	var pos := Vector2(-32, roundf(points * 0.36))
	draw_string(FONT, pos + Vector2(0, 2), text, HORIZONTAL_ALIGNMENT_CENTER, 64, points, SHADOW)
	draw_string(FONT, pos, text, HORIZONTAL_ALIGNMENT_CENTER, 64, points, ink)
