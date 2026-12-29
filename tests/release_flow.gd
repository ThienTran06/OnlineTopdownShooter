extends SceneTree
const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const Keys := preload("res://game/ui/bindings.gd")
const Style := preload("res://game/ui/hud_style.gd")
var failed := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		print("FAIL ",label)
		failed += 1

func run() -> void:
	var game := MAIN.instantiate() as DemoMatch
	root.add_child(game)
	await process_frame
	while not game._initialized:
		await physics_frame
	game.set_physics_process(false)
	var layer = game.get_node("HUD")
	var pref = layer.preferences
	var p := game.player
	check(game.respawn_seconds==10 and game.countdown_seconds==10,"timers")
	game.start_round()
	var defaults := Keys.defaults()
	check(defaults.menu_back == [KEY_ESCAPE],"Escape opens the game menu")
	var browser_keys := defaults.duplicate(true)
	browser_keys.reload = [KEY_F11]
	browser_keys.interact = [KEY_R]
	var safe := Keys.migrate(browser_keys, true)
	check(safe.reload != [KEY_F11] and safe.interact == [KEY_R] and safe.menu_back == [KEY_ESCAPE] and pref._valid(safe),"F11 reserved in Web without losing other bindings")
	check(Keys.migrate(browser_keys, false).reload == [KEY_F11],"desktop keeps custom F11")
	var legacy := defaults.duplicate(true)
	for action in legacy: legacy[action].append(KEY_J)
	legacy.move_left[0] = KEY_D
	legacy.move_right[0] = KEY_A
	var clean := Keys.migrate(legacy)
	check(clean.move_left==[KEY_D] and clean.move_right==[KEY_A] and pref._valid(clean),"legacy primaries")
	Keys.apply(clean)
	for action in clean:
		check(InputMap.action_get_events(action).size()==1,action)
	Keys.apply(defaults)
	check(game.result_rows().size()==10,"roster")
	game.remote_driver = func(): pass
	var tags := {}
	var hard := [0,0]
	for bot in game.bots:
		hard[bot.team_id]+=game.difficulty_for(bot)
		check(not tags.has(bot.callsign) and bot.callsign.right(1).is_valid_int(),"tag")
		tags[bot.callsign]=true
	check(hard==[1,1],"bot mix")
	p.handle_equipment_input(6,false)
	check(p.equipped_slot==0,"one item")
	p.melee = preload("res://game/weapons/shared/knife_t1.tres")
	p.grenades.add(preload("res://game/weapons/shared/frag_t1.tres"),1)
	for slot in [2,4,0]:
		p.handle_equipment_input(6,false)
		check(p.equipped_slot==slot,"scroll down")
	for slot in [4,2,0]:
		p.handle_equipment_input(5,false)
		check(p.equipped_slot==slot,"scroll up")
	for ice in [preload("res://game/weapons/shared/ice_wall_card_t2.tres"), preload("res://game/weapons/shared/ice_wall_card_t3.tres")]:
		p.cards.clear()
		p.cards.add(ice,1)
		p.equip(3)
		p.handle_equipment_input(6,false)
		check(p.equipped_slot==3 and p.rotate_ice(1),"ice rotation")
	p.equip(0)
	var guns := 0
	for item in game.loot_table.items:
		if item is GunDefinition:
			guns+=1
			check(not Style.item_name(item).is_empty(),"catalog")
	check(guns==29 and ArenaText.GUNS.size()==23,"29 playable + 3 reserve")
	check(ArenaText.default_locale == "en" and ArenaText.current == "en","English default")
	var original := ArenaText.current
	for lang in ["en","vi","en"]:
		ArenaText.set_language(lang)
		layer.website_language_changed()
		check(pref.match_info.text.contains("kills" if lang=="en" else "hạ gục"),"refresh paused match stats")
		pref.begin()
		for i in 6: pref._select(i)
		layer.hud._select_tab(1)
		layer.hud._select_tab(2)
		check(Style.item_name(game.respawn_guns[0])==("P-01 Vanguard" if lang=="en" else "P-01 Tiên Phong"),"gun translation")
		check(layer.tr("TẠM DỪNG")==("PAUSED" if lang=="en" else "TẠM DỪNG"),"native translation")
		check(Style.item_name(preload("res://game/weapons/pistols/pistol_t1_glock.tres"))=="Glock","real gun")
		game._report(&"score",p)
		await process_frame
	ArenaText.set_language(original)
	print("Release flow failures ",failed)
	quit(int(failed>0))
