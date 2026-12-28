class_name DemoFlag
extends Node2D

enum State { AT_BASE, CARRIED, DROPPED }
const COLORS := [Color("#45bfff"), Color("#ff635d")]

var state := State.AT_BASE:
	set(value):
		if state == value:
			return
		state = value
		_float_time = 0.0
		_update_motion()
var _float_time := 0.0
var reduce_motion := false:
	set(value):
		if reduce_motion != value:
			reduce_motion = value
			_update_motion()
var team: int
var base_point: Vector2
var carrier: DemoPawn


func set_base() -> void:
	_clear_carrier()
	state = State.AT_BASE
	global_position = base_point


func set_dropped(point: Vector2) -> void:
	_clear_carrier()
	state = State.DROPPED
	global_position = point


func give_to(pawn: DemoPawn) -> void:
	state = State.CARRIED
	carrier = pawn
	pawn.carrying_flag = true
	pawn.carrying_own_flag = pawn.team_id == team
	sync_position()


func sync_position() -> void:
	if state == State.CARRIED:
		global_position = carrier.global_position


func _ready() -> void:
	z_index = 10
	_update_motion()


func _update_motion() -> void:
	set_process(state == State.DROPPED and not reduce_motion and DisplayServer.get_name() != "headless")
	queue_redraw()


func _process(delta: float) -> void:
	_float_time = fmod(_float_time + delta, 1.8)
	queue_redraw()


func _clear_carrier() -> void:
	if is_instance_valid(carrier):
		carrier.carrying_flag = false
		carrier.carrying_own_flag = false
	carrier = null


func _draw() -> void:
	if state == State.DROPPED:
		# Never move the interaction point, minimap pin or replicated transform.
		var wave := 0.0 if reduce_motion else sin(_float_time * TAU / 1.8)
		var ink: Color = COLORS[team]
		draw_arc(Vector2(1, 23), 28.0, 0, TAU, 24, Color(ink, 0.46), 5)
		draw_set_transform(Vector2(0, -19.0 - wave * 12.0))
		var rim := PackedVector2Array([Vector2(-6,20),Vector2(-6,-87),Vector2(84,-87),
				Vector2(67,-57),Vector2(83,-34),Vector2(8,-34),Vector2(8,20),Vector2(-6,20)])
		draw_polyline(rim, Color(ink, 0.14 + wave * 0.04), 36)
		draw_polyline(rim, Color(ink, 0.46 + wave * 0.13), 19)
		draw_polyline(rim, ink.lightened(0.55), 8)
	draw_line(Vector2(1, 20), Vector2(1, -85), Color("#0f1820"), 17.0)
	draw_line(Vector2(1, 20), Vector2(1, -85), Color("#d4e5e6"), 7.0)
	var outline := PackedVector2Array([Vector2(-6, -87), Vector2(84, -87), Vector2(67, -57), Vector2(83, -34), Vector2(-6, -34)])
	draw_colored_polygon(outline, Color("#15212b"))
	draw_colored_polygon(PackedVector2Array([Vector2(1, -79), Vector2(72, -79), Vector2(58, -57), Vector2(72, -42), Vector2(1, -42)]), COLORS[team])
	draw_rect(Rect2(13, -71, 12, 21), COLORS[team].lightened(0.6))
