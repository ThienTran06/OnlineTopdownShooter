extends Control

const Style := preload("res://game/ui/hud_style.gd")
const BOLD := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Bold.ttf")
const COLORS := [Color("#74e2ff"), Color("#ff9086")]
const GOLD := Color("#ffde89")
const INK := Color("#081623e0")
const PALE := Color("#e7eff7")
const GUN_KINDS := ["Pistol", "Rifle", "Sniper", "SMG", "Shotgun", "Phóng lựu", "Phun lửa"]

var entries: Array[Dictionary] = []
var last_id := -1
var award := ""
var caption := ""
var age := 3.0
var combo := 0
var _rapid_count := 0
var _rapid_left := 0.0
var _cue: AudioStreamPlayer


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cue := AudioStreamWAV.new()
	cue.mix_rate = 22050
	cue.format = AudioStreamWAV.FORMAT_16_BITS
	var samples := PackedByteArray()
	var count := int(cue.mix_rate * 0.23)
	samples.resize(count * 2)
	for i in count:
		var t := i / float(cue.mix_rate)
		var body := sin(TAU * (710.0 * t + 180.0 * t*t)) * exp(-23.0*t)
		var echo_t := maxf(t - 0.038, 0)
		var ring := sin(TAU * 1065 * echo_t) * exp(-25.0*echo_t)
		var envelope := minf(t * 400.0, 1.0) * minf(1.0, (0.23-t)*70)
		samples.encode_s16(i*2, roundi(7100.0 * (body + ring*0.68) * envelope))
	cue.data = samples
	_cue = AudioStreamPlayer.new()
	_cue.stream = cue
	_cue.max_polyphony = 3
	add_child(_cue)
var reduce_motion := false


func _weapon(item: ItemDefinition) -> String:
	if item is GunDefinition:
		return GUN_KINDS[item.gun_type] + " · " + Style.item_name(item)
	return Style.item_name(item).get_slice(" · ", 0) if item != null else "Đấu trường"


func _line(fields: Array, accent: Color, icon: Texture2D = null, priority := 1) -> void:
	if entries.size() >= 3:
		var oldest := entries.size() - 1
		for i in range(oldest, -1, -1):
			if entries[i].age > 3.3 or entries[i].priority < entries[oldest].priority:
				oldest = i
		if entries[oldest].priority > priority and entries[oldest].age < 2.0:
			return
		entries.remove_at(oldest)
	entries.push_front({"fields": fields, "accent": accent, "icon": icon, "age": 0.0, "priority": priority})
	queue_redraw()


func _celebrate(title: String, detail: String) -> void:
	if age < 1.5 and award == "GHI ĐIỂM  +1" and title != award:
		return
	combo = _rapid_count if title == "HẠ GỤC" else 1
	age = 0.0
	award = title
	caption = detail


func report(event: Dictionary) -> void:
	if event.id <= last_id:
		return
	last_id = event.id
	var ink: Color = GOLD if event.team < 0 else COLORS[event.team]
	var who := String(event.actor).left(17)
	var subject := [who, ink]
	var team_name := "xanh" if event.team == 0 else "đỏ"
	var other := "đỏ" if event.team == 0 else "xanh"
	var run := int(event.get("streak", 0))
	match event.kind:
		&"kill":
			if event.get("local_victim", false):
				_rapid_left = 0
			var item: ItemDefinition = event.item
			var victim := String(event.victim).left(17)
			if event.get("source_boss", false):
				_line([["Gorilla", GOLD], ["Minigun", PALE], [victim, COLORS[event.target_team]]], GOLD)
				return
			if event.self or who.is_empty():
				_line([[victim, COLORS[event.target_team]], ["tự hạ" if event.self else "bị hạ", PALE], [_weapon(item), GOLD]], ink)
				return
			var chain := "Chuỗi %d lần hạ địch" % run
			if run in [3, 5, 7]:
				_line([subject, [chain, GOLD]], GOLD)
			_line([subject, [_weapon(item), PALE], [victim, COLORS[event.target_team]]], ink, item.inventory_icon if item else null, 3 if event.local else 1)
			if event.local:
				_rapid_count = _rapid_count + 1 if _rapid_left > 0 else 1
				_rapid_left = 3.0
				if _cue:
					_cue.pitch_scale = pow(2.0, mini(_rapid_count - 1, 4) * 2.0 / 12.0)
					_cue.play()
				var detail := chain if run >= 2 else victim
				if event.get("stopped_carrier", false):
					detail = "CHẶN CƯỚP CỜ"
					_line([subject, ["đã chặn cướp cờ", GOLD]], GOLD, null, 3)
				_celebrate("HẠ GỤC", detail)
		&"score":
			if run >= 2:
				_line([subject, ["ghi điểm %d lần liên tiếp" % run, GOLD]], GOLD)
			_line([subject, ["ghi điểm cho đội " + team_name, PALE]], ink, null, 3)
			if event.local:
				_celebrate("GHI ĐIỂM  +1", "Chuỗi %d lần ghi điểm" % run if run > 1 else "Đã nộp cờ thành công")
		&"steal", &"recover", &"return", &"drop":
			var verb: String = {&"steal": "đã lấy cờ " + other, &"recover": "đang thu hồi cờ " + team_name,
				&"return": "đã trả cờ " + team_name + " về bia", &"drop": "làm rơi cờ " + ("xanh" if event.get("flag_team") == 0 else "đỏ")}[event.kind]
			_line([subject, [verb, PALE]], ink, null, 2)
			if event.local and event.kind == &"steal":
				_celebrate("ĐÃ LẤY CỜ " + other.to_upper(), "Đưa cờ về vòng nộp")
			elif event.local and event.kind == &"return":
				_celebrate("ĐÃ TRẢ CỜ", "Cờ nhà đã an toàn")
		&"loot":
			_line([[("Đội " + team_name).to_upper(), ink], ["chỉnh loot" if event.get("manual", false) else "nâng cấp loot", PALE], ["TIER %d" % event.tier, ItemDrop.COLORS[event.tier - 1]]], ink, null, 2)
		&"time":
			var remaining := "%d giây" % event.seconds if event.seconds < 60 else "%d phút" % (event.seconds / 60.0)
			_line([["THỜI GIAN", GOLD], ["Còn " + remaining, PALE]], GOLD)
		&"boss_spawn":
			_line([["BOSS", GOLD], ["Đã xuất hiện ở đảo trung tâm", PALE]], GOLD, null, 2)
		&"boss_down":
			if who.is_empty():
				_line([["BOSS", GOLD], ["đã bị hạ gục", PALE]], GOLD, null, 2)
			else:
				_line([subject, ["đã hạ gục", PALE], ["BOSS", GOLD]], GOLD, null, 2)


func _process(delta: float) -> void:
	if not get_tree().paused:
		_rapid_left = maxf(_rapid_left - delta, 0.0)
	if entries.is_empty() and age > 2.25:
		return
	if not get_tree().paused:
		age += delta
		for i in range(entries.size() - 1, -1, -1):
			entries[i].age += delta
			if entries[i].age >= 4.8:
				entries.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for i in entries.size():
		var line := entries[i]
		var opacity := smoothstep(0.0, 0.12, line.age) * (1.0 - smoothstep(4.35, 4.8, line.age))
		var x := 16.0 - (0.0 if reduce_motion else 65.0 * pow(1.0 - minf(line.age / 0.19, 1), 3))
		var y := 15.0 + i * 37
		var widths := PackedFloat32Array()
		var total := 16.0
		for part in line.fields:
			var span := minf(139.0, BOLD.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x) if line.icon else BOLD.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			widths.append(span)
			total += span + 9
		if line.icon:
			total += 26
		draw_set_transform(Vector2(x, y))
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(total,0), Vector2(total,22), Vector2(total-9,31), Vector2(0,31)]), Color(INK, 0.81 * opacity))
		draw_rect(Rect2(0,0,3,31), Color(line.accent,opacity))
		var left := 12.0
		for j in line.fields.size():
			var part: Array = line.fields[j]
			if j == 1 and line.icon:
				draw_texture_rect(line.icon, Rect2(left,4,22,22), false, Color(Color.WHITE,opacity))
				left += 26
			draw_string(BOLD, Vector2(left,20), part[0], HORIZONTAL_ALIGNMENT_LEFT, widths[j] + 1, 12, Color(part[1],opacity))
			left += widths[j] + 9
		draw_set_transform(Vector2.ZERO)
	if age <= 2.2 and not award.is_empty():
		_draw_award()


func _draw_award() -> void:
	var alpha := smoothstep(0, 0.10, age) * (1.0 - smoothstep(1.78, 2.2, age))
	var ink := Color(GOLD if award in ["HẠ GỤC","GHI ĐIỂM  +1"] else COLORS[0], alpha)
	var bg := Color(INK, alpha * 0.87)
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
	if award == "HẠ GỤC":
		draw_circle(Vector2(0,-2),12,ink)
		draw_rect(Rect2(-6,5,12,8),ink)
		for dir in [-1,1]:
			draw_circle(Vector2(dir*5,-2),3.4,bg)
			draw_line(Vector2(dir*2,9),Vector2(dir*2,14),bg,2)
	elif award.begins_with("GHI"):
		var points := PackedVector2Array()
		for i in 10:
			points.append(Vector2.from_angle(-PI/2+i*PI/5)*(15 if i%2==0 else 7))
		draw_colored_polygon(points,ink)
	else:
		draw_line(Vector2(-7,-12),Vector2(-7,13),ink,3)
		draw_colored_polygon(PackedVector2Array([Vector2(-6,-12),Vector2(12,-12),Vector2(7,-5),Vector2(12,1),Vector2(-6,1)]),ink)
	var title := award
	if combo > 1:
		title = "DOUBLE KILL" if combo == 2 else ("TRIPLE KILL" if combo == 3 else "HẠ LIÊN TIẾP  ×%d" % combo)
		for i in mini(combo, 5):
			var mark := Vector2(12 * (i - (mini(combo, 5)-1)*0.5), -33)
			draw_colored_polygon(PackedVector2Array([mark+Vector2(-4,0),mark+Vector2(0,-4),mark+Vector2(4,0),mark+Vector2(0,4)]),ink)
	draw_string_outline(BOLD, Vector2(-175,47), title, HORIZONTAL_ALIGNMENT_CENTER, 350, 18, 5, bg)
	draw_string(BOLD, Vector2(-175,47), title, HORIZONTAL_ALIGNMENT_CENTER, 350, 18, Color(Color.WHITE,alpha))
	var half := BOLD.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x*0.5
	draw_line(Vector2(-half,65),Vector2(half,65),bg,21)
	for dir in [-1,1]:
		draw_circle(Vector2(half*dir,65),10.5,bg)
	draw_string(BOLD,Vector2(-175,69),caption,HORIZONTAL_ALIGNMENT_CENTER,350,12,ink)
	draw_set_transform(Vector2.ZERO)
