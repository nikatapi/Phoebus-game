class_name Sheets
extends RefCounted
## Builds AnimatedSprite2D nodes from sprite sheets made by tools/sprites/.
## Sheet layout: one animation per row, frames left to right, fixed cell size.

## anims: [[name, frame_count, fps, loop], ...] in sheet row order.
## feet_origin: true puts the node origin at the bottom-centre of the cell
## (characters standing on the ground); false centres the cell (pickups,
## projectiles).
static func sprite(sheet: Texture2D, cell: Vector2i, anims: Array, feet_origin := true) -> AnimatedSprite2D:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for row in anims.size():
		var a: Array = anims[row]
		var anim_name: String = a[0]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, float(a[2]))
		frames.set_animation_loop(anim_name, bool(a[3]))
		for col in int(a[1]):
			var t := AtlasTexture.new()
			t.atlas = sheet
			t.region = Rect2(col * cell.x, row * cell.y, cell.x, cell.y)
			frames.add_frame(anim_name, t)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	if feet_origin:
		s.centered = false
		s.offset = Vector2(-cell.x / 2.0, -cell.y)
	s.play(String(anims[0][0]))
	return s
