@tool
extends RefCounted

# Use the original alpha and pivot. The lower rows stay behind the grip and fingers.
static func update(body: Sprite2D, front: Sprite2D, weapon: GunDefinition) -> void:
	var cover := front.get_node_or_null("HeadCover") as Sprite2D
	if cover == null:
		cover = Sprite2D.new()
		cover.name = "HeadCover"
		cover.show_behind_parent = true
		cover.region_enabled = true
		front.add_child(cover)
	cover.visible = body.texture != null and weapon != null and weapon.gun_type != GunDefinition.GunType.PISTOL
	if cover.visible:
		var dims := body.texture.get_size()
		var center := dims * 0.5
		cover.texture = body.texture
		cover.region_rect = Rect2(center - Vector2(8, 12), Vector2(16, 17))
		cover.position = body.position - front.position + Vector2(0, -3.5)
