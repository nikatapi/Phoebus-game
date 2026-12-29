class_name SteerPads
extends Node2D
## Two hold-to-steer panels, one on each side of the screen, shared by the
## steering microgames. Hold the left panel to move left, the right one to
## move right; sliding a finger across switches. A short press nudges (the
## push ramps up over RAMP seconds) so small corrections are easy. Shown
## only while playing by touch. The middle of the screen stays free for taps.

const RAMP := 0.18          # seconds from a nudge to full speed
const NUDGE := 0.3          # share of full speed at the first instant
const MIN_SHARE := 0.22     # each panel is at least this share of the width
const MAX_W := 190.0
const GOLD := Color(0.79, 0.64, 0.15)

var _touches := {}          # finger index -> -1 or 1
var _held_t := 0.0
var _last_dir := 0
var _left := Rect2()
var _right := Rect2()

func _ready() -> void:
	z_index = 50
	InputSetup.device_changed.connect(func(_d): _refresh())
	_refresh()

## Fit the panels between the screen edges and the handheld body.
func set_body(body: Rect2) -> void:
	var safe := Screen.safe_rect(get_viewport())
	var gap := body.position.x - safe.position.x - 12.0
	var w := clampf(maxf(gap, safe.size.x * MIN_SHARE), 60.0, MAX_W)
	var top := safe.position.y + safe.size.y * 0.16
	var h := safe.end.y - 8.0 - top
	_left = Rect2(safe.position.x + 6.0, top, w, h)
	_right = Rect2(safe.end.x - 6.0 - w, top, w, h)
	queue_redraw()

func left_rect() -> Rect2:
	return _left

func right_rect() -> Rect2:
	return _right

## True if a touch at `pos` belongs to a panel (the full height of its column).
func has_point(pos: Vector2) -> bool:
	return _side(pos) != 0

func _side(pos: Vector2) -> int:
	if pos.x <= _left.end.x:
		return -1
	if pos.x >= _right.position.x:
		return 1
	return 0

## Steering in -1..1, ramped so a quick press only nudges.
func dir() -> float:
	var d := 0
	for s in _touches.values():
		d += int(s)
	d = clampi(d, -1, 1)
	if d == 0:
		return 0.0
	return float(d) * clampf(NUDGE + (1.0 - NUDGE) * _held_t / RAMP, 0.0, 1.0)

func _process(delta: float) -> void:
	var d := int(signf(dir()))
	if d != _last_dir:
		_held_t = 0.0
		_last_dir = d
		queue_redraw()
	elif d != 0:
		_held_t += delta

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		print("PADDBG touch at %s pressed=%s side=%d" % [t.position, t.pressed, _side(t.position)])
		if t.pressed and _side(t.position) != 0:
			_touches[t.index] = _side(t.position)
		else:
			_touches.erase(t.index)
		queue_redraw()
	elif event is InputEventScreenDrag:
		var g := event as InputEventScreenDrag
		if _touches.has(g.index):
			var s := _side(g.position)
			if s == 0:
				_touches.erase(g.index)
			else:
				_touches[g.index] = s
			queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_touches.clear()

func _refresh() -> void:
	visible = InputSetup.device == "touch"
	queue_redraw()

func _draw() -> void:
	var d := int(signf(dir()))
	_panel(_left, -1, d == -1)
	_panel(_right, 1, d == 1)

func _panel(r: Rect2, side: int, on: bool) -> void:
	if r.size.x <= 0.0:
		return
	draw_rect(r, Color(0.08, 0.05, 0.06, 0.55 if on else 0.35))
	draw_rect(r, Color(1.0, 0.85, 0.4, 0.22 if on else 0.06))
	draw_rect(r.grow(-1.0), Color(GOLD, 0.95 if on else 0.55), false, 2.0)
	var c := r.get_center()
	var k := 10.0 if r.size.x > 90.0 else 7.0
	var ink := Color(1.0, 0.92, 0.7, 1.0 if on else 0.7)
	for i in 2: # double chevron pointing the way it steers
		var x := c.x + side * (i * k * 1.1 - k * 0.55)
		var pts := PackedVector2Array([
			Vector2(x - side * k, c.y - k * 1.6),
			Vector2(x + side * k * 0.4, c.y),
			Vector2(x - side * k, c.y + k * 1.6)])
		draw_polyline(pts, ink, 4.0 if on else 3.0)
