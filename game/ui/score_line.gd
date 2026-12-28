@tool
extends Control
## A new capture fills the rightmost remaining socket independently on each team.
const FONT := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Bold.ttf")
const TEAM_INK := [Color("#60e0ff"), Color("#ff837a")]
const SHADOW := Color("#041022ef")
const SLOTS := 5
const STAMP_SECONDS := 0.47
var scores := Vector2i.ZERO
var reduce_motion := false
var _remaining := Vector2.ZERO


var cached := false


func _ready() -> void:
	preload("res://game/ui/web_hud_cache.gd").install(self, paint_score)


func cache_state() -> Variant:
	return scores if _remaining == Vector2.ZERO else null


func set_points(blue: int, red: int) -> void:
	var next := Vector2i(blue, red)
	if scores == next:
		return
	for team in 2:
		if scores[team] != next[team]:
			_remaining[team] = STAMP_SECONDS if next[team] > maxi(0, scores[team]) else 0.0
	scores = next
	queue_redraw()


func _process(delta: float) -> void:
	if _remaining != Vector2.ZERO and not get_tree().paused:
		_remaining = (_remaining - Vector2.ONE * delta).max(Vector2.ZERO)
		queue_redraw()


func _draw() -> void:
	if not cached:
		paint_score(self)


func paint_score(canvas: Control) -> void:
	var center := (size * 0.5).round()
	for team in 2:
		var side := -1 if team == 0 else 1
		var name_at := center + Vector2(side * 115 - 23, 5)
		var title := ArenaText.t("XANH") if team == 0 else ArenaText.t("ĐỎ")
		var ink: Color = TEAM_INK[team]
		canvas.draw_string_outline(FONT, name_at, title, HORIZONTAL_ALIGNMENT_CENTER, 46, 14, 4, SHADOW)
		canvas.draw_string(FONT, name_at, title, HORIZONTAL_ALIGNMENT_CENTER, 46, 14, ink)
		for slot in SLOTS:
			var at := center + Vector2(side * 50 + (2 - slot) * 17, 0)
			var newest := slot == scores[team] - 1
			var phase := 1.0 - _remaining[team] / STAMP_SECONDS if newest else 1.0
			_flag(canvas, at, ink, slot < scores[team], phase)
	var diamond := PackedVector2Array([center + Vector2(-4,0), center + Vector2(0,-6), center + Vector2(4,0), center + Vector2(0,6)])
	canvas.draw_colored_polygon(diamond, SHADOW)
	canvas.draw_line(center + Vector2(0,-4), center + Vector2(0,4), Color("#e0f1ff"), 2)


func _flag(canvas: Control, at: Vector2, ink: Color, filled: bool, phase: float) -> void:
	var lift := 0.0
	var zoom := 1.0
	if phase < 1.0 and not reduce_motion:
		lift = -13.0 * (1.0 - smoothstep(0.0, 0.26, phase))
		zoom += 0.65 * (1.0 - smoothstep(0.0, 0.27, phase)) - 0.18 * sin(PI * smoothstep(0.26, 0.61, phase))
		if phase > 0.26:
			var wave := (phase - 0.26) / 0.74
			canvas.draw_circle(at, 5.0 + 14.0 * wave, Color(ink, 1.0 - wave), false, 1.6, true)
	canvas.draw_set_transform(at + Vector2(0, lift), 0, Vector2.ONE * zoom)
	var pole := Vector2(-5, -8)
	var cloth := PackedVector2Array([pole, Vector2(6,-8), Vector2(3,-3), Vector2(6,1), Vector2(-5,1), pole])
	canvas.draw_line(pole, Vector2(-5,8), SHADOW, 4)
	canvas.draw_colored_polygon(cloth, Color("#0b1b28c5"))
	canvas.draw_polyline(cloth, SHADOW, 3, true)
	var edge := Color(ink.lightened(0.24), 0.58)
	if filled:
		edge = ink.lightened(0.85 * (1.0 - phase))
		canvas.draw_colored_polygon(cloth, edge)
		canvas.draw_line(pole, Vector2(5,-8), edge.lightened(0.35), 1)
	canvas.draw_polyline(cloth, edge, 1.3, true)
	canvas.draw_line(pole, Vector2(-5,8), edge, 2)
	canvas.draw_set_transform(Vector2.ZERO)
