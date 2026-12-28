extends SceneTree

const MAIN := preload("res://game/playtest/outpost_minimal_playtest.tscn")
const SNAPSHOT := preload("res://game/network/outpost_snapshot.gd")
const FRAG := preload("res://game/weapons/shared/frag_t1.tres")
const CARD := preload("res://game/weapons/shared/explosion_card_t1.tres")
const KNIFE := preload("res://game/weapons/shared/knife_t1.tres")
var failures := 0
var game: DemoMatch


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1


func wait_frames(n: int) -> void:
	for i in n:
		await physics_frame


func separated() -> bool:
	var points := PackedVector2Array()
	for drop: ItemDrop in get_nodes_in_group(ItemDrop.GROUP):
		if not game.is_ancestor_of(drop) or drop.is_queued_for_deletion():
			continue
		for point in points:
			if point.distance_to(drop.global_position) < ItemDrop.SPACING - 0.01:
				print("Overlap ", drop.global_position, " with ", point)
				return false
		points.append(drop.global_position)
	return true


func _run() -> void:
	game = MAIN.instantiate()
	game.countdown_seconds = 0
	game.loot_mode = DemoMatch.LootMode.FIXED
	game.dev_freeze_bots = true
	root.add_child(game)
	await wait_frames(20)
	check(separated(), "fixed marker layout")
	var mid: Vector2 = game.arena.get_node("Objectives/BossSpawn").global_position
	var a := ItemDrop.spawn(game.world_drops, mid, FRAG, 3)
	var b := ItemDrop.spawn(game.world_drops, mid, CARD)
	await wait_frames(4)
	var gap := a.global_position.distance_to(b.global_position)
	check(gap > 0 and gap < ItemDrop.SPACING, "soft separation in progress")
	check(a.global_position != mid and b.global_position != mid and
		a.global_position.lerp(b.global_position, 0.5).is_equal_approx(mid), "loose items share the push")
	var destination := a.resting_point()
	var c := ItemDrop.spawn(game.world_drops, destination, CARD)
	await wait_frames(18)
	check(separated() and c.quantity == 1 and a.quantity == 3, "a second batch during motion preserves both stacks")
	var marker := game.loot.get_child(0) as ItemDropLocation
	var fixed := marker.current_drop
	var original := fixed.global_position
	var loose := ItemDrop.spawn(game.world_drops, original, FRAG)
	await wait_frames(18)
	check(fixed.global_position == original and loose.global_position.distance_to(original) >= ItemDrop.SPACING, "fixed marker takes priority")
	a.consume(2)
	check(a.quantity == 1 and separated(), "partial pickup never duplicates a drop")
	for node in game.world_drops.get_children():
		node.queue_free()
	await wait_frames(2)

	var pawn := game.player
	pawn.position = mid
	pawn.guns[0].magazine_ammo = 2
	var gun := pawn.guns[0]
	pawn.pick_up(ItemDrop.spawn(game.world_drops, mid, game.respawn_guns[2]), game)
	pawn.pick_up(ItemDrop.spawn(game.world_drops, mid, KNIFE), game)
	pawn.grenades.add(FRAG, 12)
	pawn.cards.add(CARD, 15)
	pawn.take_damage(HitDamage.origin(game.bots[0], &"gun"), 1000, mid)
	await wait_frames(18)
	check(game.world_drops.get_child_count() == 30 and separated(), "full death inventory separates into 30 physical drops")
	check(gun.get_parent() is ItemDrop and gun.magazine_ammo == 2, "gun payload and ammo retained")
	var positions := PackedVector2Array()
	for node: ItemDrop in game.world_drops.get_children():
		positions.append(node.global_position)
	await wait_frames(6)
	for node: ItemDrop in game.world_drops.get_children():
		positions.erase(node.global_position)
	check(positions.is_empty(), "settled drops do not drift")

	var wall := StaticBody2D.new()
	var box := CollisionShape2D.new()
	box.shape = RectangleShape2D.new()
	box.shape.size = Vector2(24, 1800)
	wall.add_child(box)
	wall.position = mid + Vector2(1090, 0)
	game.add_child(wall)
	await wait_frames(2)
	var pile: Array[ItemDrop] = []
	for i in 8:
		pile.append(ItemDrop.spawn(game.world_drops, wall.position - Vector2(85, 0), FRAG))
	await wait_frames(20)
	var safe := true
	for node in pile:
		safe = safe and node.global_position.x < wall.position.x and game.navigation.point_is_clear(node.global_position)
	check(safe and separated(), "near-wall spill stays on original side and accessible")

	var replica := MAIN.instantiate() as DemoMatch
	replica.replica = true
	root.add_child(replica)
	replica.set_physics_process(false)
	var snap := SNAPSHOT.new()
	snap.setup(replica)
	var idx := snap.item_id(FRAG)
	snap._apply_drops([[101, mid, idx, 3], [102, mid, idx, 1]])
	snap._apply_drops([[101, pile[0].position, idx, 3], [102, pile[1].position, idx, 1]])
	check(snap.drops[101].global_position == pile[0].position and snap.drops[102].global_position == pile[1].position, "moving drops sync even without quantity changes")
	snap._apply_drops([[101, mid, idx, 1]])
	check(snap.drops.size() == 1 and snap.drops[101].quantity == 1 and not replica._drops_changed, "no replica solver or duplicate after pickup")
	replica.queue_free()
	game.queue_free()
	await wait_frames(3)
	print("Drop spacing failures: ", failures)
	quit(int(failures > 0))
