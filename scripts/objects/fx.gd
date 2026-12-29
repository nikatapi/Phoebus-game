class_name Fx
extends RefCounted
## Playful motion effects shared by the levels: dust puffs, confetti bursts
## and screen shake. Effects are added to the current scene (not to the
## node that caused them) so they outlive an enemy that just died.

const CONFETTI := [Color("ff5a8c"), Color("5ae6d2"), Color("ffdc5a"), Color("a078ff"), Color("ffffff")]
const DUST := Color(1.0, 0.94, 0.9, 0.85)

static func _host() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.current_scene if tree else null

## Soft round dust puffs at `pos` (feet height), drifting outward.
static func puff(pos: Vector2, count := 3, spread := 10.0) -> void:
	var host := _host()
	if host == null:
		return
	var p := _Puff.new()
	p.global_position = pos
	for i in count:
		var side := -1.0 if i % 2 == 0 else 1.0
		var k := float(i / 2 + 1)
		p.bits.append([Vector2(side * spread * 0.4 * k, 0.0), Vector2(side * (26.0 + 10.0 * k), -10.0 * k), 3.0 + k])
	host.add_child(p)

## A burst of colored confetti from `pos`, falling under gravity.
static func confetti(pos: Vector2, count := 22, colors: Array = CONFETTI) -> void:
	var host := _host()
	if host == null:
		return
	var c := _Confetti.new()
	c.global_position = pos
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in count:
		var a := rng.randf_range(-PI * 0.95, -PI * 0.05)
		var v := Vector2(cos(a), sin(a)) * rng.randf_range(60.0, 150.0)
		c.bits.append([Vector2.ZERO, v, colors[rng.randi() % colors.size()], rng.randf_range(0.0, TAU)])
	host.add_child(c)

## Shake the active camera: `amount` px, fading over `time` seconds.
static func shake(amount := 2.5, time := 0.15) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var cam := tree.root.get_camera_2d()
	if cam == null:
		return
	var s := cam.get_node_or_null("FxShake") as _Shake
	if s == null:
		s = _Shake.new()
		s.name = "FxShake"
		cam.add_child(s)
	s.start(amount, time)

class _Puff extends Node2D:
	const LIFE := 0.35
	var bits: Array = [] # [offset, velocity, radius]
	var _t := 0.0

	func _ready() -> void:
		add_to_group("fx")
		z_index = 5

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			queue_free()
			return
		for b in bits:
			b[0] += (b[1] as Vector2) * delta
			b[1] *= 0.9
		queue_redraw()

	func _draw() -> void:
		var k := _t / LIFE
		for b in bits:
			draw_circle(b[0], float(b[2]) * (0.6 + 0.6 * k), Color(DUST, DUST.a * (1.0 - k)))

class _Confetti extends Node2D:
	const LIFE := 0.9
	const GRAV := 320.0
	var bits: Array = [] # [offset, velocity, color, spin]
	var _t := 0.0

	func _ready() -> void:
		add_to_group("fx")
		add_to_group("fx_confetti")
		z_index = 6

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			queue_free()
			return
		for b in bits:
			b[1] = (b[1] as Vector2) * 0.97 + Vector2(0, GRAV * delta)
			b[0] += (b[1] as Vector2) * delta
			b[3] += delta * 10.0
		queue_redraw()

	func _draw() -> void:
		var fade := clampf((LIFE - _t) / 0.3, 0.0, 1.0)
		for b in bits:
			var w := 3.0 * absf(cos(float(b[3]))) + 1.0 # flips as it tumbles
			draw_rect(Rect2((b[0] as Vector2) - Vector2(w / 2.0, 1.0), Vector2(w, 2.0)), Color(b[2], fade))

class _Shake extends Node:
	var _amount := 0.0
	var _time := 0.0
	var _left := 0.0

	func start(amount: float, time: float) -> void:
		if amount >= _amount * (_left / maxf(_time, 0.001)):
			_amount = amount
			_time = time
			_left = time

	func _process(delta: float) -> void:
		var cam := get_parent() as Camera2D
		if cam == null:
			return
		if _left <= 0.0:
			cam.offset = Vector2.ZERO
			return
		_left -= delta
		var k := _amount * clampf(_left / _time, 0.0, 1.0)
		cam.offset = Vector2(randf_range(-k, k), randf_range(-k, k)).round()
