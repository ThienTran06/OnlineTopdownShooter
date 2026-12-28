extends Node
## Only in a separate benchmark export. Same arena, camera, HUD and replica FX as Quick Play.
const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const RIFLE := preload("res://game/weapons/rifles/rifle_t1_ice_blue.tres")
const SMOKE := preload("res://game/weapons/shared/smoke_t1.tres")
const FIRE := preload("res://game/weapons/shared/incendiary_t3.tres")
const MID := Vector2(8700,3650)
var game: DemoMatch
var mirror := preload("res://game/network/outpost_snapshot.gd").new()
var flames := PackedVector2Array()
var elapsed := 0.0
var previous := -1
var count := 0
var rows: Array = []
var measuring := false
var sample_us := PackedInt64Array()
var last_us := 0
var previous_us := 0

func _ready() -> void:
	seed(123)
	game = MAIN.instantiate()
	game.replica = true
	add_child(game)
	game.set_physics_process(false)
	game.get_node("HUD").network_waiting = false
	game.get_node("HUD").hud.show_screen(MatchHud.Screen.GAME)
	game.navigation.build(game.arena,game.arena.get_node("MinimalVisuals").map_size,42.0)
	game.start_round()
	game.player.position = MID
	for i in game.bots.size():
		game.bots[i].position = MID + Vector2.from_angle(i*TAU/9)*550
	mirror.setup(game)
	for i in 64:
		flames.append(Vector2.from_angle(i*2.39996)*FIRE.radius*sqrt((i+.5)/64.0)*.94)
	for n in [0,64,160,-1,0]:
		count = n
		print("WARM ",n)
		await get_tree().create_timer(2.0).timeout
		sample_us.clear()
		last_us = Time.get_ticks_usec()
		previous_us = last_us
		measuring = true
		print("BEGIN ",n)
		await get_tree().create_timer(8.0).timeout
		measuring = false
		print("END ",n)
		sample_us.sort()
		if not sample_us.is_empty():
			print("ENGINE ",n," fps ",snappedf(1000000.0 * sample_us.size() / (Time.get_ticks_usec()-last_us),0.01)," p95 ms ",sample_us[int(sample_us.size()*.95)]/1000.0," slow ",sample_us.size()-sample_us.bsearch(50001))
	print("DONE_BENCH")

func _process(delta: float) -> void:
	if measuring:
		var current := Time.get_ticks_usec()
		sample_us.append(current-previous_us)
		previous_us = current
	elapsed += delta
	var tick := int(elapsed*30.0)
	if tick == previous: return
	previous = tick
	rows.clear()
	var gun := mirror.item_id(RIFLE)
	# Simulate local shots at 120/s in a separate phase. Keep effects and arena identical.
	if count == -1:
		for i in 4:
			var shot := preload("res://game/weapons/projectiles/projectile.tscn").instantiate() as Projectile
			game.combat.add_child(shot)
			shot.launch(MID, Vector2.from_angle(tick*1.3+i*PI/2), RIFLE, game.player.get_rid(), 0, null)
	for i in maxi(0,count):
		var d := Vector2.from_angle(i*2.39996)
		var phase := tick+i*7
		var point := MID + d*(60.0 + (phase%10)*110.0)
		var length := minf((phase%10)*110.0+55.0,380.0)
		rows.append([10000+i*100000+floori(phase/10.0),"bullet",point,d.angle()-PI/2,gun,0,1.0,PackedVector2Array([point-d*length,point]),1.0])
	if count:
		for side in [-1,1]:
			rows.append([5+side,"smoke",MID+Vector2(side*920,420),mirror.item_id(SMOKE),fmod(elapsed,3.0)+1.0])
			rows.append([8+side,"field",MID+Vector2(side*920,-420),mirror.item_id(FIRE),fmod(elapsed,2.0)+.2,flames])
		for i in 4:
			rows.append([100+tick*4+i,"pixels",MID+Vector2.from_angle(tick*1.7+i*PI/2)*1150,Color.SKY_BLUE,4,1.0,1.0,false])
	mirror.fx.apply(rows)
