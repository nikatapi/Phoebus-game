class_name Screen
extends RefCounted
## Screen geometry for UI that adapts to any aspect ratio.
## The project stretches with aspect "expand": 640x360 is the minimum view,
## and wider or taller screens see more. UI anchors to the visible rect,
## shrunk to the display safe area (notches, rounded corners) on mobile.

const MIN_SIZE := Vector2(640, 360)

static func visible_size(vp: Viewport) -> Vector2:
	return vp.get_visible_rect().size

## Safe rect in viewport (canvas) coordinates.
static func safe_rect(vp: Viewport) -> Rect2:
	var full := Rect2(Vector2.ZERO, visible_size(vp))
	if not OS.has_feature("mobile"):
		return full
	var win := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if win.x <= 0.0 or win.y <= 0.0 or safe.size.x <= 0:
		return full
	var k := full.size / win
	var r := Rect2(Vector2(safe.position) * k, Vector2(safe.size) * k)
	r = r.intersection(full)
	return r if r.size.x > full.size.x * 0.5 else full
