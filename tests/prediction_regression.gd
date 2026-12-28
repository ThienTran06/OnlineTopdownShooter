extends SceneTree
const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const Prediction := preload("res://game/network/movement_prediction.gd")
var failed := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		print("FAIL ", message)
		failed += 1

func run() -> void:
	var game := MAIN.instantiate() as DemoMatch
	root.add_child(game)
	while not game._initialized:
		await physics_frame
	game.set_physics_process(false)
	game.start_round()
	var pawn := game.player
	var prediction := Prediction.new()
	# Isolated lane with a real wall. Verify only pending inputs move the pawn.
	var start := Vector2(-4000, -4000)
	pawn.global_position = start
	var wall := StaticBody2D.new()
	var obstacle := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(20, 500)
	obstacle.shape = box
	wall.add_child(obstacle)
	wall.position = start + Vector2(142,0)
	root.add_child(wall)
	await physics_frame
	var dx := Vector2.RIGHT * pawn.walk_speed() / 60
	prediction.reconcile(pawn,0,start,true)
	for i in 6: prediction.step(pawn,Vector2.RIGHT,1.0/60)
	check(pawn.global_position.is_equal_approx(start+6*dx),"immediate motion")
	var shown := prediction.restore(pawn)
	check(pawn.global_position == start,"restore baseline")
	pawn.global_position = start+3*dx
	prediction.reconcile(pawn,3,shown,true)
	check(pawn.global_position.is_equal_approx(shown) and prediction._pending.size()==3,"ignore acknowledged moves")
	for i in 30: prediction.step(pawn,Vector2.RIGHT,1.0/60)
	check(pawn.global_position.x < start.x+132 and prediction._pending.size()==15,"wall collision and bounded history")
	shown = prediction.restore(pawn)
	pawn.life_serial += 1
	pawn.global_position = start
	prediction.reconcile(pawn,5,shown,true)
	check(pawn.global_position==start and prediction._pending.is_empty(),"respawn clears history")
	prediction.step(pawn,Vector2.DOWN,1.0/60)
	shown = prediction.restore(pawn)
	prediction.reconcile(pawn,prediction.sequence,shown,true)
	for i in 5: prediction.step(pawn,Vector2.ZERO,1.0/60)
	check(pawn.global_position.is_equal_approx(start),"correction converges at rest")
	game.queue_free()
	wall.queue_free()
	await process_frame
	print("Prediction failures ",failed)
	quit(int(failed>0))
