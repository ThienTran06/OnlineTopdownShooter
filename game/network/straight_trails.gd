extends MultiMeshInstance2D
## Replica trails have flat caps. One unit trapezoid, per-shot length, rotation, width and tint.
var used := 0
var _ends: MultiMeshInstance2D
var _shots: Array[Projectile] = []

func _ready() -> void:
	set_process(_ends != null)

func _init() -> void:
	z_index = 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(0,-.125),Vector2(0,.125),Vector2(1,-.5),Vector2(1,.5)])
	var clear := Color(1,1,1,0)
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray([clear,clear,Color.WHITE,Color.WHITE])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0,1,2,2,1,3])
	var quad := ArrayMesh.new()
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.mesh = quad

# Local projectiles have a round tip. Draw the same cap in one more instanced pass.
# The tail cap is fully transparent. Helix and ribbon shots keep their actual lines.
func track(shot: Projectile) -> void:
	if _ends == null:
		_ends = MultiMeshInstance2D.new()
		add_child(_ends)
		var arc := PackedVector2Array()
		for i in 16:
			arc.append(Vector2.ZERO)
			arc.append(Vector2.from_angle(-PI/2+i*PI/16)*0.5)
			arc.append(Vector2.from_angle(-PI/2+(i+1)*PI/16)*0.5)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = arc
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		_ends.multimesh = MultiMesh.new()
		_ends.multimesh.transform_format = MultiMesh.TRANSFORM_2D
		_ends.multimesh.use_colors = true
		_ends.multimesh.mesh = mesh
		process_priority = 50
	_shots.append(shot)
	set_process(true)

func _process(_delta: float) -> void:
	if not _ends: return
	begin(_shots.size())
	if _ends.multimesh.instance_count < _shots.size():
		_ends.multimesh.instance_count = nearest_po2(_shots.size())
	for i in range(_shots.size()-1,-1,-1):
		var shot := _shots[i]
		if not is_instance_valid(shot) or shot.is_queued_for_deletion():
			_shots.remove_at(i)
			continue
		var points := shot.trail.points
		if points.size() == 2: add_trail(points,shot._definition,shot.trail.modulate.a)
	finish()
	_ends.multimesh.visible_instance_count = used
	if _shots.is_empty(): set_process(false)

func begin(maximum: int) -> void:
	used = 0
	if multimesh.instance_count < maximum:
		multimesh.instance_count = nearest_po2(maximum)

func add_trail(points: PackedVector2Array, gun: GunDefinition, fade: float) -> void:
	var d := points[1]-points[0]
	if d.is_zero_approx() or fade <= 0: return
	var tint := gun.trail_color
	tint.a *= fade
	multimesh.set_instance_transform_2d(used,Transform2D(d,d.orthogonal().normalized()*gun.trail_width,points[0]))
	multimesh.set_instance_color(used,tint)
	if _ends:
		var side := d.normalized()*gun.trail_width
		_ends.multimesh.set_instance_transform_2d(used,Transform2D(side,side.orthogonal(),points[1]))
		_ends.multimesh.set_instance_color(used,tint)
	used += 1

func finish() -> void:
	multimesh.visible_instance_count = used
