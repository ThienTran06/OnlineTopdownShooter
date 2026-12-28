extends Node2D
## World-space history keeps the streamers behind the runner when aiming sideways.
const STEP := 10.0
const LIMIT := 22
var _path := PackedVector2Array()
var _clock := 0.0
var _head := Vector2.ZERO
var _icy := false
var _burning := false
var _wind := false
var _idle := 0.0


func _ready() -> void:
	top_level = true
	global_transform = Transform2D.IDENTITY
	z_index = 5
	hide()
	set_process(false)


func sample(point: Vector2, active: bool, opacity: float, icy := false, burning := false) -> void:
	if not (active or icy or burning or _wind or _icy or _burning):
		if point.distance_squared_to(_head) > 0.25:
			_idle = 0.0
		_head = point
		return
	_burning = burning
	_icy = icy
	_wind = active
	if (not active and not icy) or _head.distance_to(point) > 160.0:
		_path.clear()
	if point.distance_to(_head) > 0.5:
		_idle = 0.0
	_head = point
	if active or icy:
		if _path.is_empty():
			_path.append(point)
		while _path[-1].distance_to(point) >= STEP:
			_path.append(_path[-1].move_toward(point, STEP))
		if _path.size() > LIMIT:
			_path = _path.slice(-LIMIT)
	modulate.a = opacity
	visible = _burning or _path.size() > 1
	set_process(visible)


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	_idle += delta
	if _idle > 0.33:
		_path.clear()
	queue_redraw()


func _draw() -> void:
	if _burning:
		for i in 12:
			var f := fposmod(_clock * 2.7 + i * 0.381, 1)
			var p := _head + Vector2.from_angle(i * 2.4) * 36 + Vector2.UP * floorf(f * 10) * 6
			draw_rect(Rect2(p - Vector2(9, 9), Vector2(18, 24)), Color(1, 0.14, 0.03, 1-f))
			draw_rect(Rect2(p - Vector2(4, 0), Vector2(9, 15)), Color(1, 0.73, 0.12, 1-f))
	if _path.size() < 2:
		return
	var points := _path.duplicate()
	points.append(_head)
	var alpha := 1.0 - smoothstep(0.04, 0.33, _idle)
	for lane: int in [-1, 0, 1]:
		var last := Vector2.ZERO
		for i in range(1, points.size()):
			var t := float(i) / (points.size()-1)
			var tangent := points[i-1].direction_to(points[mini(i+1,points.size()-1)])
			if tangent.is_zero_approx():
				continue
			var phase := 8.0 * t + _clock * 10.0 + lane
			var side := tangent.orthogonal()
			var p := points[i] + side * (lane * (33 + 15*(1-t)) + 9*sin(phase))
			var a := smoothstep(0.0, 0.7, t) * alpha
			if _wind and i > 1:
				draw_line(last, p, Color(0.09, 0.81, 0.84, a * 0.38), 11 * t)
				draw_line(last, p, Color(0.8, 1, 0.96, a), 4 * t)
				if cos(phase) > 0.91:
					draw_line(p + side*12, last + side*12, Color(1,1,0.7,a), 4)
			if _icy and i % 3 == 1:
				var tip := tangent * (8 + t * 11)
				draw_colored_polygon([p-tip, p+side*6, p+tip, p-side*6], Color(0.16, 0.67, 1, a))
				draw_line(p, p+tip, Color(0.85,1,1,a), 4)
			last = p
