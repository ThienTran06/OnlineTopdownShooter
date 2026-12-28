extends RefCounted
const Keys := preload("res://game/ui/bindings.gd")
const FIELDS := {
	"minimap":["Bản đồ nhỏ", "Địa hình, đồng đội và hướng cờ ở góc phải."],
	"objectives":["Mục tiêu", "Việc cần làm tiếp theo bên dưới bản đồ."],
	"notifications":["Nhật ký trận đấu", "Hạ gục, cờ và sự kiện ở góc trái."],
	"score_flags":["Tỉ số và cờ", "Điểm và trạng thái hai lá cờ ở trên cùng."],
	"clock":["Thời gian và loot", "Thời gian còn lại, cấp loot và trạng thái Boss."],
	"health":["Máu", "Máu hiện tại, bảo hộ và kháng sát thương."],
	"ammo":["Đạn", "Đạn trong băng và số đạn dự phòng."],
	"loadout":["Trang bị và thưởng", "Năm ô vật phẩm, tên và thanh thưởng."],
	"wheel":["Vòng chọn", "Vòng chuyển thẻ và lựu đạn."],
	"interactions":["Tương tác", "Gợi ý nhặt, đổi trang bị và thả cờ."],
	"flag_guide":["Dẫn đường cờ", "Mũi tên về căn cứ và tiến độ nộp cờ."],
	"full_map":["Bản đồ lớn", "Toàn cảnh chiến trường khi mở bản đồ."],
	"achievements":["Huy hiệu", "Hạ gục và ghi điểm ở giữa màn hình."],
	"spell_preview":["Vùng phép", "Phạm vi đặt phép và hướng dẫn dùng thẻ."],
	"reload":["Nạp đạn", "Vòng tiến độ và thời gian nạp đạn."],
	"countdown":["Đếm ngược", "Hiệu ứng mở màn và hướng dẫn cướp cờ."],
	"menus":["Bảng và menu", "Tối thiểu 25% để luôn có thể chỉnh lại."]
}
const HIDDEN_DEFAULT := ["minimap","objectives","notifications"]
const BUSES := ["Master","OutpostFX","OutpostUI"]
const CYAN := Color("#79e1ff")
var layer: CanvasLayer
var panel: PanelContainer
var body: VBoxContainer
var status: Label
var tabs: Array[Button] = []
var page := 0
var applied := {}
var draft := {}
var initial := {}
var capture := ""
var secondary := 0
var swap := ""
var swap_slot := 0
var scroll: ScrollContainer
var swapping: Button
var cancel_bind: Button
var persist_error := false
var match_info: Label
var crosshair_preview: Crosshair

func setup(owner: CanvasLayer) -> void:
	layer = owner
	panel = layer.hud.get_node("%SettingsPanel")
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
	initial = {"language":ArenaText.default_locale,"keys":Keys.defaults(),"volumes":[100,100,100],"quiet":false,"fullscreen":false,"alpha":{},"hide":{},"keep":true,"crosshair":Crosshair.DEFAULTS.duplicate()}
	for id in FIELDS:
		initial.alpha[id] = layer.get("opacity_"+id)
		initial.hide[id] = id in HIDDEN_DEFAULT
	applied = initial.duplicate(true)
	applied.language = ArenaText.current
	var config := ConfigFile.new()
	if config.load(Keys.FILE)==OK:
		applied.keep = config.get_value("hud","keep",true)
		for id in FIELDS:
			var fallback: float = initial.alpha[id]
			if id in ["health","ammo","clock"]:
				fallback = config.get_value("hud","health_ammo_clock",fallback)
			applied.alpha[id] = clampf(config.get_value("hud",id,fallback),.25 if id=="menus" else 0.,1.)
			applied.hide[id] = id != "menus" and bool(config.get_value("hide_hud",id,initial.hide[id]))
		for i in BUSES.size():
			applied.volumes[i] = clampi(config.get_value("audio",BUSES[i],100),0,100)
		applied.quiet = config.get_value("display","quiet",false)
		applied.fullscreen = config.get_value("display","fullscreen",false)
		var stored_crosshair := {}
		for k in Crosshair.DEFAULTS:
			stored_crosshair[k] = config.get_value("crosshair",k,Crosshair.DEFAULTS[k])
		applied.crosshair = Crosshair.sanitize(stored_crosshair)
		var stored: Variant = config.get_value("input","keys",{})
		if stored is Dictionary:
			applied.keys = Keys.migrate(stored)
	Keys.apply(applied.keys)
	_preview(applied)
	if not OS.has_feature("web") and DisplayServer.get_name()!="headless" and applied.fullscreen:
		layer.get_window().mode = Window.MODE_FULLSCREEN
	var side := layer.hud.get_node("Overlays/Pause/Menu") as PanelContainer
	var menu := side.get_node("Rows")
	for card: PanelContainer in [side,panel,layer.hud.get_node("%Scoreboard")]:
		var skin := StyleBoxFlat.new()
		skin.set_corner_radius_all(9)
		skin.set_content_margin_all(20)
		skin.bg_color = Color("#0a1b2af5")
		skin.border_width_top = 2
		skin.border_color = Color("#68d8ff") if card!=panel else Color("#365b74")
		skin.shadow_color = Color("#01081260")
		skin.shadow_size = 10
		card.add_theme_stylebox_override("panel",skin)
	var scene := _label(menu,"OUTPOST     /     CƯỚP CỜ",CYAN,11)
	menu.move_child(scene,0)
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu.add_child(space)
	menu.add_child(HSeparator.new())
	_label(menu,"TRẬN HIỆN TẠI",CYAN,11)
	match_info = Label.new()
	match_info.add_theme_font_size_override("font_size",14)
	match_info.add_theme_constant_override("line_spacing",6)
	menu.add_child(match_info)
	var rows := VBoxContainer.new()
	panel.add_child(rows)
	rows.add_theme_constant_override("separation",11)
	var nav := HBoxContainer.new()
	rows.add_child(nav)
	for tab in ["Âm thanh","Hiển thị","HUD","Điều khiển","Hướng dẫn","Tâm ngắm"]:
		var b := _button(nav,tab,_select.bind(tabs.size()))
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.append(b)
	scroll = ScrollContainer.new()
	rows.add_child(scroll)
	scroll.custom_minimum_size = Vector2(620,322)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",8)
	scroll.add_child(body)
	var info := HBoxContainer.new()
	rows.add_child(info)
	status = _label(info,"",CYAN,12)
	swapping = _button(info,"Đổi chỗ",_accept_swap)
	cancel_bind = _button(info,"Hủy gán",_stop_capture)
	var actions := HBoxContainer.new()
	rows.add_child(actions)
	_button(actions,"Mặc định",_restore)
	_label(actions,"")
	_button(actions,"Hủy",cancel)
	_button(actions,"Áp dụng",commit).add_theme_color_override("font_color",CYAN)
	draft = applied.duplicate(true)
	_select(0)

func _valid(stored: Variant) -> bool:
	if not stored is Dictionary: return false
	var used := []
	for action in Keys.NAMES:
		var pair: Variant = stored.get(action)
		if not pair is Array or pair.size()!=1 or not pair[0]:return false
		for k in pair:
			if not k is int or k < -9 or (k!=0 and k in used):return false
			if k: used.append(k)
	return true

func refresh_match_info() -> void:
	var game: DemoMatch = layer.match_state
	match_info.text = ArenaText.t("%s     ·     %d – %d\n%d hạ gục    %d cờ") % [MatchHud.format_seconds(game.time_left),game.scores[0],game.scores[1],game.player.kills,game.player.captures]

func begin() -> void:
	refresh_match_info()
	draft = applied.duplicate(true)
	draft.fullscreen = layer.get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
	_select(page)

func _button(parent: Node, title: String, fn: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 34
	button.add_theme_font_size_override("font_size",14)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(fn)
	parent.add_child(button)
	return button

func _label(parent: Node, text: String, color := Color("#e0effa"), font_size := 14) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color",color)
	label.add_theme_font_size_override("font_size",font_size)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(label)
	return label

func _row(title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 34
	row.add_theme_constant_override("separation",12)
	body.add_child(row)
	_label(row,title)
	return row

func _style_slider(bar: HSlider) -> void:
	for part in ["slider","grabber_area","grabber_area_highlight"]:
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color("#30475a") if part=="slider" else Color("#60d8fc")
		skin.set_corner_radius_all(3)
		skin.content_margin_top = 3
		skin.content_margin_bottom = 3
		bar.add_theme_stylebox_override(part,skin)


func _slider(title: String, value: float, update: Callable, minimum := 0) -> void:
	var row := _row(title)
	var bar := HSlider.new()
	bar.min_value = minimum
	bar.value = value
	_style_slider(bar)
	bar.custom_minimum_size.x = 284
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var number := _label(row,"%d%%" % value,CYAN)
	number.custom_minimum_size.x = 52
	number.size_flags_horizontal = Control.SIZE_SHRINK_END
	bar.value_changed.connect(func(v):
		number.text = "%d%%" % v
		update.call(v)
		_preview(draft))

func _select(index: int) -> void:
	page = index
	capture = ""
	swap = ""
	swapping.hide()
	cancel_bind.hide()
	status.text = ArenaText.t("Thay đổi chỉ được lưu khi bấm Áp dụng.")
	for i in tabs.size():
		tabs[i].set_pressed_no_signal(page==i)
		tabs[i].add_theme_color_override("font_pressed_color",CYAN)
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	crosshair_preview = null
	scroll.scroll_vertical = 0
	match page:
		0:
			_label(body,ArenaText.t("ÂM LƯỢNG"),CYAN,12)
			var names := [ArenaText.t("Tổng"),ArenaText.t("Hiệu ứng trong trận"),ArenaText.t("Giao diện")]
			for i in 3:
				_slider(names[i],draft.volumes[i],func(v): draft.volumes[i]=int(v))
			if OS.is_debug_build():
				_button(body,ArenaText.t("Nghe thử huy hiệu"),func(): OutpostAudio.play_ui(panel, &"kill_confirm"))
		1:
			_label(body,ArenaText.t("MÀN HÌNH"),CYAN,12)
			var language := OptionButton.new()
			language.name = "Language"
			language.custom_minimum_size.x = 170
			language.add_item("English")
			language.add_item("Tiếng Việt")
			language.selected = int(draft.language == "vi")
			language.item_selected.connect(func(i): draft.language = "en" if i == 0 else "vi")
			_row(ArenaText.t("Ngôn ngữ")).add_child(language)
			var web := OS.has_feature("web")
			if web:
				_label(_row(ArenaText.t("Toàn màn hình")), "F11", CYAN)
			for key in ["fullscreen","quiet"]:
				if web and key == "fullscreen":
					continue
				var option := CheckButton.new()
				option.text = ArenaText.t("Toàn màn hình") if key=="fullscreen" else ArenaText.t("Giảm chuyển động")
				option.button_pressed = draft[key]
				option.toggled.connect(func(on):draft[key]=on; _preview(draft))
				body.add_child(option)
			var hint := "F11 bật/tắt toàn màn hình. Esc mở/đóng menu." if web else "Toàn màn hình có hiệu lực khi bấm Áp dụng."
			_label(body,ArenaText.t(hint),Color("#b5cadd"),13)
		2:
			_build_hud_tab()
		3:
			_label(body,ArenaText.t("CHỌN PHÍM ĐỂ ĐỔI"),CYAN,12)
			for action in Keys.NAMES:
				var row := _row(ArenaText.t(Keys.NAMES[action]))
				var b := _button(row,Keys.text(draft.keys[action][0]),_capture.bind(action,0))
				b.custom_minimum_size.x = 180
				b.tooltip_text = ArenaText.t("Nhấn phím mới. Esc để hủy.")
		4:
			for group in ["Di chuyển","Chiến đấu","Trang bị","Cờ và thưởng","Bản đồ và menu"]:
				_label(body,ArenaText.t(group).to_upper(),CYAN,12)
				var keys: Array = {
					"Di chuyển":["move_up","move_left","move_down","move_right"],
					"Chiến đấu":["fire","reload","rotate_ice_left","rotate_ice_right"],
					"Trang bị":Keys.SLOTS+["swap_guns","previous_item","open_wheel"],
					"Cờ và thưởng":["interact","drop_flag","claim_reward"],
					"Bản đồ và menu":["toggle_minimap","toggle_full_map","show_scoreboard","menu_back"]}[group]
				for action in keys:
					var code: int = applied.keys[action][0]
					var title := Keys.text(code)
					_label(_row(ArenaText.t(Keys.NAMES[action])),title,CYAN)
			if OS.has_feature("web"):
				_label(_row(ArenaText.t("Toàn màn hình")), "F11", CYAN)
			for tip in [ArenaText.t("Cuộn chuột để đổi ô có đồ. Thẻ băng dùng cuộn để xoay."),ArenaText.t("Nhấn lại phím ô thẻ hoặc lựu đạn, hay %s để chuyển loại.") % Keys.label("reload"),ArenaText.t("Chọn thẻ hoặc lựu đạn rồi mở vòng chọn. Nhấp trái để chọn."),ArenaText.t("Kéo ra ngoài để thả cả chồng. Giữ Shift khi kéo để thả một món."),ArenaText.t("Giữ nút tấn công để lấy đà ném. Nhả để ném trước khi hết giờ."),ArenaText.t("Đứng yên trong vòng ghi điểm và giữ tương tác để nộp cờ.")]:
				_label(body,tip,Color("#c2d7eb"),13)
			status.text = ArenaText.t("Hướng dẫn hiển thị các phím đã áp dụng.")
		5:
			_build_crosshair_tab()
	OutpostAudio.wire_buttons(panel)


func _build_hud_tab() -> void:
	var keep := CheckButton.new()
	keep.text = ArenaText.t("Giữ rõ chữ và biểu tượng")
	keep.button_pressed = draft.keep
	keep.toggled.connect(func(on):
		draft.keep = on
		_preview(draft))
	body.add_child(keep)
	_label(body, ArenaText.t("Bật để chỉ làm mờ nền. Tắt để chỉnh cả chữ và biểu tượng."), Color("#b7cedf"), 13)
	var toggle := Keys.label("toggle_minimap")
	_label(body, ArenaText.t("ĐỘ HIỂN THỊ    /    0 – 100%                         ĐÁNH DẤU ĐỂ ẨN KHI NHẤN ") + toggle, CYAN, 12)
	for id in FIELDS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		body.add_child(row)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		_label(words, FIELDS[id][0])
		_label(words, ArenaText.t(FIELDS[id][1]), Color("#a6bdcd"), 12)
		row.tooltip_text = ArenaText.t(FIELDS[id][1])
		var bar := HSlider.new()
		bar.name = "Opacity_" + id
		bar.custom_minimum_size.x = 162
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.min_value = 25 if id == "menus" else 0
		bar.max_value = 100
		bar.step = 1
		bar.value = roundf(draft.alpha[id] * 100)
		_style_slider(bar)
		bar.scrollable = false
		row.add_child(bar)
		var number := SpinBox.new()
		number.name = "Value_" + id
		number.custom_minimum_size.x = 90
		number.suffix = "%"
		number.select_all_on_focus = true
		var edit := number.get_line_edit()
		edit.add_theme_color_override("font_color", CYAN)
		var input_skin := StyleBoxFlat.new()
		input_skin.bg_color = Color("#132d40")
		input_skin.set_corner_radius_all(5)
		input_skin.set_content_margin_all(5)
		edit.add_theme_stylebox_override("normal", input_skin)
		row.add_child(number)
		bar.share(number)
		bar.value_changed.connect(func(v):
			draft.alpha[id] = v / 100.0
			_preview(draft))
		var toggle_row := CheckBox.new()
		toggle_row.name = "Hide_" + id
		toggle_row.disabled = id == "menus"
		toggle_row.button_pressed = draft.hide[id]
		toggle_row.tooltip_text = ArenaText.t("Luôn có thể mở cài đặt") if id == "menus" else ArenaText.t("Ẩn ") + FIELDS[id][0].to_lower() + ArenaText.t(" khi nhấn ") + toggle
		toggle_row.toggled.connect(func(on):
			draft.hide[id] = on
			_preview(draft))
		row.add_child(toggle_row)
		var separator := HSeparator.new()
		separator.modulate = Color("#8ab2d253")
		body.add_child(separator)


func _build_crosshair_tab() -> void:
	_label(body,ArenaText.t("XEM TRƯỚC TRỰC TIẾP"),CYAN,12)
	crosshair_preview = Crosshair.new()
	crosshair_preview.preview_mode = true
	crosshair_preview.custom_minimum_size = Vector2(580,106)
	crosshair_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(crosshair_preview)
	crosshair_preview.apply_config(draft.crosshair,draft.quiet)

	_label(body,ArenaText.t("KIỂU DÁNG"),CYAN,12)
	var style_grid := GridContainer.new()
	style_grid.columns = 3
	style_grid.add_theme_constant_override("h_separation",8)
	style_grid.add_theme_constant_override("v_separation",6)
	body.add_child(style_grid)
	var style_buttons: Array[Button] = []
	for i in Crosshair.STYLES.size():
		var sb := Button.new()
		sb.text = Crosshair.STYLES[i]
		sb.toggle_mode = true
		sb.button_pressed = (draft.crosshair.style == i)
		sb.custom_minimum_size.y = 32
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.focus_mode = Control.FOCUS_NONE
		sb.add_theme_font_size_override("font_size",13)
		sb.add_theme_color_override("font_pressed_color",CYAN)
		sb.pressed.connect(func():
			draft.crosshair.style = i
			for j in style_buttons.size():
				style_buttons[j].set_pressed_no_signal(j == i)
			_preview(draft))
		style_grid.add_child(sb)
		style_buttons.append(sb)

	_label(body,ArenaText.t("MÀU SẮC"),CYAN,12)
	var color_row := HBoxContainer.new()
	color_row.add_theme_constant_override("separation",8)
	body.add_child(color_row)
	var color_buttons: Array[Button] = []
	var paint_swatch := func(btn: Button, hex: String, selected: bool) -> void:
		var box := StyleBoxFlat.new()
		box.bg_color = Color.from_string(hex, Color.WHITE)
		box.set_corner_radius_all(6)
		box.set_border_width_all(3 if selected else 1)
		box.border_color = Color.WHITE if selected else Color("#182838")
		for st in ["normal","hover","pressed","focus"]:
			btn.add_theme_stylebox_override(st,box)
	for i in Crosshair.COLORS.size():
		var entry: Dictionary = Crosshair.COLORS[i]
		var hex: String = entry.hex
		var cb := Button.new()
		cb.tooltip_text = entry.name
		cb.custom_minimum_size = Vector2(36,30)
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.focus_mode = Control.FOCUS_NONE
		paint_swatch.call(cb, hex, str(draft.crosshair.color).to_lower() == hex.to_lower())
		cb.pressed.connect(func():
			draft.crosshair.color = hex
			for j in color_buttons.size():
				paint_swatch.call(color_buttons[j], Crosshair.COLORS[j].hex, j == i)
			_preview(draft))
		color_row.add_child(cb)
		color_buttons.append(cb)

	_value_slider(ArenaText.t("Kích thước"),roundf(draft.crosshair.scale * 100.0),50.0,200.0,5.0,"%d%%",func(v): draft.crosshair.scale = v * 0.01)
	_value_slider(ArenaText.t("Độ dày nét"),float(draft.crosshair.thickness),1.0,4.0,0.5,"%.1f px",func(v): draft.crosshair.thickness = v)

	var toggles := HBoxContainer.new()
	toggles.add_theme_constant_override("separation",18)
	body.add_child(toggles)
	var outline_cb := CheckButton.new()
	outline_cb.text = ArenaText.t("Viền tối tương phản")
	outline_cb.button_pressed = bool(draft.crosshair.outline)
	outline_cb.focus_mode = Control.FOCUS_NONE
	outline_cb.toggled.connect(func(on): draft.crosshair.outline = on; _preview(draft))
	toggles.add_child(outline_cb)
	var dynamic_cb := CheckButton.new()
	dynamic_cb.text = ArenaText.t("Co giãn theo độ tản đạn")
	dynamic_cb.button_pressed = bool(draft.crosshair.dynamic)
	dynamic_cb.focus_mode = Control.FOCUS_NONE
	dynamic_cb.toggled.connect(func(on): draft.crosshair.dynamic = on; _preview(draft))
	toggles.add_child(dynamic_cb)


func _value_slider(title: String, value: float, minimum: float, maximum: float, step_size: float, fmt: String, update: Callable) -> void:
	var row := _row(title)
	var bar := HSlider.new()
	bar.min_value = minimum
	bar.max_value = maximum
	bar.step = step_size
	bar.value = value
	for part in ["slider","grabber_area","grabber_area_highlight"]:
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color("#30475a") if part=="slider" else Color("#60d8fc")
		skin.set_corner_radius_all(3)
		skin.content_margin_top = 3
		skin.content_margin_bottom = 3
		bar.add_theme_stylebox_override(part,skin)
	bar.custom_minimum_size.x = 284
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var number := _label(row,fmt % value,CYAN)
	number.custom_minimum_size.x = 68
	number.size_flags_horizontal = Control.SIZE_SHRINK_END
	bar.value_changed.connect(func(v):
		number.text = fmt % v
		update.call(v)
		_preview(draft))

func _capture(action: String, slot: int) -> void:
	capture = action
	secondary = slot
	swap = ""
	swapping.hide()
	cancel_bind.show()
	status.text = ArenaText.t(Keys.NAMES[action])+ArenaText.t("   ·   Nhấn phím mới hoặc Esc để hủy")

func _stop_capture() -> void:
	var old := scroll.scroll_vertical
	_select(3)
	scroll.set_deferred("scroll_vertical",old)

func listen(event: InputEvent) -> bool:
	if capture.is_empty():return false
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		for button in [swapping,cancel_bind]:
			if button.visible and button.get_global_rect().has_point(event.position):return false
	if not event is InputEventKey and not event is InputEventMouseButton:return false
	if not event.is_pressed() or event.is_echo():return true
	var code := Keys.code(event)
	if code==KEY_ESCAPE:
		_stop_capture()
		return true
	if (OS.has_feature("web") and code == KEY_F11) or code in [0,KEY_CTRL,KEY_ALT,KEY_SHIFT,KEY_META,KEY_I,KEY_DELETE] or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		status.text = ArenaText.t("Phím dành riêng. Hãy chọn phím khác.")
		return true
	if code in [-1,-2,-3] and capture in ["menu_back","show_scoreboard"]:
		status.text = ArenaText.t("Chọn phím bàn phím cho thao tác mở bảng.")
		return true
	if code in [-4,-5,-6,-7] and capture not in ["rotate_ice_left","rotate_ice_right"]:
		status.text = ArenaText.t("Cuộn để đổi đồ / xoay băng")
		return true
	swap = ""
	swapping.hide()
	for action in Keys.NAMES:
		var other: int = draft.keys[action].find(code)
		if other<0:continue
		if action==capture:
			_stop_capture()
			return true
		var prior: int = draft.keys[capture][secondary]
		if (prior<0 and action in ["menu_back","show_scoreboard"]) or (prior==0 and other==0) or (prior in [-4,-5,-6,-7] and action not in ["rotate_ice_left","rotate_ice_right"]) or prior==KEY_ESCAPE:
			status.text = ArenaText.t("Đã dùng cho ")+ArenaText.t(Keys.NAMES[action])+ArenaText.t(". Chọn phím khác.")
			return true
		swap = action
		swap_slot = other
		status.text = ArenaText.t("Trùng với ")+ArenaText.t(Keys.NAMES[action])+ArenaText.t(". Đổi chỗ?")
		swapping.show()
		return true
	draft.keys[capture][secondary] = code
	_stop_capture()
	return true

func _accept_swap() -> void:
	if capture.is_empty() or swap.is_empty():return
	var old: int = draft.keys[capture][secondary]
	draft.keys[capture][secondary] = draft.keys[swap][swap_slot]
	draft.keys[swap][swap_slot] = old
	_stop_capture()

func _restore() -> void:
	draft = initial.duplicate(true)
	_preview(draft)
	_select(page)

func cancel() -> void:
	_preview(applied)
	begin()
	status.text = ArenaText.t("Đã hủy thay đổi.")

func _preview(values: Dictionary) -> void:
	for i in BUSES.size():
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(BUSES[i]),values.volumes[i]*.01)
	for id in FIELDS:
		layer.set("opacity_"+id,values.alpha[id])
	layer.keep_legible = values.keep
	layer.hide_groups = values.hide.duplicate()
	layer.apply_opacity()
	layer.hud.reports.reduce_motion = values.quiet
	layer.hud.instruments.reduce_motion = values.quiet
	layer.hud.strip.reduce_motion = values.quiet
	layer.hud.get_node("InGame/MatchBanner").reduce_motion = values.quiet
	if is_instance_valid(layer.crosshair):
		layer.crosshair.apply_config(values.crosshair, values.quiet)
	if is_instance_valid(crosshair_preview):
		crosshair_preview.apply_config(values.crosshair, values.quiet)

func commit() -> void:
	if not _valid(draft.keys):return
	applied = draft.duplicate(true)
	var changed_language := ArenaText.current != str(applied.language)
	ArenaText.set_language(applied.language, true)
	if changed_language:
		layer.language_changed()
		_select(page)
	Keys.apply(applied.keys)
	layer.refresh_keys()
	_preview(applied)
	var config := ConfigFile.new()
	for i in BUSES.size():config.set_value("audio",BUSES[i],applied.volumes[i])
	config.set_value("hud","keep",applied.keep)
	for id in FIELDS:
		config.set_value("hud",id,applied.alpha[id])
		config.set_value("hide_hud",id,applied.hide[id])
	config.set_value("input","keys",applied.keys)
	config.set_value("display","language",applied.language)
	config.set_value("display","quiet",applied.quiet)
	config.set_value("display","fullscreen",applied.fullscreen)
	for k in Crosshair.DEFAULTS:
		config.set_value("crosshair",k,applied.crosshair[k])
	persist_error = config.save(Keys.FILE)!=OK or (OS.has_feature("web") and not OS.is_userfs_persistent())
	status.text = ArenaText.t("Đã áp dụng cho phiên này. Không thể lưu lâu dài.") if persist_error else ArenaText.t("Đã lưu cài đặt.")
	if not OS.has_feature("web") and DisplayServer.get_name()!="headless":
		var window := layer.get_window()
		if bool(applied.fullscreen)!=(window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]):
			window.mode = Window.MODE_FULLSCREEN if applied.fullscreen else Window.MODE_WINDOWED
			await layer.get_tree().process_frame
			if is_instance_valid(window) and applied.fullscreen and window.mode not in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]:
				status.text = ArenaText.t("Trình duyệt hoặc hệ thống đã chặn toàn màn hình.")
