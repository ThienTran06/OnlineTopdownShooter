extends SceneTree
## Launch three copies as in local_multiplayer.gd, one with -- --server.
class CycleSession extends "res://game/network/local_session.gd":
	const FRAG := preload("res://game/weapons/shared/frag_t1.tres")
	const SMOKE := preload("res://game/weapons/shared/smoke_t1.tres")
	const HE := preload("res://game/weapons/shared/he_t2.tres")
	const BLAST := preload("res://game/weapons/shared/explosion_card_t1.tres")
	const HEAL := preload("res://game/weapons/shared/heal_card_t1.tres")
	var elapsed := 0.0
	var sent := {}
	var seen := {"prime":false,"cancel":false,"wrap":false,"cards":false,"flag":false}

	func _new_round() -> void:
		super()
		game.dev_freeze_bots = true
		game.countdown = 0.65

	func once(key: String) -> bool:
		if sent.has(key):
			return false
		sent[key] = true
		return true

	func _read_input() -> Array:
		var flags := 0
		var slot := -1
		if elapsed > 0.35 and once("equip"):
			slot = 4
		if elapsed > 0.62 and elapsed < 1.65:
			flags |= FIRE
			if once("prime"):
				flags |= TRIGGER
		if elapsed > 1.03 and once("cycle"):
			flags |= RELOAD
			slot = 4
		if elapsed > 1.85 and once("next"):
			slot = 4
		if elapsed > 2.20 and once("wrap"):
			flags |= RELOAD
		if elapsed > 2.65 and once("cards"):
			slot = 3
		if elapsed > 2.95 and once("heal"):
			slot = 3
		return [Vector2.ZERO, game.player.position + Vector2.DOWN * 90, flags, slot, -1, Vector2i(-1,0), 0.0]

	func _physics_process(dt: float) -> void:
		if server and game.state == DemoMatch.State.PLAYING and elapsed == 0:
			for i in 2:
				var unit := game.combat.pawns[i]
				unit.grenades.add(FRAG,4)
				unit.grenades.add(SMOKE,1)
				unit.grenades.add(HE,1)
				unit.cards.add(BLAST,1)
				unit.cards.add(HEAL,1)
				game.flags[1-i].give_to(unit)
		super(dt)
		if game == null or game.state != DemoMatch.State.PLAYING:
			return
		elapsed += dt
		var p := game.player
		if p.primed == FRAG: seen.prime = true
		if p.primed == null and p.grenades.selected_item() == SMOKE and p.grenades.total() == 6:
			seen.cancel = true
		if elapsed > 2.20 and p.grenades.selected_item() == FRAG and p.grenades.total() == 6:
			seen.wrap = true
		if p.cards.selected_item() == HEAL and p.cards.total() == 2: seen.cards = true
		if server:
			seen.flag = game.carried_flag(p) != null
		else:
			var guide = game.get_node("HUD").guide
			if guide.visible and guide.ink == MatchHud.TEAM_COLORS[seat] and guide.destination == game.capture_center(seat):
				seen.flag = true
		if elapsed > 3.6:
			set_physics_process(false)
			var passed := not seen.values().has(false)
			print("CYCLE seat=",seat," ",seen," PASS=",passed)
			if server:
				get_tree().create_timer(2.0).timeout.connect(func(): get_tree().quit(int(not passed)))
			else:
				get_tree().quit(int(not passed))


func _initialize() -> void:
	var session := CycleSession.new()
	session.name = "LocalSession"
	root.add_child.call_deferred(session)
	create_timer(26.0).timeout.connect(func(): quit(2))
