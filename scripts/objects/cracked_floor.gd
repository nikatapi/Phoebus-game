class_name CrackedFloor
extends StaticBody2D
## A cracked slab lid, broken only by Taurus's Ground Pound (the player calls
## pound()). Drawn with the level's own slab tile and crack lines over it,
## so it fits every world's palette.

const CRACK := Color("1a1012")
const GLOW := Color("ffd25a")

var size := Vector2(64, 12)
var art: Texture2D

func _ready() -> void:
	add_to_group("cracked_floor")
	collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = size / 2.0
	add_child(shape)

func pound() -> void:
	collision_layer = 0 # gone at once, so the pound carries on through
	Fx.puff(position + Vector2(size.x / 2.0, size.y / 2.0), 8, size.x / 2.0)
	Fx.shake(3.0, 0.16)
	queue_free()

func _draw() -> void:
	if art:
		draw_texture_rect(art, Rect2(Vector2.ZERO, size), true)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color("4a3a40"))
	# a zigzag crack along the slab, with branches and a faint warm glow
	var pts := PackedVector2Array()
	var x := 2.0
	var k := 0
	while x < size.x - 2.0:
		pts.append(Vector2(x, 3.0 + (k % 2) * 6.0))
		x += 6.0
		k += 1
	pts.append(Vector2(size.x - 2.0, 6.0))
	draw_polyline(pts, GLOW * Color(1, 1, 1, 0.35), 3.0)
	draw_polyline(pts, CRACK, 1.0)
	for i in range(1, pts.size() - 1, 3):
		draw_line(pts[i], pts[i] + Vector2(3, 4 if pts[i].y < 6.0 else -4), CRACK, 1.0)
