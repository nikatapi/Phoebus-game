class_name GothicBackdrop
extends ParallaxBackground
## Procedural gothic backdrop: blood-red dusk sky, distant cathedral,
## ruined towers and dead trees on parallax layers.
##
## Every silhouette layer draws its own rolling ground from its horizon
## down far below the screen, and each silhouette is rooted on that ground,
## so nothing can float when the camera moves vertically.

const SKY_TOP := Color("3b1a1f")
const SKY_HORIZON := Color("b8604f")
const FAR := Color("7a3b38")   # cathedral, hazy
const MID := Color("4a2326")   # ruins
const NEAR := Color("221214")  # dead trees
const WIDTH := 1400.0          # mirroring period; hills repeat seamlessly over it
const GROUND_DEPTH := 2000.0
const VERTICAL_PARALLAX := 0.15

func _ready() -> void:
	layer = -10
	_add_layer(0.0, _Sky.new(), 0.0)
	_add_layer(0.12, _Cathedral.new(), WIDTH)
	_add_layer(0.3, _Ruins.new(), WIDTH)
	_add_layer(0.55, _Trees.new(), WIDTH)

func _add_layer(scale: float, art: Node2D, mirror: float) -> void:
	var l := ParallaxLayer.new()
	l.motion_scale = Vector2(scale, scale * VERTICAL_PARALLAX)
	if mirror > 0.0:
		l.motion_mirroring = Vector2(mirror, 0)
	l.add_child(art)
	add_child(l)

## Seamless rolling horizon: periods divide WIDTH exactly.
static func hill_y(x: float, base: float, amp: float, seed: float) -> float:
	return base + amp * sin(TAU * x / WIDTH * 2.0 + seed) \
		+ amp * 0.5 * sin(TAU * x / WIDTH * 5.0 + seed * 2.3)

static func draw_ground(ci: CanvasItem, base: float, amp: float, seed: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var step := 20.0
	var x := 0.0
	while x <= WIDTH:
		pts.append(Vector2(x, GothicBackdrop.hill_y(x, base, amp, seed)))
		x += step
	pts.append(Vector2(WIDTH, base + GROUND_DEPTH))
	pts.append(Vector2(0, base + GROUND_DEPTH))
	ci.draw_colored_polygon(pts, col)

class _Sky extends Node2D:
	func _draw() -> void:
		# Fixed to the screen (motion_scale 0): cover the viewport.
		var r := Rect2(-200, -600, 1400, 1200)
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y),
			r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([SKY_TOP, SKY_TOP, SKY_HORIZON, SKY_HORIZON]))
		draw_circle(Vector2(420, 40), 60.0, Color(1.0, 0.75, 0.6, 0.12)) # sun haze
		draw_circle(Vector2(420, 40), 22.0, Color(1.0, 0.85, 0.7, 0.25))

class _Cathedral extends Node2D:
	const BASE := 45.0
	func _draw() -> void:
		GothicBackdrop.draw_ground(self, BASE, 4.0, 0.4, FAR)
		for x0 in [80.0, 820.0]:
			var base: float = maxf(GothicBackdrop.hill_y(x0, BASE, 4.0, 0.4), GothicBackdrop.hill_y(x0 + 180.0, BASE, 4.0, 0.4)) + 4.0
			draw_rect(Rect2(x0, base - 120, 180, 120), FAR)
			for i in 5: # spires
				var sx: float = x0 + 10 + i * 40
				var h := 70.0 if i == 2 else 40.0
				draw_rect(Rect2(sx, base - 120 - h * 0.6, 14, h * 0.6), FAR)
				draw_colored_polygon(PackedVector2Array([Vector2(sx - 2, base - 120 - h * 0.6),
					Vector2(sx + 16, base - 120 - h * 0.6), Vector2(sx + 7, base - 120 - h * 1.4)]), FAR)
			draw_circle(Vector2(x0 + 90, base - 85), 16.0, FAR.lightened(0.15)) # rose window
			draw_circle(Vector2(x0 + 90, base - 85), 10.0, FAR)

class _Ruins extends Node2D:
	const BASE := 65.0
	func _draw() -> void:
		GothicBackdrop.draw_ground(self, BASE, 6.0, 1.7, MID)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 6:
			var x := 60.0 + i * 230.0 + rng.randf_range(-30, 30)
			var w := rng.randf_range(40, 80)
			var h := rng.randf_range(90, 180)
			# sink the footing below the lowest hill point under the tower
			var base := maxf(GothicBackdrop.hill_y(x, BASE, 6.0, 1.7), GothicBackdrop.hill_y(x + w, BASE, 6.0, 1.7)) + 3.0
			var pts := PackedVector2Array([Vector2(x, base), Vector2(x, base - h)])
			var steps := 4 # jagged broken top
			for s in steps + 1:
				pts.append(Vector2(x + w * s / steps, base - h + rng.randf_range(-25, 15)))
			pts.append(Vector2(x + w, base))
			draw_colored_polygon(pts, MID)
			draw_rect(Rect2(x + w * 0.35, base - h * 0.6, w * 0.3, h * 0.3), MID.darkened(0.3)) # arch hole

class _Trees extends Node2D:
	const BASE := 85.0
	func _draw() -> void:
		GothicBackdrop.draw_ground(self, BASE, 5.0, 3.1, NEAR)
		var rng := RandomNumberGenerator.new()
		rng.seed = 21
		for i in 7:
			var x := 40.0 + i * 200.0 + rng.randf_range(-40, 40)
			var root := GothicBackdrop.hill_y(x, BASE, 5.0, 3.1) + 3.0 # roots sit in the ground
			# flared trunk base so the tree visibly grows out of the hill
			draw_colored_polygon(PackedVector2Array([Vector2(x - 6, root), Vector2(x - 1.5, root - 8),
				Vector2(x + 1.5, root - 8), Vector2(x + 6, root)]), NEAR)
			_branch(Vector2(x, root), -PI / 2 + rng.randf_range(-0.15, 0.15), rng.randf_range(45, 70), 4.0, 6, rng)

	func _branch(from: Vector2, angle: float, length: float, width: float, depth: int, rng: RandomNumberGenerator) -> void:
		var to := from + Vector2.from_angle(angle) * length
		draw_line(from, to, NEAR, maxf(width, 1.0))
		if depth <= 0:
			return
		var n := 2 if rng.randf() < 0.7 else 3
		for k in n:
			var a := angle + rng.randf_range(-0.8, 0.8)
			_branch(to, a, length * rng.randf_range(0.55, 0.75), width * 0.65, depth - 1, rng)
