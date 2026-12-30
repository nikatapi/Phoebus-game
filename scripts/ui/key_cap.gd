class_name KeyCap
extends RefCounted
## Draws a keyboard key or pad button as a small gilded cap with its label,
## for control hints (HUD legend, prompt bubbles, the Controls screen).

const FACE := Color("2a2024")
const EDGE := Color("8a6a18")
const LIGHT := Color("c9a227")
const INK := Color("efe3c6")

## Draws the cap with its left edge at `pos.x` and vertical centre at
## `pos.y`; returns its width so callers can lay out what follows.
static func draw(ci: CanvasItem, pos: Vector2, text: String, font_size := 10) -> float:
	var font := ThemeDB.fallback_font
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var h := float(font_size) + 4.0
	var w := maxf(h, roundf(tw) + 6.0)
	var r := Rect2(Vector2(pos.x, roundf(pos.y - h / 2.0)), Vector2(w, h))
	ci.draw_rect(r.grow(1), EDGE)
	ci.draw_rect(r, FACE)
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), LIGHT)
	ci.draw_rect(Rect2(Vector2(r.position.x, r.end.y - 1), Vector2(r.size.x, 1)), Color("120c0e"))
	ci.draw_string(font, Vector2(r.position.x, r.position.y + h - 3.0), text, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, INK)
	return w
