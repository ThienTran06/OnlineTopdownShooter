extends Control

const Glyph := preload("res://game/ui/kill_glyph.gd")
const BOLD := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Bold.ttf")
const COLORS := [Color("#74e2ff"), Color("#ff9086")]
const GOLD := Color("#ffde89")
const INK := Color("#081623e0")
const PALE := Color("#e7eff7")

var entries: Array[Dictionary] = []
var last_id := -1
var _latest := Vector2i.ZERO
var scored := false
var award := ""
var caption := ""
var age := 3.0
const Medal := preload("res://game/ui/kill_medal.gd")
var medal := Medal.new()
var pending := Vector2i.ZERO
var history := PackedStringArray()
var reduce_motion := false:
	set(value):
		reduce_motion = value
		medal.reduce_motion = value
var _cue: AudioStreamPlayer


var feed_alpha := 1.0
var feed_bg := 1.0
var award_alpha := 1.0
var award_bg := 1.0


func configure_alpha(layer: CanvasLayer) -> void:
	feed_alpha = layer._foreground("notifications")
	feed_bg = layer._background("notifications")
	award_alpha = layer._foreground("achievements")
	award_bg = layer._background("achievements")
	medal.modulate.a = award_alpha
	queue_redraw()


func _ready() -> void:
	medal.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(medal)
	medal.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	medal.hide()
	medal.locked.connect(_on_medal_locked)
	# Đã bỏ tiếng ting synth mặc định khi hiện huy hiệu kill (chỉ phát từ Double Kill trở lên).


func _on_medal_locked(level: int) -> void:
	OutpostAudio.play_kill_medal(self, level)


func _ring(_level: int) -> void:
	pass


func _achievement(subject: Array, title: String, tier: int, streak := false) -> void:
	# Keep the latest milestone of each kind when one player chains kills quickly.
	for i in range(entries.size()-1,-1,-1):
		var old := entries[i]
		if old.tier and old.fields[0] == subject and old.get("streak",false) == streak:
			entries.remove_at(i)
	_line([subject,[title,GOLD]],Color("#ff4450"),Glyph.Kind.NONE,4,tier)
	if not entries.is_empty(): entries[0].streak = streak


func _remember(text: String) -> void:
	history.insert(0,text)
	if history.size() > 6:
		history.resize(6)


func _line(fields: Array, accent: Color, icon := Glyph.Kind.NONE, priority := 1, tier := 0) -> void:
	if priority == 2 or (priority == 3 and icon == Glyph.Kind.NONE):
		_remember("  ·  ".join(fields.map(func(f): return f[0])))
	if entries.size() >= 3:
		var oldest := entries.size() - 1
		for i in range(oldest, -1, -1):
			if entries[i].age > 3.3 or entries[i].priority < entries[oldest].priority:
				oldest = i
		if entries[oldest].priority > priority and entries[oldest].age < 2.0:
			return
		entries.remove_at(oldest)
	# Feed text is fixed for the lifetime of a row. Measure it once, even
	# when a neighbouring achievement keeps animating.
	var widths := PackedFloat32Array()
	var total := 57.0 if icon else 16.0
	if not tier:
		for part in fields:
			var span := BOLD.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			if icon:
				span = minf(139.0, span)
			widths.append(span)
			total += span + 9
	entries.push_front({"id":last_id,"fields": fields, "accent": accent, "icon": icon, "age": 0.0,
			"priority": priority, "tier": tier, "widths": widths, "total": total})
	queue_redraw()


func _celebrate(title: String, detail: String, goal := false) -> void:
	if replaying: return
	if age < 1.5 and scored and title != award:
		return
	if medal.visible:
		pending = _latest
		medal.hide()
	age = 0.0
	scored = goal
	award = title
	caption = detail


var recent: Array[Dictionary] = []
var replaying := false

func retranslate() -> void:
	var ages := {}
	for entry in entries: ages[entry.id] = entry.age
	history.clear()
	entries.clear()
	last_id = -1
	replaying = true
	for event in recent: report(event)
	replaying = false
	for entry in entries: entry.age = ages.get(entry.id, 10.0)
	age = 3.0
	queue_redraw()

func report(event: Dictionary) -> void:
	if event.id <= last_id:
		return
	last_id = event.id
	if not replaying:
		recent.append(event.duplicate())
		if recent.size() > 64: recent.pop_front()
	var ink: Color = GOLD if event.team < 0 else COLORS[event.team]
	var who := (ArenaText.t("Bạn") if event.get("is_solo_self",false) else String(event.actor)).left(17)
	var subject := [who, ink]
	var team_name := ArenaText.t("xanh") if event.team == 0 else ArenaText.t("đỏ")
	var other := ArenaText.t("đỏ") if event.team == 0 else ArenaText.t("xanh")
	var run := int(event.get("streak", 0))
	match event.kind:
		&"kill":
			if not replaying and event.get("local_victim", false):
				pending = Vector2i.ZERO
				medal.hide()
			var item: ItemDefinition = event.item
			var victim := (ArenaText.t("Bạn") if event.get("solo_victim",false) else String(event.victim)).left(17)
			var target := [victim, COLORS[event.target_team]]
			if event.get("source_boss", false):
				_line([["Gorilla", GOLD], target], GOLD, Glyph.Kind.MINIGUN)
				return
			if event.self or who.is_empty():
				_line([[ArenaText.t("Tự hạ") if event.self else ArenaText.t("Đấu trường"), PALE], target], ink, Glyph.classify(item))
				return
			_line([subject, target], ink, Glyph.classify(item), 3 if event.local else 1)
			var kills := int(event.get("total",run))
			if event.get("stopped_carrier", false):
				_line([subject, [ArenaText.t("đã chặn cướp cờ"), GOLD]], GOLD, Glyph.Kind.NONE, 3)
			var stage := [3,4,5,7].find(run)
			if stage >= 0:
				_achievement(subject, (ArenaText.t("%s · %d LIÊN TIẾP") % [Medal.LIFE[run] if run<=5 else "DOMINATING",run]),stage+1,true)
			if kills in [5,10,15,20]:
				var milestone := floori(kills/5.)
				_achievement(subject,ArenaText.t("%s · %d HẠ GỤC") % [Medal.TOTAL[milestone],kills],milestone)
			if not replaying and event.local and run > 0:
				if not replaying: OutpostAudio.play_ui(self, &"kill_confirm", 0.02, -0.5)
				_latest = Vector2i(run,kills)
				if age < 1.5 and scored:
					pending = _latest
				else:
					scored = false
					award = ArenaText.t("HẠ GỤC")
					age = 0
					medal.play(run,kills)
		&"reward":
			_line([subject,[ArenaText.t("nhận thưởng"),PALE],["RANK %d" % event.tier,ItemDrop.COLORS[event.tier-1]]],GOLD,Glyph.Kind.NONE,3)
		&"reward_error":
			_line([[ArenaText.t(event.reason),GOLD]],GOLD,Glyph.Kind.NONE,3)
			if event.get("local", false):
				if not replaying: OutpostAudio.play_ui(self, &"ui_error_deny", 0.0, -1.0)
		&"score":
			if not replaying: OutpostAudio.play_ui(self, &"flag_capture_score", 0.0, -0.5)
			if run >= 2:
				_line([subject, [ArenaText.t("ghi điểm %d lần liên tiếp") % run, GOLD]], GOLD)
			_line([subject, [ArenaText.t("ghi điểm cho đội ") + team_name, PALE]], ink, Glyph.Kind.NONE, 3)
			if event.local:
				_celebrate(ArenaText.t("GHI ĐIỂM  +1"), ArenaText.t("Chuỗi %d lần ghi điểm") % run if run > 1 else ArenaText.t("Đã nộp cờ thành công"), true)
		&"steal", &"recover", &"return", &"drop":
			var verb: String = {&"steal": ArenaText.t("đã lấy cờ ") + other, &"recover": ArenaText.t("đang thu hồi cờ ") + team_name,
				&"return": ArenaText.t("đã trả cờ ") + team_name + ArenaText.t(" về bia"), &"drop": ArenaText.t("làm rơi cờ ") + (ArenaText.t("xanh") if event.get("flag_team") == 0 else ArenaText.t("đỏ"))}[event.kind]
			_line([subject, [verb, PALE]], ink, Glyph.Kind.NONE, 2)
			if event.kind == &"steal":
				if not replaying: OutpostAudio.play_ui(self, &"flag_steal_alert", 0.0, -0.5)
			elif event.kind == &"return":
				if not replaying: OutpostAudio.play_ui(self, &"flag_return_safe", 0.0, -0.5)
			elif event.kind == &"drop":
				if not replaying: OutpostAudio.play_ui(self, &"flag_drop", 0.0, -1.0)
			if event.local and event.kind == &"steal":
				_celebrate(ArenaText.t("ĐÃ LẤY CỜ ") + other.to_upper(), ArenaText.t("Đưa cờ về vòng nộp"))
			elif event.local and event.kind == &"return":
				_celebrate(ArenaText.t("ĐÃ TRẢ CỜ"), ArenaText.t("Cờ nhà đã an toàn"))
		&"loot":
			if not replaying: OutpostAudio.play_ui(self, &"loot_tier_upgrade", 0.0, -0.5)
			_line([[(ArenaText.t("Đội ") + team_name).to_upper(), ink], [ArenaText.t("chỉnh loot") if event.get("manual", false) else ArenaText.t("nâng cấp loot"), PALE], ["TIER %d" % event.tier, ItemDrop.COLORS[event.tier - 1]]], ink, Glyph.Kind.NONE, 2)
		&"time":
			var remaining := ArenaText.t("%d giây") % event.seconds if event.seconds < 60 else ArenaText.t("%d phút") % (event.seconds / 60.0)
			_line([[ArenaText.t("THỜI GIAN"), GOLD], [ArenaText.t("Còn ") + remaining, PALE]], GOLD)
		&"boss_spawn":
			if not replaying: OutpostAudio.play_ui(self, &"boss_spawn_roar", 0.0, -1.5)
			_line([["BOSS", GOLD], [ArenaText.t("Đã xuất hiện ở đảo trung tâm"), PALE]], GOLD, Glyph.Kind.NONE, 2)
		&"boss_down":
			if not replaying: OutpostAudio.play_ui(self, &"boss_death_roar", 0.0, -1.5)
			if who.is_empty():
				_line([["BOSS", GOLD], [ArenaText.t("đã bị hạ gục"), PALE]], GOLD, Glyph.Kind.NONE, 2)
			else:
				_line([subject, [ArenaText.t("đã hạ gục"), PALE], ["BOSS", GOLD]], GOLD, Glyph.Kind.NONE, 2)


func _process(delta: float) -> void:
	if not get_tree().paused and pending.x > 0 and age >= 1.55:
		scored = false
		award = ArenaText.t("HẠ GỤC")
		age = 0
		medal.play(pending.x,pending.y)
		pending = Vector2i.ZERO
	if entries.is_empty() and age > 2.25:
		return
	if get_tree().paused:
		return
	var redraw := age <= 2.2 and not award.is_empty() and award != ArenaText.t("HẠ GỤC")
	age += delta
	for i in range(entries.size() - 1, -1, -1):
		var line := entries[i]
		var lifetime := 5.5 if line.tier else 4.8
		var entering: bool = line.age < 0.19
		line.age += delta
		# Keep the last entrance frame and the entire fade. Achievements
		# have a moving highlight even in the middle of their lifetime.
		if entering or line.tier or line.age >= lifetime - 0.38:
			redraw = true
		if line.age >= lifetime:
			entries.remove_at(i)
	if redraw:
		queue_redraw()


func _draw() -> void:
	var y := 15.0
	for line in entries:
		if feed_alpha <= 0:
			break
		var lifetime := 5.5 if line.tier else 4.8
		var opacity := feed_alpha * smoothstep(0.0, 0.12, line.age) * (1.0 - smoothstep(lifetime-.38, lifetime, line.age))
		var x := 16.0 - (0.0 if reduce_motion else 65.0 * pow(1.0 - minf(line.age / 0.19, 1), 3))
		if line.tier:
			draw_set_transform(Vector2(x,y))
			_draw_achievement(line,opacity)
			draw_set_transform(Vector2.ZERO)
			y += 46
			continue
		var widths: PackedFloat32Array = line.widths
		var total: float = line.total
		draw_set_transform(Vector2(x, y))
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(total,0), Vector2(total,22), Vector2(total-9,31), Vector2(0,31)]), Color(INK, 0.81 * opacity * feed_bg))
		draw_rect(Rect2(0,0,3,31), Color(line.accent,opacity))
		var left := 12.0
		for j in line.fields.size():
			var part: Array = line.fields[j]
			if j == 1 and line.icon:
				draw_set_transform(Vector2(x + left, y + 6).round())
				Glyph.draw(self, line.icon, opacity)
				draw_set_transform(Vector2(x, y))
				left += 41
			draw_string(BOLD, Vector2(left,20), part[0], HORIZONTAL_ALIGNMENT_LEFT, widths[j] + 1, 12, Color(part[1],opacity))
			left += widths[j] + 9
		draw_set_transform(Vector2.ZERO)
		y += 37
	if age <= 2.2 and not award.is_empty() and award != ArenaText.t("HẠ GỤC"):
		_draw_award()


func _draw_award() -> void:
	var alpha := award_alpha * smoothstep(0, 0.10, age) * (1.0 - smoothstep(1.78, 2.2, age))
	var ink := Color(GOLD if award in [ArenaText.t("HẠ GỤC"),ArenaText.t("GHI ĐIỂM  +1")] else COLORS[0], alpha)
	var bg := Color(INK, alpha * 0.87 * award_bg)
	var zoom := 1.0 if reduce_motion else 1.0 - 0.35 * exp(-9.0 * age) * cos(15.0 * age)
	var p := Vector2(roundf(size.x * 0.5), roundf(size.y * 0.645))
	draw_set_transform(p, 0, Vector2.ONE * zoom)
	for dir in [-1,1]:
		for i in 2:
			var origin := Vector2(dir * (29 + i*4), -4 + 8*i)
			draw_line(origin, origin + Vector2(dir * (55 - i * 18), 0), Color(ink, alpha * (0.85 - i * 0.35)), 2.0 - i)
		if age < 0.48 and not reduce_motion:
			for i in 5:
				var ray: Vector2 = Vector2.from_angle((i-2)*0.24) * dir
				draw_line(ray * (26+age*175), ray * (39+age*175), Color(ink, alpha*(1-age/0.48)), 2)
	draw_circle(Vector2.ZERO, 23, bg, true, -1, true)
	draw_circle(Vector2.ZERO, 23, ink, false, 1.3, true)
	if scored:
		var points := PackedVector2Array()
		for i in 10:
			points.append(Vector2.from_angle(-PI/2+i*PI/5)*(15 if i%2==0 else 7))
		draw_colored_polygon(points,ink)
	else:
		draw_line(Vector2(-7,-12),Vector2(-7,13),ink,3)
		draw_colored_polygon(PackedVector2Array([Vector2(-6,-12),Vector2(12,-12),Vector2(7,-5),Vector2(12,1),Vector2(-6,1)]),ink)
	var title := award
	draw_string_outline(BOLD, Vector2(-175,47), title, HORIZONTAL_ALIGNMENT_CENTER, 350, 18, 5, bg)
	draw_string(BOLD, Vector2(-175,47), title, HORIZONTAL_ALIGNMENT_CENTER, 350, 18, Color(Color.WHITE,alpha))
	var half := BOLD.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x*0.5
	draw_line(Vector2(-half,65),Vector2(half,65),bg,21)
	for dir in [-1,1]:
		draw_circle(Vector2(half*dir,65),10.5,bg)
	draw_string(BOLD,Vector2(-175,69),caption,HORIZONTAL_ALIGNMENT_CENTER,350,12,ink)
	draw_set_transform(Vector2.ZERO)


func _draw_achievement(line: Dictionary, opacity: float) -> void:
	var tier: int = line.tier
	var w := 218.0 + tier*12
	var red := Color("#ff5062",opacity)
	var trim := Color(GOLD if tier>=3 else Color("#ffc3bc"),opacity)
	var frame := PackedVector2Array([Vector2.ZERO,Vector2(w-10,0),Vector2(w,10),Vector2(w,40),Vector2(10,40),Vector2(0,30),Vector2.ZERO])
	draw_colored_polygon(frame,Color("#230d1b",opacity*.94*feed_bg))
	draw_polyline(frame,red,2 if tier>=3 else 1,true)
	if tier>=3:
		draw_line(Vector2(1,2),Vector2(w*.58,2),trim,1)
		draw_line(Vector2(w-1,38),Vector2(w*.65,38),trim,1)
	for side: int in [-1,1]:
		for i in mini(2,tier-1):
			var at := Vector2(23+side*6,18+i*5)
			draw_colored_polygon([at,at+Vector2(side*(13-i*2),-6),at+Vector2(side*7,2),at+Vector2(0,5)],trim if i else red)
	if tier==4:
		draw_colored_polygon([Vector2(14,5),Vector2(20,8),Vector2(23,3),Vector2(26,8),Vector2(32,5),Vector2(29,11),Vector2(17,11)],trim)
	draw_circle(Vector2(23,20),11,Color(INK,opacity))
	draw_circle(Vector2(23,20),7,trim)
	draw_rect(Rect2(19,24,8,5),trim)
	for x in [20,26]:
		draw_circle(Vector2(x,20),2,Color(INK,opacity))
	for i in tier:
		var px := w-11-i*5
		draw_line(Vector2(px,15),Vector2(px-4,26),trim if tier==4 else red,2.6)
	draw_string(BOLD,Vector2(46,16),line.fields[0][0],HORIZONTAL_ALIGNMENT_LEFT,w-85,12,Color(line.fields[0][1],opacity))
	draw_string(BOLD,Vector2(46,32),line.fields[1][0],HORIZONTAL_ALIGNMENT_LEFT,w-75,11,trim)
	if not reduce_motion:
		var pos := fmod(line.age,1.65)*1.65
		if pos < 1:
			var px := 18+(w-36)*pos
			draw_line(Vector2(px+6,2),Vector2(px-6,38),Color(Color.WHITE,opacity*.19),12)
