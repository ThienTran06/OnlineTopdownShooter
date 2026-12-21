class_name ItemWheel
extends Control

signal chosen(index: int)
signal dropped(index: int, single: bool)

const Style := preload("res://game/ui/hud_style.gd")
const Glyph := preload("res://game/ui/hud_icon.gd")
const INNER := 55.0
const OUTER := 150.0

var box: ConsumableBox
var is_open := false
var _glyph := 2
var _grabbed := -1
var _shift := false
var _hover := -1


func open(items: ConsumableBox, slot := 3) -> void:
	is_open = true
	_glyph = 2 if slot == 3 else 3
	box = items
	_grabbed = -1
	_hover = -1
	Style.reveal(self, true)
	queue_redraw()


func close() -> void:
	_grabbed = -1
	is_open = false
	Style.reveal(self, false)


func _process(_delta: float) -> void:
	if is_open and box != null:
		var hover := _slot_at(get_local_mouse_position() - size / 2.0)
		if hover != _hover or _grabbed >= 0:
			_hover = hover
			queue_redraw()


func handle_button(event: InputEventMouseButton) -> void:
	var point := get_local_mouse_position() - size / 2.0
	if event.pressed:
		_grabbed = _slot_at(point)
		_shift = event.shift_pressed
	elif _grabbed >= 0:
		var from := _grabbed
		_grabbed = -1
		if event.canceled or box.item_at(from) == null:
			return
		if point.length() > OUTER + 18.0:
			dropped.emit(from, _shift)
		elif _slot_at(point) == from:
			chosen.emit(from)
	queue_redraw()


func _slot_at(point: Vector2) -> int:
	if point.length() < INNER or point.length() > OUTER + 10.0:
		return -1
	var angle := fposmod(point.angle() + PI / 2.0, TAU)
	return posmod(roundi(angle * box.slots.size() / TAU), box.slots.size())


func _draw() -> void:
	if box == null:
		return
	var center := size / 2.0
	var step := TAU / box.slots.size()
	var font := preload("res://assets/Chosen assets from raw assets and gen assets/UI/BeVietnamPro/BeVietnamPro-Medium.ttf")
	draw_circle(center, INNER - 3.0, Color(Style.INK, 0.91))
	for index in box.slots.size():
		var angle := -PI / 2.0 + index * step
		var item := box.item_at(index)
		var tint := Style.tint(item)
		var active := index == box.selected and item != null
		var hovered := index == _hover
		var radius := OUTER + (9.0 if hovered else 0.0)
		var polygon := PackedVector2Array()
		for side in 2:
			for point in 13:
				var factor := point / 12.0
				if side == 1:
					factor = 1.0 - factor
				var dir := Vector2.from_angle(angle + (step * 0.44) * (2.0 * factor - 1.0))
				polygon.append(center + dir * (radius if side == 0 else INNER))
		draw_colored_polygon(polygon, Style.fill(item, active or hovered))
		polygon.append(polygon[0])
		draw_polyline(polygon, Color(tint, 1.0 if active or hovered else 0.68 if item else 0.33), 2.0 if active else 1.2, true)
		if active:
			draw_arc(center, radius - 6.0, angle - 0.12, angle + 0.12, 12, Color.WHITE, 3.0, true)
		var icon_center := center + Vector2.from_angle(angle) * (INNER + radius) / 2.0
		if item == null:
			Glyph.draw_placeholder(self, _glyph, icon_center, Color(Style.EMPTY, 0.65))
		else:
			if item.inventory_icon != null:
				var icon_size := item.inventory_icon.get_size()
				icon_size *= (41.0 if hovered else 35.0) / maxf(icon_size.x, icon_size.y)
				var sprite_tint := (item as GrenadeDefinition).art_tint if item is GrenadeDefinition else Color.WHITE
				draw_texture_rect(item.inventory_icon, Rect2(icon_center - icon_size / 2.0 - Vector2(0, 5), icon_size), false, sprite_tint)
			else:
				draw_string(font, icon_center + Vector2(-40, 0), item.display_name.get_slice(" ", 0), HORIZONTAL_ALIGNMENT_CENTER, 80, 14)
			draw_string(font, icon_center + Vector2(-25, 26), "×%d" % box.count_at(index), HORIZONTAL_ALIGNMENT_CENTER, 50, 14, tint)
	var name_label := "ĐÃ CHỌN" if box.selected_item() != null else "ĐÓNG"
	draw_string(font, center + Vector2(-50, 0), name_label, HORIZONTAL_ALIGNMENT_CENTER, 100, 13, Color("#d2e7ef"))
	draw_string(font, center + Vector2(-50, 17), Style.item_name(box.selected_item()).get_slice(" · ", 0).left(12) if box.selected_item() != null else "Chuột phải", HORIZONTAL_ALIGNMENT_CENTER, 100, 11, Style.EMPTY)
	var hovered_item := box.item_at(_hover)
	if hovered_item != null:
		var baseline := center + Vector2(-170, OUTER + 39)
		draw_string_outline(font, baseline, hovered_item.display_name, HORIZONTAL_ALIGNMENT_CENTER, 340, 16, 5, Style.INK)
		draw_string(font, baseline, hovered_item.display_name, HORIZONTAL_ALIGNMENT_CENTER, 340, 16, Style.tint(hovered_item))
	if _grabbed >= 0 and box.item_at(_grabbed) != null:
		var mouse := get_local_mouse_position()
		var item := box.item_at(_grabbed)
		draw_circle(mouse, 22, Style.fill(item, true))
		if item.inventory_icon:
			draw_texture_rect(item.inventory_icon, Rect2(mouse - Vector2(16, 16), Vector2(32, 32)), false)
		var count := 1 if _shift else box.count_at(_grabbed)
		draw_string_outline(font, mouse + Vector2(18, 10), "×%d" % count, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Style.INK)
		draw_string(font, mouse + Vector2(18, 10), "×%d" % count, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Style.tint(item))
