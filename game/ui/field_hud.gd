extends Control

const BOLD := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Bold.ttf")
const FACE := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Medium.ttf")
const COLORS := [Color("#68e1ff"), Color("#ff827d")]
const GOLD := Color("#ffdc83")
const DARK := Color("#071421d8")
const SUB := Color("#cad6e0")
const Style := preload("res://game/ui/hud_style.gd")

var subject: DemoPawn
var buff_top := Vector2.INF
var seconds := -1
var tier := 1
var pulse := 0.0
var level_flash := 0.0
var name_label: Label
var name_opacity := 1.0
var score_opacity := 1.0
var reduce_motion := false
var score_flash := [0.0, 0.0]
var flag_flash := [0.0, 0.0]
var boss_seconds := 0
var boss_hp := -1.0
var boss_max := 1500.0


# The engine keeps each CanvasItem's drawing commands until its own data changes.
var _health_bg := 1.0
var _ammo_bg := 1.0
var _clock_line := Node2D.new()
var _match_line := Node2D.new()
var _health_panel := Node2D.new()
var _ammo_panel := Node2D.new()
var _item_back := Node2D.new()
var _match_key: Array = []
var _health_key: Array = []
var _ammo_key: Array = []
var _label_key: Array = []
var _effects_visible := false


func _ready() -> void:
	for panel in [_clock_line, _match_line, _health_panel, _ammo_panel, _item_back]:
		panel.show_behind_parent = true
		add_child(panel)
	_clock_line.draw.connect(_draw_clock)
	_match_line.draw.connect(_draw_match_strip)
	_health_panel.draw.connect(_draw_health)
	_ammo_panel.draw.connect(_draw_ammo)
	_item_back.draw.connect(_draw_item_back)


func configure_alpha(layer: CanvasLayer) -> void:
	_health_panel.modulate.a = layer._foreground("health")
	_ammo_panel.modulate.a = layer._foreground("ammo")
	_health_bg = layer._background("health")
	_ammo_bg = layer._background("ammo")
	_clock_line.modulate.a = layer._foreground("clock")
	name_opacity = 0.0 if layer._hidden_group("loadout") else layer.opacity_loadout
	score_opacity = 0.0 if layer._hidden_group("score_flags") else layer.opacity_score_flags
	for panel in [_health_panel, _ammo_panel, _clock_line, _match_line, _item_back]:
		panel.queue_redraw()


func update_values(time: float, level: int, pawn: DemoPawn) -> void:
	subject = pawn
	var next := ceili(time)
	if next != seconds:
		seconds = next
		if seconds <= 10:
			pulse = 1.0
	if tier != level:
		tier = level
		level_flash = 1.0
	var clock_key := [size, seconds, tier, score_opacity, boss_seconds, boss_hp, boss_max, reduce_motion]
	if _match_key != clock_key:
		_match_key = clock_key
		_clock_line.queue_redraw()
		_match_line.queue_redraw()
	var hp_key := [size.y, pawn.alive, pawn.health, pawn.max_health, pawn.team_id, pawn.base_team,
		pawn.spawn_protection, pawn.frost.remaining, pawn.frost.factor]
	if _health_key != hp_key:
		_health_key = hp_key
		_health_panel.queue_redraw()
	var gun := pawn.equipped_gun
	var ammo_key := [size, pawn.alive]
	if is_instance_valid(gun):
		ammo_key.append_array([gun.definition, gun.magazine_ammo, gun.reserve_ammo])
	if _ammo_key != ammo_key:
		_ammo_key = ammo_key
		_ammo_panel.queue_redraw()
	var label_key := [size, pawn.alive, name_opacity]
	if name_label != null:
		label_key.append_array([name_label.text, name_label.visible, name_label.get_global_rect()])
	if _label_key != label_key:
		_label_key = label_key
		_item_back.queue_redraw()
	var active := pawn.alive and (pawn.primed != null or not pawn.buff_order.is_empty())
	if active or _effects_visible:
		queue_redraw()
	_effects_visible = active


func _process(delta: float) -> void:
	if score_flash[0] > 0 or score_flash[1] > 0 or flag_flash[0] > 0 or flag_flash[1] > 0:
		_match_line.queue_redraw()
	for team in 2:
		score_flash[team] = move_toward(score_flash[team], 0.0, delta * 2.1)
		flag_flash[team] = move_toward(flag_flash[team], 0.0, delta * 2.8)
	if pulse > 0.0 or level_flash > 0.0:
		pulse = move_toward(pulse, 0, delta * 2.6)
		level_flash = move_toward(level_flash, 0, delta * 1.6)
		_clock_line.queue_redraw()


func _plate(canvas: CanvasItem, at: Vector2, extent: Vector2, accent: Color, bg := DARK) -> void:
	var end := at + extent
	canvas.draw_colored_polygon(PackedVector2Array([at, Vector2(end.x, at.y), end - Vector2(0, 9), end - Vector2(9, 0), Vector2(at.x, end.y)]), bg)
	canvas.draw_rect(Rect2(at, Vector2(3, extent.y)), accent)


func _meter(canvas: CanvasItem, at: Vector2, n: int, w: float, fraction: float, ink: Color) -> void:
	for i in n:
		var p := at + Vector2(i * w, 0)
		var segment := PackedVector2Array([p + Vector2(2, 0), p + Vector2(w, 0), p + Vector2(w - 2, 7), p + Vector2(0, 7)])
		canvas.draw_primitive(segment, PackedColorArray([Color("#7995a654")]), PackedVector2Array())
		var f := clampf(fraction * n - i, 0, 1)
		if f > 0:
			segment[1].x = p.x + 2 + (w - 2) * f
			segment[2].x = p.x + (w - 2) * f
			canvas.draw_primitive(segment, PackedColorArray([ink]), PackedVector2Array())


func _digits(canvas: CanvasItem, at: Vector2, amount: int, maximum: int) -> void:
	canvas.draw_string(BOLD, at, str(amount), HORIZONTAL_ALIGNMENT_LEFT, -1, 25)
	var w := BOLD.get_string_size(str(amount), HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	canvas.draw_string(FACE, at + Vector2(w + 6, -1), "/ %d" % maximum, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, SUB)


func _draw_health() -> void:
	if not is_instance_valid(subject) or not subject.alive:
		return
	var base := Vector2(17, size.y - 75)
	var frac := clampf(subject.health / maxf(subject.max_health, 1.0), 0.0, 1.0)
	var hp_color: Color = hp_tint(frac)
	_plate(_health_panel, base, Vector2(202, 57), hp_color, Color(DARK, DARK.a * _health_bg))
	_health_panel.draw_rect(Rect2(base + Vector2(23, 17), Vector2(7, 22)), hp_color)
	_health_panel.draw_rect(Rect2(base + Vector2(15, 25), Vector2(23, 7)), hp_color)
	_digits(_health_panel, base + Vector2(51, 32), ceili(subject.health), ceili(subject.max_health))
	_meter(_health_panel, base + Vector2(51, 39), 10, 13.5, frac, hp_color)
	var status := ""
	if subject.spawn_protection > 0:
		status = ArenaText.t("BẢO HỘ   %.1f s") % subject.spawn_protection
	elif subject.frost.remaining > 0.0:
		status = ArenaText.t("BĂNG −%d%%   %.1f s") % [roundi(100 * (1.0 - subject.frost.factor)), subject.frost.remaining]
	elif subject.base_team == subject.team_id:
		status = ArenaText.t("KHÁNG SÁT THƯƠNG   20%")
	elif subject.base_team != -1:
		status = ArenaText.t("TỐC CHẠY   −15%")
	if not status.is_empty():
		_health_panel.draw_string_outline(BOLD, base - Vector2(-2, 7), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color("#0b1620"))
		_health_panel.draw_string(BOLD, base - Vector2(-2, 7), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, hp_color)


func _draw_ammo() -> void:
	if not is_instance_valid(subject) or not subject.alive:
		return
	var gun := subject.equipped_gun
	if is_instance_valid(gun):
		var ammo := Vector2(size.x - 174, size.y - 75)
		var color := Style.tint(gun.definition) if gun.magazine_ammo else Color("#ff8074")
		_plate(_ammo_panel, ammo, Vector2(157, 57), color, Color(DARK, DARK.a * _ammo_bg))
		for i in 3:
			var a := ammo + Vector2(15 + 7 * i, 19)
			_ammo_panel.draw_rect(Rect2(a, Vector2(4, 13)), color)
			_ammo_panel.draw_line(a + Vector2(2, 0), a + Vector2(2,-3), color, 2)
			_ammo_panel.draw_rect(Rect2(a + Vector2(0, 15), Vector2(4, 2)), color)
		_digits(_ammo_panel, ammo + Vector2(44, 32), gun.magazine_ammo, gun.reserve_ammo)
		_meter(_ammo_panel, ammo + Vector2(44, 39), 16, 6.0, float(gun.magazine_ammo) / maxi(1, gun.definition.magazine_size), color)


func _draw_item_back() -> void:
	if not is_instance_valid(subject) or not subject.alive:
		return
	var x := roundf(size.x * 0.5)
	if name_label != null and name_label.visible and not name_label.text.is_empty():
		var label_width := name_label.get_theme_font(&"font").get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, name_label.get_theme_font_size(&"font_size")).x
		var dx := minf(label_width / 2 + 16, 177)
		var y := name_label.get_global_rect().position.y - 1
		_item_back.draw_colored_polygon(PackedVector2Array([Vector2(x-dx+5,y), Vector2(x+dx+6,y), Vector2(x+dx,y+16), Vector2(x+dx-7,y+22), Vector2(x-dx,y+22)]), Color(DARK, DARK.a * name_opacity))


func _draw() -> void:
	if not is_instance_valid(subject) or not subject.alive:
		return
	_draw_buffs()
	if subject.primed:
		var p := subject.get_global_transform_with_canvas().origin - Vector2(0, 104)
		if p.y < 142:
			p = subject.get_global_transform_with_canvas().origin + Vector2(138, 0)
		p = p.clamp(Vector2(76, 30), size - Vector2(76, 30))
		var fuse := subject.primed.fuse - subject.prime_time
		var ink := Color("#ff8479") if fuse <= 1 else GOLD
		_plate(self, p - Vector2(68, 16), Vector2(136, 32), ink)
		_meter(self, p - Vector2(56, 4), 9, 7.5, clampf(subject.prime_time / subject.primed.fuse, 0.0, 1.0), ink)
		draw_string(BOLD, p + Vector2(15, 5), "%.1f s" % (ceilf(fuse * 10) / 10.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)


func _draw_buffs() -> void:
	if subject.buff_order.is_empty() or not subject.alive:
		return
	var times := Vector3(subject.heal_left, subject.cloak_left, subject.haste_left)
	var inks := [Color("#66f3a2"), Color("#c3a5ff"), Color("#68eaff")]
	var names := [ArenaText.t("Hồi phục"), ArenaText.t("Tàng hình"), ArenaText.t("Tốc hành")]
	if not buff_top.is_finite():
		return
	var at := (get_global_transform_with_canvas().affine_inverse() * buff_top - Vector2(89, 0)).round()
	for id in subject.buff_order:
		var ink: Color = inks[id]
		_plate(self, at, Vector2(178, 22), ink)
		var c := at + Vector2(13, 11)
		if id == 0:
			draw_line(c - Vector2(5,0), c + Vector2(5,0), ink, 3)
			draw_line(c - Vector2(0,5), c + Vector2(0,5), ink, 3)
		elif id == 1:
			draw_arc(c, 4, 0, TAU, 10, ink, 1.5)
			draw_line(c-Vector2(5,-5),c+Vector2(5,-5),ink,2)
		else:
			for i in [-3, 2]:
				var v := c + Vector2(i, 0)
				draw_polyline([v-Vector2(2,4),v+Vector2(2,0),v+Vector2(-2,4)], ink, 2)
		draw_string(BOLD, at + Vector2(24, 15), names[id], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ink)
		_meter(self, at + Vector2(83, 7), 8, 7, times[id] / subject.buff_lengths[id], ink)
		draw_string(BOLD, at + Vector2(142, 15), "%.1fs" % times[id], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)
		at.y += 24


static func hp_tint(fraction: float) -> Color:
	if fraction > 0.5:
		return Color("#79efae")
	return Color("#ffb05d") if fraction >= 0.20 else Color("#ff535f")


# Keep the arena visible through all three rows. Only glyphs have a dark edge.
func _caption(text: String, baseline: int, points: int, ink: Color, width: int) -> void:
	var at := Vector2(-width * 0.5, baseline)
	_clock_line.draw_string_outline(BOLD, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, points, 3, Color("#041022ef"))
	_clock_line.draw_string(BOLD, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, points, ink)


func _draw_match_strip() -> void:
	if not is_instance_valid(subject):
		return
	var x := roundf(size.x * 0.5)
	_match_line.draw_set_transform(Vector2(x, 0))
	for team in 2:
		var side := -1.0 if team == 0 else 1.0
		var ink: Color = COLORS[team]
		var flash: float = score_flash[team]
		_match_line.draw_line(Vector2(0, 43), Vector2(side * 132, 43), Color(ink, (0.66 + 0.34 * flash) * score_opacity), 2)
		for i in 8:
			var near := side * (143 + i * 5.0)
			_match_line.draw_line(Vector2(near, 24), Vector2(near + side * 5, 24), Color(ink, (1.0 - 0.12 * i) * score_opacity), 3)
		if flash > 0 and not reduce_motion:
			var head := (1.0 - flash) * 236
			for j in 12:
				var at := head - j * 6.0
				if at > 1 and at < 132:
					_match_line.draw_line(Vector2(at * side, 42), Vector2((at + 4) * side, 9), Color(ink.lightened(0.4), (1.0 - j / 12.0) * 0.62 * score_opacity), 6)
		if flag_flash[team] > 0.0:
			_match_line.draw_line(Vector2(4 * side, 73), Vector2(123 * side, 73), Color(ink, flag_flash[team] * score_opacity), 2)
	_match_line.draw_set_transform(Vector2.ZERO)


func _draw_clock() -> void:
	if not is_instance_valid(subject):
		return
	var x := roundf(size.x * 0.5)
	_clock_line.draw_set_transform(Vector2(x, 0))
	_clock_line.draw_line(Vector2(0, 80), Vector2(0, 94), Color("#021121ba"), 4)
	_clock_line.draw_line(Vector2(0, 80), Vector2(0, 94), Color("#b6d6e8c0"), 1.5)
	var alert := seconds >= 0 and seconds <= 10
	var blink := 0.0 if reduce_motion else pulse
	_clock_line.draw_set_transform(Vector2(x - 42, 86), 0, Vector2.ONE * (1.0 + 0.15 * blink))
	_caption(MatchHud.format_seconds(seconds), 5, 14, COLORS[1] if alert else Color("#f3f8ff"), 80)
	var rank: Color = ItemDrop.COLORS[tier - 1]
	var jump := 0.0 if reduce_motion else sin(level_flash * PI) * 2.0
	_clock_line.draw_set_transform(Vector2(x + 42, 86 - jump))
	_caption("LOOT  %d" % tier, 5, 13, rank.lightened(level_flash * 0.60), 82)
	_clock_line.draw_set_transform(Vector2(x, 0))
	if boss_hp >= 0.0:
		_caption("GORILLA     %d / %d" % [ceili(boss_hp), int(boss_max)], 116, 12, GOLD, 236)
		_clock_line.draw_rect(Rect2(-115, 120, 230, 6), Color("#071421a0"))
		_clock_line.draw_rect(Rect2(-114, 121, 228 * boss_hp / maxf(boss_max, 1), 4), GOLD)
	elif boss_seconds > 0:
		_caption("GORILLA   " + MatchHud.format_seconds(boss_seconds), 114, 11, GOLD, 138)
	_clock_line.draw_set_transform(Vector2.ZERO)
