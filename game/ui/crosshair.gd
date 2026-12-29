class_name Crosshair
extends Control
## Tâm ngắm vector tùy biến cho gameplay và khung xem trước trong Cài đặt.

const STYLES := [
	"Chữ thập cổ điển",
	"Chữ thập + Chấm",
	"Vòng tròn + Chấm",
	"Tâm chiến thuật",
	"Chấm gọn",
	"Dấu X",
	"ETG Ô ngắm",
	"ETG Vòng ngắm",
	"ETG Dấu cộng",
	"ETG Chấm",
	"ETG Vòng tám cạnh",
	"ETG Đạn",
]

# Enter the Gungeon's own 13 px aiming reticles, selectable after the drawn styles.
const ETG_BASE := 6
const ETG_RETICLES := [
	preload("res://assets/Chosen assets from raw assets and gen assets/UI/ETG/reticle_box_001.png"),
	preload("res://assets/Chosen assets from raw assets and gen assets/UI/ETG/reticle_crosshair_002.png"),
	preload("res://assets/Chosen assets from raw assets and gen assets/UI/ETG/reticle_plus_001.png"),
	preload("res://assets/Chosen assets from raw assets and gen assets/UI/ETG/reticle_dot_001.png"),
	preload("res://assets/Chosen assets from raw assets and gen assets/UI/ETG/reticle_hole_001.png"),
	preload("res://assets/Chosen assets from raw assets and gen assets/UI/ETG/reticle_bullet_001.png"),
]

const COLORS: Array[Dictionary] = [
	{"name": "Cyan", "hex": "#54dcff"},
	{"name": "Xanh lá", "hex": "#5cff7a"},
	{"name": "Vàng kim", "hex": "#ffd84d"},
	{"name": "Trắng", "hex": "#f4fbff"},
	{"name": "Đỏ san hô", "hex": "#ff5a5f"},
	{"name": "Hồng neon", "hex": "#ff66d9"},
	{"name": "Cam sáng", "hex": "#ff9b3d"},
	{"name": "Xanh băng", "hex": "#a6f6ff"},
]

const OUTLINE_COLOR := Color("#06101ad8")
const DEFAULTS := {
	"style": 0,
	"color": "#54dcff",
	"scale": 1.0,
	"thickness": 2.0,
	"outline": true,
	"dynamic": true,
}

var style := 0
var color_hex := "#54dcff"
var scale_factor := 1.0
var thickness := 2.0
var outline := true
var dynamic_spread := true
var reduce_motion := false
var preview_mode := false
var active := false

var _cursor_pos := Vector2.ZERO
var _spread_px := 0.0
var _target_spread_px := 0.0


static func sanitize(raw: Variant) -> Dictionary:
	var out := DEFAULTS.duplicate()
	if raw is Dictionary:
		out.style = clampi(int(raw.get("style", DEFAULTS.style)), 0, STYLES.size() - 1)
		var hex := str(raw.get("color", DEFAULTS.color))
		out.color = hex if Color.html_is_valid(hex) else DEFAULTS.color
		out.scale = clampf(float(raw.get("scale", DEFAULTS.scale)), 0.5, 2.0)
		out.thickness = clampf(float(raw.get("thickness", DEFAULTS.thickness)), 1.0, 4.0)
		out.outline = bool(raw.get("outline", DEFAULTS.outline))
		out.dynamic = bool(raw.get("dynamic", DEFAULTS.dynamic))
	return out


static func draw_reticle(canvas: CanvasItem, center: Vector2, cfg: Dictionary, spread_px := 0.0) -> void:
	var st := clampi(int(cfg.get("style", 0)), 0, STYLES.size() - 1)
	var col := Color.from_string(str(cfg.get("color", "#54dcff")), Color("#54dcff"))
	var s := clampf(float(cfg.get("scale", 1.0)), 0.5, 2.0)
	var w := clampf(float(cfg.get("thickness", 2.0)), 1.0, 4.0)
	var use_outline := bool(cfg.get("outline", true))
	var spread := maxf(0.0, spread_px) if bool(cfg.get("dynamic", true)) else 0.0
	var c := center.round() if w <= 2.0 else center

	if st >= ETG_BASE:
		_draw_etg(canvas, center.round(), st - ETG_BASE, col, s, spread)
		return
	match st:
		0:
			_draw_cross(canvas, c, 5.0 * s + spread, 9.0 * s, w, col, use_outline, false)
		1:
			_draw_cross(canvas, c, 5.5 * s + spread, 8.5 * s, w, col, use_outline, true)
		2:
			var radius := 10.5 * s + spread
			if use_outline:
				canvas.draw_arc(c, radius, 0.0, TAU, 36, OUTLINE_COLOR, w + 2.0, true)
			canvas.draw_arc(c, radius, 0.0, TAU, 36, col, w, true)
			_draw_dot(canvas, c, maxf(1.6, 2.0 * s), col, use_outline)
		3:
			var r := 12.0 * s + spread
			var arc_half := 0.36
			for angle in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
				if use_outline:
					canvas.draw_arc(c, r, angle - arc_half, angle + arc_half, 10, OUTLINE_COLOR, w + 2.0, true)
				canvas.draw_arc(c, r, angle - arc_half, angle + arc_half, 10, col, w, true)
			var pip_gap := r + 3.0 * s
			var pip_len := 4.5 * s
			for dir: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				var a := c + dir * pip_gap
				var b := c + dir * (pip_gap + pip_len)
				if use_outline:
					canvas.draw_line(a, b, OUTLINE_COLOR, maxf(1.0, w * 0.75) + 2.0, true)
				canvas.draw_line(a, b, col, maxf(1.0, w * 0.75), true)
			_draw_dot(canvas, c, maxf(1.6, 1.9 * s), col, use_outline)
		4:
			var dot_r := maxf(2.4, 3.0 * s)
			if use_outline:
				canvas.draw_circle(c, dot_r + 1.5, OUTLINE_COLOR, true, -1.0, true)
			canvas.draw_circle(c, dot_r, col, true, -1.0, true)
		5:
			var gap := 5.0 * s + spread
			var seg_len := 8.5 * s
			for dir: Vector2 in [
				Vector2(1, 1).normalized(),
				Vector2(-1, 1).normalized(),
				Vector2(1, -1).normalized(),
				Vector2(-1, -1).normalized(),
			]:
				var a := c + dir * gap
				var b := c + dir * (gap + seg_len)
				if use_outline:
					canvas.draw_line(a, b, OUTLINE_COLOR, w + 2.0, true)
				canvas.draw_line(a, b, col, w, true)


static func _draw_etg(canvas: CanvasItem, c: Vector2, index: int, col: Color, s: float, spread: float) -> void:
	var tex: Texture2D = ETG_RETICLES[index]
	# 2.0 matches the footprint of the drawn styles; the reticle opens up with gun spread.
	var px := (2.0 + spread * 0.05) * s
	var side := Vector2(tex.get_size()) * px
	# White marks with a baked dark outline: the picked colour tints the marks, thickness and
	# outline settings do not apply to the bitmap.
	canvas.draw_texture_rect(tex, Rect2(c - side * 0.5, side), false, col)


static func _draw_cross(canvas: CanvasItem, c: Vector2, gap: float, seg_len: float, w: float, col: Color, use_outline: bool, dot: bool) -> void:
	for dir: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var a := c + dir * gap
		var b := c + dir * (gap + seg_len)
		if use_outline:
			canvas.draw_line(a, b, OUTLINE_COLOR, w + 2.0, false)
		canvas.draw_line(a, b, col, w, false)
	if dot:
		_draw_dot(canvas, c, maxf(1.6, w * 0.95), col, use_outline)


static func _draw_dot(canvas: CanvasItem, c: Vector2, radius: float, col: Color, use_outline: bool) -> void:
	if use_outline:
		canvas.draw_circle(c, radius + 1.25, OUTLINE_COLOR, true, -1.0, true)
	canvas.draw_circle(c, radius, col, true, -1.0, true)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if preview_mode:
		clip_contents = true
		set_process(false)
		show()
	else:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		visible = active
		set_process(active)


func current_config() -> Dictionary:
	return {
		"style": style,
		"color": color_hex,
		"scale": scale_factor,
		"thickness": thickness,
		"outline": outline,
		"dynamic": dynamic_spread,
	}


func apply_config(cfg: Dictionary, quiet := false) -> void:
	var clean := sanitize(cfg)
	style = clean.style
	color_hex = clean.color
	scale_factor = clean.scale
	thickness = clean.thickness
	outline = clean.outline
	dynamic_spread = clean.dynamic
	reduce_motion = quiet
	if not dynamic_spread or reduce_motion:
		_spread_px = 0.0
		_target_spread_px = 0.0
	queue_redraw()


func set_active(enabled: bool) -> void:
	if active == enabled:
		return
	active = enabled
	visible = enabled
	set_process(enabled and not preview_mode)
	if enabled:
		_cursor_pos = get_viewport().get_mouse_position()
		queue_redraw()


func set_gun_spread(spread_deg: float) -> void:
	if dynamic_spread and not reduce_motion:
		_target_spread_px = clampf(spread_deg * 1.15, 0.0, 18.0)
	else:
		_target_spread_px = 0.0


func _process(delta: float) -> void:
	if not active or preview_mode:
		return
	var next_pos := get_viewport().get_mouse_position()
	var next_spread := _target_spread_px if reduce_motion else lerpf(_spread_px, _target_spread_px, clampf(delta * 18.0, 0.0, 1.0))
	if absf(next_spread - _target_spread_px) < 0.05:
		next_spread = _target_spread_px
	if not next_pos.is_equal_approx(_cursor_pos) or not is_equal_approx(next_spread, _spread_px):
		_cursor_pos = next_pos
		_spread_px = next_spread
		queue_redraw()


func _draw() -> void:
	if preview_mode:
		_draw_preview()
		return
	if not active:
		return
	draw_reticle(self, _cursor_pos, current_config(), _spread_px)


func _draw_preview() -> void:
	var half_w := size.x * 0.5
	# Nửa trái: nền cỏ tối. Nửa phải: nền đá basalt Concept C có vòng vàng Boss.
	draw_rect(Rect2(Vector2.ZERO, Vector2(half_w, size.y)), Color("#334322"))
	draw_rect(Rect2(Vector2(half_w, 0.0), Vector2(size.x - half_w, size.y)), Color("#3b434d"))
	for x in range(0, int(half_w), 36):
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), Color(0.08, 0.12, 0.05, 0.30), 1.0)
	for y in range(0, int(size.y), 36):
		draw_line(Vector2(0.0, y), Vector2(half_w, y), Color(0.08, 0.12, 0.05, 0.30), 1.0)
	draw_arc(Vector2(half_w + size.x * 0.25, size.y * 0.5), size.y * 0.65, 0.0, TAU, 48, Color("#f2c44d88"), 4.0, true)
	draw_line(Vector2(half_w, 0.0), Vector2(half_w, size.y), Color("#141920aa"), 2.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color("#365b74"), false, 2.0)
	var cfg := current_config()
	draw_reticle(self, Vector2(half_w * 0.5, size.y * 0.5), cfg, 0.0)
	draw_reticle(self, Vector2(half_w * 1.5, size.y * 0.5), cfg, 0.0)
	var font := MatchHud.HEADING
	if font != null:
		draw_string(font, Vector2(10, 18), ArenaText.t("CỎ"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#cce0b8cc"))
		draw_string(font, Vector2(half_w + 10, 18), ArenaText.t("ĐẢO BOSS"), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#f2c44dcc"))
