extends RefCounted
## One local physics step per input sample. Only replay motion, never actions, hits or inventory.
const HISTORY := 15
var sequence := 0
var _pending: Array[Vector2] = []
var _life := -1
var _anchor := Vector2.ZERO
var _correction := Vector2.ZERO
var _active := false
var _collision := KinematicCollision2D.new()
var last_error := 0.0

func _advance(pawn: DemoPawn, motion: Vector2) -> void:
	if motion.is_zero_approx(): return
	if pawn.test_move(pawn.global_transform, motion, _collision):
		pawn.global_position += _collision.get_travel()
		motion = _collision.get_remainder().slide(_collision.get_normal())
		if pawn.test_move(pawn.global_transform, motion, _collision):
			motion = _collision.get_travel()
	pawn.global_position += motion

func step(pawn: DemoPawn, direction: Vector2, dt: float) -> void:
	sequence += 1
	if not _active or not pawn.alive: return
	var move := direction.limit_length() * pawn.walk_speed() * dt
	if _pending.size() == HISTORY:
		_pending.pop_front()
	_pending.append(move)
	# Never keep running through a network stall.
	if _pending.size() < HISTORY:
		_advance(pawn, move)
	if not _correction.is_zero_approx():
		var step_size := _correction.limit_length(dt * 240)
		_advance(pawn,step_size)
		_correction -= step_size

func restore(pawn: DemoPawn) -> Vector2:
	var displayed := pawn.global_position
	if _active: pawn.global_position = _anchor
	return displayed

func reconcile(pawn: DemoPawn, ack: int, displayed: Vector2, playing: bool) -> void:
	_anchor = pawn.global_position
	var reset := not _active or _life != pawn.life_serial or displayed.distance_to(_anchor) > 230
	_life = pawn.life_serial
	_active = playing and pawn.alive
	if reset or not _active:
		_pending.clear()
		_correction = Vector2.ZERO
		return
	var keep := clampi(sequence-ack,0,_pending.size())
	while _pending.size() > keep: _pending.pop_front()
	for motion in _pending: _advance(pawn,motion)
	var target := pawn.global_position
	last_error = displayed.distance_to(target)
	_correction = Vector2.ZERO
	# Smooth ordinary timing jitter, snap on pushes, teleports and respawns.
	if last_error > 0.05 and last_error <= 36:
		_advance(pawn,displayed-target)
		_correction = target-pawn.global_position
