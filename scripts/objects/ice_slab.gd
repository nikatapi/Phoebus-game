class_name IceSlab
extends StaticBody2D
## A slab of ice that Frost Pour freezes on a water surface. Solid for a few
## seconds, flickers as it starts to crack, then shatters.

const SIZE := Vector2(48, 8)
const LIFE := 4.5
const ICE := Color("bfefff")
const ICE_D := Color("6ab8e0")
const SHINE := Color("ffffff")

var life := LIFE
var _t := 0.0

func _ready() -> void:
	add_to_group("ice_slab")
	collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = SIZE
	shape.shape = rect
	shape.position = Vector2(0, SIZE.y / 2.0)
	add_child(shape)
	scale = Vector2(0.3, 1.0)
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.12)

func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		Fx.puff(position + Vector2(0, 4), 6, SIZE.x / 2.0)
		Sfx.play("ice_break")
		queue_free()
		return
	visible = _t < life - 1.0 or fmod(_t, 0.16) < 0.1
	queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2(-SIZE.x / 2.0, 0), SIZE)
	draw_rect(r, ICE_D)
	draw_rect(Rect2(r.position + Vector2(1, 0), Vector2(r.size.x - 2, 4)), ICE)
	draw_line(r.position + Vector2(4, 1), r.position + Vector2(14, 1), SHINE, 1.0)
	draw_line(r.position + Vector2(30, 2), r.position + Vector2(36, 2), SHINE, 1.0)
	if _t > life - 1.5: # cracks spread before it goes
		draw_line(r.position + Vector2(18, 0), r.position + Vector2(24, 7), ICE_D.darkened(0.4), 1.0)
		draw_line(r.position + Vector2(32, 0), r.position + Vector2(27, 7), ICE_D.darkened(0.4), 1.0)
