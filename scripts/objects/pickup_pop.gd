class_name PickupPop
extends Node2D
## Short pickup feedback: an expanding sparkle ring and a rising label.

const LIFE := 0.7
var text := "+1"
var color := Color("ffd25a")
var _t := 0.0

func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var k := _t / LIFE
	var a := 1.0 - k
	draw_arc(Vector2.ZERO, 4.0 + 14.0 * k, 0, TAU, 16, Color(color, a), 2.0)
	for i in 6: # sparks
		var dir := Vector2.from_angle(TAU * i / 6.0 + 0.3)
		draw_rect(Rect2((dir * (6.0 + 16.0 * k)).round(), Vector2(2, 2)), Color(1, 1, 1, a))
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var at := Vector2(-w / 2.0, -14.0 - 16.0 * k).round()
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color(0.1, 0.06, 0.07, a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 0.95, 0.85, a))
