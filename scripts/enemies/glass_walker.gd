class_name GlassWalker
extends Walker
## Shattered Tumbler (Drowned Crypt): a broken water glass on shard legs.
## Patrols like the Syringe Stalker but slower, takes two hits, and bursts into
## glass shards and a splash when it breaks.

const GLASS_SHEET := preload("res://assets/sprites/tumbler.png")
const SHARD := Color("cfe4ee")
const WATER := Color("3f86c0")

func _init() -> void:
	max_hp = 2
	body_size = Vector2(12, 16)
	walk_speed = 26.0

func _make_sprite() -> AnimatedSprite2D:
	return Sheets.sprite(GLASS_SHEET, Vector2i(18, 22), [["walk", 4, 6, true]])

func _die() -> void:
	var burst := Shatter.new()
	burst.position = global_position + Vector2(0, -8)
	get_parent().add_child(burst)
	super()

## Shards and droplets flung outward, falling under gravity.
class Shatter extends Node2D:
	var _bits: Array = [] # [pos, vel, color]
	var _t := 0.0

	func _ready() -> void:
		for i in 12:
			var a := randf_range(PI * 1.05, PI * 1.95)
			var v := Vector2.from_angle(a) * randf_range(50, 120)
			_bits.append([Vector2.ZERO, v, GlassWalker.SHARD if i % 2 == 0 else GlassWalker.WATER])

	func _process(delta: float) -> void:
		_t += delta
		if _t > 0.6:
			queue_free()
			return
		for b in _bits:
			b[1].y += 400.0 * delta
			b[0] += b[1] * delta
		queue_redraw()

	func _draw() -> void:
		for b in _bits:
			draw_rect(Rect2((b[0] as Vector2).round(), Vector2(2, 2)), Color(b[2] as Color, 1.0 - _t / 0.6))
