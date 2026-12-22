extends Node2D
## Visual-only motion, facing local +X. Time is relative to one attack.
## The caller owns the hit decision, so neither the trail nor the hold deals damage.

const REST := Vector3(15.1, 3.4, -71.0)
const DRAW_BACK := Vector3(9.4, 10.5, -30.0)
const CYAN := Color("#4ceeff")
const CORE := Color("#ecffff")
const BLUE := Color("#447dff")
const VIOLET := Color("#9263ff")
const GOLD := Color("#ffbb50")
const HALF_BLADE := 6.5
var sprite_scale := 0.34

@export_range(0.0, 0.08, 0.001, "suffix:s") var hit_stop := 0.033
@export_range(0.015, 0.15, 0.001, "suffix:s") var trail_life := 0.078
@export var show_trail := true

var texture: Texture2D
var contact := 0.12
var tip_distance := 25.0
var elapsed := 0.0
var confirmed := false
var clock := 0.0


func sample_attack(time: float, landed: bool, idle_time: float) -> void:
	elapsed = time
	confirmed = landed and elapsed >= contact
	clock = idle_time
	queue_redraw()


func pose_at(time: float) -> Vector3:
	var bob := sin(clock * 4.5)
	var rest := REST + Vector3(0.0, bob * 0.55, bob * 2.4)
	var peak := Vector3(tip_distance - HALF_BLADE, 0.0, 0.0)
	var u := maxf(time, 0.0) / contact
	if u < 0.48:
		# A short arc into the windup, followed by a readable held silhouette.
		var f := smoothstep(0.0, 0.48, u)
		return rest.lerp(DRAW_BACK, f) + Vector3(1.5, 2.0, -12.0) * sin(PI * f)
	if u < 0.60:
		return DRAW_BACK
	if u < 1.0:
		# Accelerate through the contact frame. Avoid easing to a halt just before it.
		var f := (u - 0.60) / 0.40
		var p := DRAW_BACK.lerp(peak, f * f)
		# First align the blade. The final part of the thrust runs along the aim axis.
		p.y = lerpf(DRAW_BACK.y, 0.0, smoothstep(0.0, 0.81, f))
		p.z = lerpf(DRAW_BACK.z, peak.z, smoothstep(0.0, 0.72, f))
		return p
	var recovery := time - contact - (hit_stop if confirmed else 0.0)
	if recovery <= 0.0:
		return peak
	# On a miss the blade follows through, then curves back to the guard.
	var end := 0.15
	var f := clampf(recovery / (end - (hit_stop if confirmed else 0.0)), 0.0, 1.0)
	var overshoot := 0.0 if confirmed else 1.3 * sin(PI * minf(f * 4.0, 1.0))
	var result := peak.lerp(rest, smoothstep(0.0, 0.93, f))
	result += Vector3(overshoot + 1.2 * sin(PI * f), -3.0 * sin(PI * f), -12.0 * sin(PI * f * 1.65) * (1.0 - f))
	return result


func _draw() -> void:
	if texture == null:
		return
	var pose := pose_at(elapsed)
	var center := Vector2(pose.x, pose.y)
	var axis := Vector2.from_angle(deg_to_rad(pose.z))
	var hilt := center - axis * (HALF_BLADE - 1.0)
	if show_trail and elapsed > contact * 0.60 and elapsed < contact + trail_life:
		_draw_trail()
	var power := smoothstep(0.0, contact * 0.60, elapsed) * (1.0 - smoothstep(contact, contact + 0.065, elapsed))
	_draw_focus(hilt, power)
	_blade(pose, Color.WHITE)
	_diamond(hilt, 1.15, BLUE)
	_diamond(hilt, 0.65, CORE)
	if confirmed and elapsed < contact + 0.125:
		_draw_impact(Vector2(tip_distance, 0.0), (elapsed - contact) / 0.125)


func _blade(pose: Vector3, tint: Color) -> void:
	# The inventory sprite points diagonally up-right. Its scale stays constant.
	draw_set_transform(Vector2(pose.x, pose.y), deg_to_rad(pose.z + 45.0), Vector2.ONE * sprite_scale)
	draw_texture(texture, -texture.get_size() * 0.5, tint)
	draw_set_transform(Vector2.ZERO)


func _draw_trail() -> void:
	# Sample the outgoing path by time, independent of frame rate.
	# The tail continues to dissolve while the actual blade is stationary.
	var start := maxf(contact * 0.60, elapsed - trail_life)
	var finish := minf(elapsed, contact)
	var fade := 1.0 - smoothstep(contact, contact + trail_life, elapsed)
	for lag in [0.033, 0.017]:
		var past: float = finish - lag
		if past >= contact * 0.60:
			_blade(pose_at(past), Color(CYAN, 0.28 * fade))
	var prev := Vector2.ZERO
	var prev_edge := Vector2.ZERO
	for i in 13:
		var u := float(i) / 12.0
		var pose := pose_at(lerpf(start, finish, u))
		var axis := Vector2.from_angle(deg_to_rad(pose.z))
		var side := axis.orthogonal()
		var pos := Vector2(pose.x, pose.y) + axis * lerpf(-1.8, HALF_BLADE - 0.2, u)
		var edge := pos + side * (sin(PI * u) * 2.65)
		if i > 0:
			var w := sin(PI * (u - 0.04))
			draw_line(prev, pos, Color(VIOLET, 0.34 * fade), 4.5 * w + 0.25)
			draw_line(prev, pos, Color(BLUE, 0.85 * fade), 2.6 * w + 0.20)
			draw_line(prev, pos, Color(CYAN, 0.88 * fade), 1.25 * w + 0.18)
			draw_line(prev, pos, Color(CORE, fade), 0.42 * w + 0.12)
			draw_line(prev_edge, edge, Color(CYAN, 0.65 * fade), 0.35 * w + 0.08)
		prev = pos
		prev_edge = edge
	for i in 6:
		var t := float(i) / 6.0
		var pose := pose_at(lerpf(start, finish, t))
		var dust := Vector2(pose.x, pose.y) + Vector2(1.0 + t, 2.7 if i % 2 else -2.7)
		draw_rect(Rect2(dust, Vector2.ONE * 0.53), Color(CYAN, fade * 0.86))


func _draw_focus(hilt: Vector2, power: float) -> void:
	draw_circle(hilt, 3.5, Color(BLUE, 0.14 + power * 0.13))
	draw_circle(hilt, 2.0, Color(CYAN, 0.15 + power * 0.12))
	for i in 3:
		var angle := clock * 3.5 + TAU * i / 3.0 + power * 1.3
		var radius := 3.0 - 0.65 * power
		draw_arc(hilt, radius, angle, angle + 1.32, 8, Color(CYAN, 0.87), 0.36)
		_diamond(hilt + Vector2.from_angle(angle) * (radius + 1.65), 0.38, CYAN)


func _draw_impact(point: Vector2, age: float) -> void:
	if age > 0.94:
		return
	var out := 1.0 - age
	var burst := 1.0 - out * out
	var r := 2.0 + 7.0 * burst
	draw_circle(point, r, Color(GOLD, 0.17 * out))
	for i in 10:
		var angle := TAU * i / 10.0 + 0.19
		var direction := Vector2.from_angle(angle)
		var end := point + direction * (r * (1.0 + 0.45 * (i % 3)))
		var begin := point.lerp(end, burst)
		var side := direction.orthogonal() * out * (1.05 if i % 2 == 0 else 0.63)
		draw_colored_polygon(PackedVector2Array([begin + side, end, begin - side]), GOLD if i % 2 else CORE)
		if age > 0.16:
			_diamond(end + direction * 1.6, 0.68 * out, GOLD)
	if age < 0.4:
		_diamond(point, 3.2 * (1.0 - age * 2.5), CORE)


func _diamond(at: Vector2, radius: float, color: Color) -> void:
	if radius < 0.1:
		return
	var x := Vector2.RIGHT * radius
	var y := Vector2.DOWN * radius
	draw_colored_polygon(PackedVector2Array([at - x, at - y, at + x, at + y]), color)
