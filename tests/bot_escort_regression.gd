extends SceneTree
## Recreate a flag carrier with the other four teammates stacked at their own pole.
const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		errors += 1
		print("FAIL ",message)

func run() -> void:
	seed(42)
	for team in 2:
		var game := MAIN.instantiate() as DemoMatch
		root.add_child(game)
		await physics_frame
		await physics_frame
		game.set_physics_process(false)
		game.start_round()
		var home := game.flags[team].base_point
		var target := game.flags[1-team]
		var carrier := game.player if team == 0 else game.bots[0]
		var wing: Array[DemoPawn] = []
		game.human_slots = {game.combat.pawns.find(carrier):true}
		for pawn in game.combat.pawns:
			if pawn.team_id == team and pawn != carrier:
				var offset := Vector2.from_angle(wing.size()*PI/2)*66.0
				pawn.global_position = home+offset
				wing.append(pawn)
		var axis := home.direction_to(target.base_point)
		carrier.global_position = home+axis*1060.0
		target.give_to(carrier)
		var travelled := [0.0,0.0,0.0,0.0]
		var stops := [0.0,0.0,0.0,0.0]
		for tick in 420:
			await physics_frame
			if tick == 180:
				carrier.global_position = home+axis*1750.0
				target.sync_position()
			for i in wing.size():
				var bot := wing[i]
				var index := game.bots.find(bot)
				var last := bot.position
				game._tick_bot(index,1.0/60.0)
				travelled[i] += last.distance_to(bot.position)
				if tick == 175: stops[i] = travelled[i]
			if tick in [120,175,320,419]:
				var nearest := INF
				var goals := []
				for a in wing:
					var brain := game.bot_brains[game.bots.find(a)]
					goals.append(brain._support_goal)
					check(brain._support_role >= 0,"assigned support")
					for b in wing:
						if a!=b: nearest=minf(nearest,a.position.distance_to(b.position))
				print("Team ",team," tick ",tick," min gap ",roundi(nearest)," travel ",travelled)
				check(nearest > 140,"team spreads away from flag")
				for goal in goals:
					check(goals.count(goal)==1 and game.navigation.point_is_clear(goal),"four distinct clear posts")
		for i in 4:
			check(travelled[i]-stops[i]>230.0,"escort or patrol keeps moving")
		# Hunters should not occupy the two escort roles while attacking the boss.
		game._spawn_boss()
		game.hunters.assign([wing[0],wing[1]])
		for i in range(2,4):
			var escort := game.bot_brains[game.bots.find(wing[i])]
			escort.update(1.0/60.0,game,wing[i],carrier)
			check(escort._support_role==i-2,"active hunters leave both escort slots free")
		game.hunters.clear()
		target.set_dropped(home)
		for bot in wing:
			var brain := game.bot_brains[game.bots.find(bot)]
			brain.update(1.0/60.0,game,bot,carrier)
			check(brain._support_role==-1,"rejoin flag play")
		target.give_to(wing[0])
		wing[0].global_position = game.capture_center(team)
		var scorer := game.bot_brains[game.bots.find(wing[0])]
		scorer.update(1.0/60.0,game,wing[0],carrier)
		check(scorer.interact and scorer.direction.is_zero_approx(),"carrier stays still to capture")
		game.queue_free()
		await process_frame
	print("Escort regression failures ",errors)
	quit(int(errors>0))
