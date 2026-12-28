extends SceneTree
## No settings writes. Exercise the shipped scene, unguided input and client HUD.
const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const FRAG := preload("res://game/weapons/shared/frag_t1.tres")
const SMOKE := preload("res://game/weapons/shared/smoke_t1.tres")
const BLAST := preload("res://game/weapons/shared/explosion_card_t1.tres")
const HEAL := preload("res://game/weapons/shared/heal_card_t1.tres")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", label)


func _run() -> void:
	var game := MAIN.instantiate() as DemoMatch
	root.add_child(game)
	await physics_frame
	await process_frame
	game.set_physics_process(false)
	var hud = game.get_node("HUD")
	var p := game.player
	var art = game.arena.get_node("MinimalVisuals")
	for pair in [[1,5],[2,6],[3,13],[4,14],[29,31],[30,32],[61,63],[62,64],[65,67],[66,68],
			[77,79],[78,80],[81,83],[82,84],[85,88],[86,88],["BlueGateSouth",11],["RedGateSouth",12]]:
		var a: Rect2 = art._wall_bounds("Body%02d" % pair[0] if pair[0] is int else pair[0])
		var b: Rect2 = art._wall_bounds("Body%02d" % pair[1])
		check(a.intersects(b,true) and not a.intersects(b), "flush seam " + str(pair))
	var decks: Array = art.bridge_decks()
	for i in 4:
		var water := game.arena.get_node("River/Water%d" % (i+1)) as CollisionPolygon2D
		var deck: Rect2 = decks[i/2]
		var edge := deck.position.y if i%2 == 0 else deck.end.y
		check(Array(water.polygon).filter(func(v): return is_equal_approx(v.y, edge)).size() == 2, "water/deck edge " + str(i))
	var countdown = hud.countdown_label
	countdown.update_clock(2.8, true, false, false, 0.01, false)
	check(not countdown.visible, "waiting for peer")
	countdown.update_clock(1.7, true, false, true, 0.01, false)
	check(countdown.visible and countdown.number == 2, "join at second 2")
	countdown.update_clock(0, false, true, true, 0.01, false)
	check(countdown.visible and countdown.number == 0, "start")
	countdown.update_clock(0, false, true, true, 0.7, false)
	check(not countdown.visible, "intro expires")
	game.start_round()
	_test_equipment(game,p)
	var flag := game.flags[1]
	var point := p.global_position
	flag.set_dropped(point)
	flag._process(0.5)
	check(flag.global_position == point and flag._float_time > 0, "drop animation is visual only")
	flag.give_to(p)
	hud._update_status(p)
	check(hud.guide.visible and hud.guide.ink == MatchHud.TEAM_COLORS[0] and hud.guide.destination == game.capture_center(0), "enemy flag destination")
	p.global_position = game.capture_center(0)
	game._tick_pawn(p, Vector2.ZERO, point, true, false, null, 2.5)
	hud._update_status(p)
	check(hud.guide.at_zone and is_equal_approx(hud.guide.progress,0.5), "progress follows actual channel")
	game._tick_pawn(p, Vector2.ZERO, point, false, false, null, 0.1)
	hud._update_status(p)
	check(hud.guide.at_zone and is_zero_approx(hud.guide.progress), "release resets progress")
	flag.set_base()
	game.flags[0].give_to(p)
	hud._update_status(p)
	check(hud.guide.destination == game.flags[0].base_point and not hud.guide.at_zone, "return own flag")
	game.flags[0].set_base()
	hud._update_status(p)
	check(not hud.guide.visible, "guide removed after return")
	_test_settings(hud)
	game.queue_free()
	await process_frame
	print("Outpost HUD and geometry ", checks, " checks, failures ", failures)
	quit(int(failures > 0))


func _test_equipment(game: DemoMatch, p: DemoPawn) -> void:
	p.grenades.clear()
	p.cards.clear()
	p.grenades.add(FRAG, 4)
	p.handle_equipment_input(4,false)
	p.attack(p.position, true, true, game.combat)
	p.handle_equipment_input(-1,true)
	check(p.primed == FRAG and p.grenades.selected == 0, "single type does not cancel")
	p.grenades.add(SMOKE,1)
	p.handle_equipment_input(4,true)
	check(p.primed == null and p._fire_blocked_until_release and p.grenades.total()==5 and p.grenades.selected==2, "R + slot skips duplicates once and cancels fuse")
	p.handle_equipment_input(-1,true)
	check(p.grenades.selected == 0, "wrap around empty slots")
	p.cards.add(BLAST,1)
	p.cards.add(HEAL,1)
	p.handle_equipment_input(3,false)
	check(p.cards.selected == 0, "first press equips only")
	p._fire_blocked_until_release = false
	p.attack(p.global_position + Vector2.RIGHT * 80, true, true, game.combat)
	check(p._spell == BLAST,"casting started")
	p.handle_equipment_input(3,false)
	check(p._spell == null and p.cards.selected_item() == HEAL and p.cards.total()==2, "spell cancellation is free")
	p.equip(0)
	p.equipped_gun.magazine_ammo -= 1
	p.handle_equipment_input(-1,true)
	check(p.equipped_gun.is_reloading(), "R still reloads")


func _test_settings(layer) -> void:
	var prefs = layer.preferences
	prefs._restore()
	prefs._select(2)
	var bar := prefs.body.find_child("Opacity_health",true,false) as HSlider
	var number := prefs.body.find_child("Value_health",true,false) as SpinBox
	number.value = 33
	check(bar.value == 33 and is_equal_approx(layer.opacity_health,.33), "number to slider")
	bar.value = 62
	check(number.value == 62 and is_equal_approx(layer.hud.instruments._health_bg,.62), "slider to number")
	check(layer.hud.instruments._health_panel.modulate.a == 1, "readable labels")
	layer._hidden = true
	layer.apply_opacity()
	check(not layer.hud.minimap.is_visible_in_tree() and not layer.get_node("MatchHUD/InGame/Objectives").visible and layer.hud.reports.feed_alpha == 0 and layer.hud.reports.award_alpha == 1, "H default scope")
	var toggle := prefs.body.find_child("Hide_health",true,false) as CheckBox
	toggle.button_pressed = true
	check(layer.hud.instruments._health_panel.modulate.a == 0 and layer.hud.instruments._ammo_panel.modulate.a == 1, "hide health separately")
	layer._hidden = false
	prefs.draft.keep = false
	prefs._preview(prefs.draft)
	check(is_equal_approx(layer.hud.instruments._health_panel.modulate.a,.62) and layer.hud.instruments._health_bg == 1, "whole widget alpha")
	prefs.cancel()
	check(layer.hide_groups == prefs.applied.hide and layer.keep_legible == prefs.applied.keep, "cancel restores configuration")
