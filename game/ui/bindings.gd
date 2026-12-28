extends RefCounted
const NAMES := {
	"move_up":"Đi lên", "move_left":"Sang trái", "move_down":"Đi xuống", "move_right":"Sang phải",
	"fire":"Tấn công / dùng đồ", "reload":"Nạp đạn / đổi nhanh", "interact":"Nhặt / nộp cờ", "drop_flag":"Thả cờ",
	"swap_guns":"Đổi chỗ hai súng", "previous_item":"Vật phẩm trước",
	"claim_reward":"Nhận thưởng", "equip_primary":"Súng 1", "equip_secondary":"Súng 2", "equip_melee":"Cận chiến",
	"equip_cards":"Thẻ phép", "equip_grenades":"Lựu đạn", "open_wheel":"Vòng chọn", "rotate_ice_left":"Lùi ô / xoay băng trái",
	"rotate_ice_right":"Tiến ô / xoay băng phải", "toggle_minimap":"Ẩn HUD", "toggle_full_map":"Bản đồ lớn",
	"show_scoreboard":"Bảng điểm", "menu_back":"Menu / quay lại"
}
const FILE := "user://settings.cfg"
const SLOTS := ["equip_primary","equip_secondary","equip_melee","equip_cards","equip_grenades"]

static func code(event: InputEvent) -> int:
	if event is InputEventMouseButton:
		return -event.button_index
	if event is InputEventKey:
		return event.physical_keycode if event.physical_keycode else event.keycode
	return 0

static func text(key: int) -> String:
	if key == 0: return "—"
	if key == KEY_ESCAPE: return "Esc"
	if key == KEY_TAB: return "Tab"
	if key < 0:
		return ["",ArenaText.t("Chuột trái"),ArenaText.t("Chuột phải"),ArenaText.t("Chuột giữa"),ArenaText.t("Lăn ↑"),ArenaText.t("Lăn ↓"),ArenaText.t("Lăn ←"),ArenaText.t("Lăn →"),ArenaText.t("Chuột 4"),ArenaText.t("Chuột 5")][clampi(-key,1,9)]
	return OS.get_keycode_string(key)

static func label(action: String) -> String:
	var events := InputMap.action_get_events(action)
	return text(code(events.front())) if not events.is_empty() else "—"

static func defaults() -> Dictionary:
	var result := {}
	for action in NAMES:
		var codes := [0]
		var events: Array = ProjectSettings.get_setting("input/"+action).events
		for i in mini(events.size(),1):
			codes[i] = code(events[i])
		result[action] = codes
	return result

static func apply(codes: Dictionary) -> void:
	for action in NAMES:
		Input.action_release(action)
		InputMap.action_erase_events(action)
		for value: int in codes[action].slice(0,1):
			if value == 0: continue
			if value < 0:
				var button := InputEventMouseButton.new()
				button.button_index = -value
				InputMap.action_add_event(action,button)
			else:
				var key := InputEventKey.new()
				key.physical_keycode = value
				InputMap.action_add_event(action,key)

# Keep valid primary keys, including swaps. Fill missing rows from unused defaults.
static func migrate(stored: Dictionary, web := OS.has_feature("web")) -> Dictionary:
	var result := {}
	var used := []
	var original := defaults()
	for action in NAMES:
		var pair: Variant = stored.get(action)
		if not pair is Array or pair.is_empty() or not pair[0] is int:
			continue
		var k: int = pair[0]
		if web and k == KEY_F11:
			continue
		if k == 0 or k < -9 or k in used or k in [KEY_ALT,KEY_CTRL,KEY_SHIFT,KEY_META,KEY_DELETE,KEY_I]:
			continue
		if k in [-4,-5,-6,-7] and action not in ["rotate_ice_left","rotate_ice_right"]:
			continue
		if (k < 0 and action in ["menu_back","show_scoreboard"]) or (k == KEY_ESCAPE and action != "menu_back"):
			continue
		if k > 0 and (k > KEY_SPECIAL + 0xffff or OS.get_keycode_string(k).is_empty()):
			continue
		result[action] = [k]
		used.append(k)
	for action in NAMES:
		if result.has(action):
			continue
		var k: int = original[action][0]
		if k in used:
			for candidate in range(KEY_A,KEY_Z+1):
				if candidate != KEY_I and candidate not in used:
					k = candidate
					break
		result[action] = [k]
		used.append(k)
	return result
