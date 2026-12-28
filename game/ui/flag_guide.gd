extends Control
## Screen-space guidance. Both shadows and chevrons move independently of the pawn.
const Keys := preload("res://game/ui/bindings.gd")
const FONT := MatchHud.HEADING
const INK := Color("#06131f")
var background_alpha := 1.0
var at_zone := false
var destination := Vector2.ZERO
var direction := Vector2.ZERO
var ink := Color.WHITE
var progress := 0.0
var _phase := 0.0
var _center := Vector2.ZERO
var _panel := Vector2.ZERO
var _flag: DemoFlag
var _radius := 50.0
var _quiet := false


func update_guide(pawn: DemoPawn, flag: DemoFlag, capture: Vector2, in_zone: bool,
		fraction: float, delta: float, reduced: bool, enabled: bool) -> void:
	visible = enabled and pawn.alive and flag != null
	at_zone = visible and flag.team != pawn.team_id and in_zone
	if not visible:
		_flag = null
		return
	_phase = 0.0 if flag != _flag else fmod(_phase + delta, 5.0)
	_flag = flag
	_quiet = reduced
	ink = MatchHud.TEAM_COLORS[pawn.team_id]
	destination = flag.base_point if flag.team == pawn.team_id else capture
	var view := pawn.get_canvas_transform()
	_center = view * pawn.global_position
	_radius = maxf(42, 13.0 * pawn.visual.global_scale.x * view.x.length() + 15)
	direction = _center.direction_to(view * destination)
	progress = clampf(fraction, 0, 1)
	queue_redraw()


## The capture panel, status bars and spell hints use a single stack, including
## at the camera's lower limit where the stack must move to the side.
func layout_stack(pawn: DemoPawn, hint: bool) -> Vector2:
	var p := pawn.get_global_transform_with_canvas().origin
	var clearance := maxf(46, 17.0 * pawn.visual.get_global_transform_with_canvas().x.length() + 10)
	var height := (42 if at_zone else 0) + 24 * pawn.buff_order.size() + (34 if hint else 0)
	var top := p + Vector2(0, clearance)
	if top.y + height > size.y - 125:
		top = p + Vector2((clearance + 114) * (1 if p.x < size.x * 0.5 else -1), -height * 0.5)
	top = top.clamp(Vector2(106, 6), (size - Vector2(106, height + 6)).max(Vector2(106,6))).round()
	_panel = top
	return top + Vector2(0, 42 if at_zone else 0)


func _draw() -> void:
	if at_zone:
		var left := _panel - Vector2(100, 0)
		var label := ArenaText.t("Giữ %s  ·  Nộp cờ %.1f s") % [Keys.label("interact"), (1-progress)*DemoMatch.CAPTURE_SECONDS]
		var pt := 13 if FONT.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x < 190 else 11
		draw_rect(Rect2(left, Vector2(200,36)), Color(INK, 0.86 * background_alpha))
		draw_rect(Rect2(left + Vector2(6,27), Vector2(188,4)), Color(ink,0.3))
		draw_rect(Rect2(left + Vector2(6,27), Vector2(188*progress,4)), ink)
		draw_string_outline(FONT,left+Vector2(0,19),label,HORIZONTAL_ALIGNMENT_CENTER,200,pt,3,INK)
		draw_string(FONT,left+Vector2(0,19),label,HORIZONTAL_ALIGNMENT_CENTER,200,pt,Color.WHITE)
		return
	if direction.is_zero_approx():
		return
	var push := 0.0
	if not _quiet and _phase < 0.82:
		push = 9.0 * pow(sin(TAU * _phase / 0.82), 2)
	var tip := (_center + direction * (_radius + push)).clamp(Vector2(16,16), size - Vector2(16,16))
	draw_set_transform(tip.round(), direction.angle())
	var head := PackedVector2Array([Vector2(-7,-10),Vector2(10,0),Vector2(-7,10),Vector2(-3,0),Vector2(-7,-10)])
	draw_polyline(head, INK, 4, true)
	draw_colored_polygon(head.slice(0,4), ink)
	draw_polyline(PackedVector2Array([Vector2(-13,-7), Vector2(-10,0), Vector2(-13,7)]), ink, 2.5, true)
