extends SubViewport
## One native-resolution copy of an expensive resting icon. During a pulse
## or a score animation the owner paints directly, with no extra frame delay.
var widget: Control
var _loadout: Control
var _slot: Control
var surface := Control.new()
var copy := Sprite2D.new()
var _last: Array = []
var _waiting := false
const PAD := Vector2(6, 6)
static var _material: ShaderMaterial


static func install(target: Control, paint: Callable, loadout: Control = null, slot: Control = null) -> void:
	if not OS.has_feature("web") or Engine.is_editor_hint():
		return
	var cache := new()
	cache.widget = target
	cache._loadout = loadout
	cache._slot = slot
	cache.transparent_bg = true
	cache.disable_3d = true
	cache.gui_disable_input = true
	cache.render_target_update_mode = SubViewport.UPDATE_DISABLED
	target.add_child(cache)
	cache.add_child(cache.surface)
	cache.surface.position = PAD
	cache.surface.draw.connect(paint.bind(cache.surface))
	if _material == null:
		# The transparent render target already contains the inherited tint
		# of each individual stroke. Do not multiply by that tint twice.
		_material = ShaderMaterial.new()
		_material.shader = Shader.new()
		_material.shader.code = """shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
void fragment() { COLOR = texture(TEXTURE, UV); }
"""
	cache.copy.material = _material
	cache.copy.centered = false
	cache.copy.position = -PAD
	cache.copy.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cache.copy.texture = cache.get_texture()
	cache.copy.hide()
	target.add_child(cache.copy)


func _process(_delta: float) -> void:
	if not widget.is_visible_in_tree() or widget.size.x <= 0.0 or widget.size.y <= 0.0:
		return
	var xf := widget.get_global_transform_with_canvas()
	var live := not xf.get_scale().is_equal_approx(Vector2.ONE) or not is_zero_approx(xf.get_rotation())
	# Match the main canvas pixel grid even when a 1280x720 layout is shown
	# in a smaller iframe or expanded to a high-density fullscreen display.
	var stretch := widget.get_viewport().get_stretch_transform()
	var density := stretch.get_scale()
	if density.x <= 0.0 or density.y <= 0.0:
		return
	var origin := stretch * xf.origin
	var phase := origin - origin.round()
	var tint := widget.self_modulate * widget.modulate
	if _loadout != null:
		tint *= _loadout.modulate * _slot.modulate
	var key := [ArenaText.current, widget.size, tint, widget.cache_state(), density, phase]
	if live or key != _last or key[3] == null:
		_last = [] if live else key
		_waiting = not live and key[3] != null
		if copy.visible:
			copy.hide()
			widget.cached = false
			widget.queue_redraw()
	elif _waiting:
		_waiting = false
		size = Vector2i((widget.size * density).ceil() + PAD * 2.0)
		oversampling_override = maxf(1.0, density.y)
		surface.scale = density
		surface.modulate = tint
		surface.position = PAD + phase
		copy.scale = Vector2.ONE / density
		copy.position = -surface.position / density
		surface.queue_redraw()
		render_target_update_mode = SubViewport.UPDATE_ONCE
		copy.show()
		widget.cached = true
		widget.queue_redraw()
