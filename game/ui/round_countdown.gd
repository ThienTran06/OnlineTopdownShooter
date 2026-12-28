extends Control
## Always follow the match clock. Only the short "GO" exit is timed locally.
const RULE := "Cướp cờ của kẻ địch và mang về căn cứ để ghi điểm!"
const FONT := MatchHud.HEADING
const INK := Color("#061321")
var number := 0
var phase := 0.0
var quiet := false
var background_alpha := 1.0
var _armed := false
var _exit := 0.0


func update_clock(left: float, counting: bool, playing: bool, presenting: bool, delta: float, reduced: bool) -> void:
	quiet = reduced
	if not presenting or not (counting or playing):
		hide()
		_armed = false
		_exit = 0
		return
	if counting:
		_armed = true
		number = maxi(1, ceili(left))
		phase = clampf(number - left, 0, 1)
	elif _armed:
		_armed = false
		_exit = 0.55
		number = 0
		phase = 0
	elif _exit > 0:
		_exit = maxf(0, _exit - delta)
		phase = 1.0 - _exit / 0.55
	visible = counting or _exit > 0
	if visible:
		queue_redraw()


func _label(value: String, points: int, at: Vector2, ink: Color) -> void:
	var width := FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	at.x -= width * 0.5
	draw_string_outline(FONT, at.round(), value, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 5, Color(INK,ink.a))
	draw_string(FONT, at.round(), value, HORIZONTAL_ALIGNMENT_LEFT, -1, points, ink)


func _draw() -> void:
	var go := number == 0
	var alpha := 1.0 - smoothstep(0.48, 1.0, phase) if go else 1.0
	var hit := 1.0 if quiet else 1.0 - pow(1.0 - minf(1, phase * 5.0), 3)
	var kick := 0.0 if quiet else sin(PI * clampf((phase - 0.11) * 4.5, 0, 1))
	var unit := minf(size.x / 870.0, size.y / 530.0)
	var center := (size * Vector2(0.5, 0.46)).round()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01,0.035,0.065,0.5 * background_alpha * (0.0 if go else 1.0)))
	draw_set_transform(center, 0, Vector2.ONE * unit)
	for team in 2:
		var side := -1.0 if team == 0 else 1.0
		var ink: Color = MatchHud.TEAM_COLORS[team]
		var gap := (168.0 if go else 64.0) + (1 - hit) * 256 + (phase * 85 if go and not quiet else 0.0)
		for i in 3:
			var tip := Vector2(side * (gap + i*19), 0)
			var d := side * 15
			var shape := PackedVector2Array([tip + Vector2(d,-21),tip,tip + Vector2(d,21)])
			draw_polyline(shape,Color(ink,alpha * (0.22 - i*0.05)),12,true)
			draw_polyline(shape,Color(ink,alpha * (1 - i*0.27)),5,true)
			draw_line(tip + Vector2(4*d,i*9-9),tip + Vector2((10-i*2)*d,i*9-9),Color(ink,alpha*(0.7-i*.18)),3)
	if not go:
		draw_set_transform(center, 0, Vector2.ONE)
		_label(ArenaText.t(RULE), maxi(1, roundi(19 * unit)), Vector2(0, 86 * unit), Color.WHITE)
	draw_set_transform(center, 0, Vector2.ONE * unit * (0.88 + hit*0.12 + kick*0.13))
	_label(ArenaText.t("BẮT ĐẦU!") if go else str(number), 46 if go else 104, Vector2(0,16 if go else 37), Color(Color.WHITE,alpha))
