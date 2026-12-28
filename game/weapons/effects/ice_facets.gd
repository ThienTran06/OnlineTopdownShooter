extends Node2D

const EffectView := preload("res://game/weapons/effects/effect_view.gd")


# During the stable part of a cast only the star highlights change.
# Keep them inside the same clipped parent as the solid facets.
var _shine_layer := Node2D.new()
var _gems := PackedVector2Array()
var _rim := 0.0
var _stable := false


func _ready() -> void:
	_shine_layer.name = "Highlights"
	add_child(_shine_layer)
	_shine_layer.draw.connect(_draw_highlights)


func refresh() -> void:
	var wall := get_parent()
	if not EffectView.intersects(self, wall._size.length()):
		_stable = false
		return
	var steady: bool = wall._elapsed >= 0.65 and wall.seconds_left() >= 0.55
	if not steady or not _stable:
		queue_redraw()
	_stable = steady
	_shine_layer.queue_redraw()


func _draw_highlights() -> void:
	var elapsed: float = get_parent()._elapsed
	for i in _gems.size():
		var u := (i + 0.5) / _gems.size()
		var shine := pow(maxf(0.0, cos(elapsed * 3.0 - u * 5.0)), 7)
		for axis: Vector2 in [Vector2.UP, Vector2.RIGHT]:
			var offset := axis * _rim * 3.0
			_shine_layer.draw_line(_gems[i] - offset, _gems[i] + offset, Color(Color.WHITE, shine), _rim * 0.8)


# Preserve the original triangulation and gradient of each irregular facet.
# Primitive triangles share the canvas batch instead of separate polygon buffers.
func _facet(points: PackedVector2Array, colors: PackedColorArray) -> void:
	if points.size() == 3:
		draw_primitive(points, colors, PackedVector2Array())
		return
	var indices := Geometry2D.triangulate_polygon(points)
	for k in range(0, indices.size(), 3):
		var a := indices[k]
		var b := indices[k + 1]
		var c := indices[k + 2]
		var ink := colors if colors.size() == 1 else PackedColorArray([colors[a], colors[b], colors[c]])
		draw_primitive(PackedVector2Array([points[a], points[b], points[c]]), ink, PackedVector2Array())


# Freeze from the middle. The footprint stays solid and readable for the entire cast.
func _draw() -> void:
	var _size: Vector2 = get_parent()._size
	var _elapsed: float = get_parent()._elapsed
	var h := _size.y
	var count := clampi(roundi(_size.x / h * 1.23), 3, 21)
	var w := _size.x / count
	var end := 1.0 - smoothstep(0.0,0.53,get_parent().seconds_left())
	var rim := minf(w,h)*.045
	_rim = rim
	_gems.resize(count)
	draw_set_transform(-_size*.5)
	draw_rect(Rect2(Vector2.ZERO,_size),Color("#0c3151"))
	draw_rect(Rect2(Vector2.ZERO,_size),Color("#a3f9ff"),false,rim)
	# Shared seam endpoints keep the slabs aligned at any rotation.
	var a := Vector2(rim, rim)
	var d := Vector2(rim, h-rim)
	for i in count:
		var u := (i+.5)/count
		var shift := w * sin(i*4.35+1.8)*.135
		var b := Vector2(w*(i+1)+shift,rim)
		var c := Vector2(w*(i+1)-shift,h-rim)
		if i==count-1:
			b.x = _size.x-rim
			c.x = b.x
		var birth := _elapsed-absf(u-.5)*.32
		var rise := smoothstep(0,.21,birth)
		var pulse := sin(rise*PI)
		var mid := (a+b+c+d)*.25
		var center := mid + Vector2(w*.12*sin(7.8*i), h*(.07*cos(2.7*i)-.085))
		var inset := .22+.40*(1.-rise)+end*.08
		var aa := a.lerp(center,inset)
		var bb := b.lerp(center,inset+.03)
		var cc := c.lerp(center,inset+.22)
		var dd := d.lerp(center,inset+.22)
		var top := aa.lerp(bb,.42+.16*sin(i))
		var bottom := dd.lerp(cc,.49+.17*cos(i*5.))
		var dark := Color("#154b97").lerp(Color("#2999cd"),rise*.5)
		var pale := Color("#e0ffff")
		var ice := Color("#44b5e9").lerp(Color("#71ecf7"),.43+.42*cos(i*3.5))
		_facet([a,b,bb,aa],[pale,pale,ice,ice])
		_facet([a,aa,dd,d],[ice,pale,ice,dark])
		_facet([c,cc,bb,b],[Color("#153777"),ice,pale,dark])
		_facet([d,dd,cc,c],[Color("#081d52"),dark,ice,Color("#082860")])
		_facet([dd,dd.lerp(d,.84),bottom.lerp(c,.3),bottom],[Color("#508edf99")])
		_facet([aa,top,center,dd],[pale,ice,Color("#3f88d7"),ice])
		_facet([top,bb,cc,center],[pale,Color("#99faff"),ice,pale])
		_facet([dd,center,cc],[Color("#3271c9"),pale,ice])
		draw_polyline([dd,aa,bb],pale,rim*.86,true)
		draw_polyline([dd,cc],Color("#a6fbff"),rim*.72,true)
		if pulse>0:
			draw_primitive([a,b,c,d],[Color(pale,pulse*.82)],[])
		var crack := cc.lerp(bb,.4)
		var fork := center.lerp(crack,.52)
		draw_polyline([crack,fork,fork.lerp(cc,.28),center],Color(pale,.5+.5*end),rim*.48,true)
		if end>0:
			draw_polyline([center,top.lerp(aa,.5),a],Color(pale,end),rim*.68,true)
			draw_polyline([fork,bottom.lerp(fork,.25),dd],Color(pale,end),rim*.6,true)
		_gems[i] = top.lerp(dd, .25) - _size * .5
		draw_polyline([d,a,b,c,d],Color("#124d92"),rim*.55,true)
		if birth>0 and birth<.46 or end>0:
			var phase := end if end>0 else birth/.46
			for s: int in [-1,1]:
				var offset := Vector2(sin(i*4.2+s)*w*.43,s*h*(.28+.53*phase))
				var peak := mid+offset
				var v := offset.normalized()*sin(PI*phase)*h*.145
				if v.length()>0.1:
					_facet([peak+v,peak+v.orthogonal()*.4,peak-v,peak-v.orthogonal()*.4],[pale,ice,dark,pale])
		a=b
		d=c
	draw_set_transform(Vector2.ZERO)
