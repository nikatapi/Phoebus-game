class_name FallingPlane
extends Node2D
## A prop plane diving onto the Concert Stage. Placed at its impact point
## (global). First a red target mark blinks on the ground (WARN seconds,
## faster as it nears), then the plane dives in diagonally trailing smoke
## and explodes. The plane and the blast cost Feebus a feather; it can't be
## destroyed, only dodged, or taken on a truss above him (PlaneZone aims at
## the first surface from above). Spawned by PlaneZone.

const SHEET := preload("res://assets/stage/plane.png")
const CELL := Vector2i(40, 22)
const WARN := 0.9
const FALL := 0.85
## Dive start relative to the impact point (x mirrored by dir). Low enough
## that the whole dive is on screen: the camera shows ~140 px above the floor.
const START := Vector2(150, -190)
const HIT_R := 16.0
const BLAST_R := 26.0
const BLAST_TIME := 0.18
const LINGER := 0.6
const MARK := Color("ff3040")
const SMOKE := Color("6a6070")
const FIRE := [Color("fff0b0"), Color("ffd25a"), Color("ff8a1c"), Color("c0302a")]

var dir := 1 # 1: comes in from the left, -1: from the right
var _t := 0.0
var _sprite: AnimatedSprite2D
var _smoke: Array = [] # [local pos, age]
var _smoke_timer := 0.0
var _boomed := false

func _ready() -> void:
	z_index = 4
	_sprite = Sheets.sprite(SHEET, CELL, [["spin", 2, 16, true]], false)
	_sprite.visible = false
	_sprite.flip_v = dir < 0
	_sprite.rotation = (-_start()).angle()
	add_child(_sprite)

func _start() -> Vector2:
	return Vector2(-dir * START.x, START.y)

func _physics_process(delta: float) -> void:
	_t += delta
	for s in _smoke:
		s[1] += delta
	_smoke = _smoke.filter(func(s: Array) -> bool: return s[1] < 0.7)
	var ft := _t - WARN
	if ft >= 0.0 and ft < FALL:
		if not _sprite.visible:
			_sprite.visible = true
			Sfx.play("plane_whistle")
		_sprite.position = _start().lerp(Vector2.ZERO, ft / FALL)
		_smoke_timer -= delta
		if _smoke_timer <= 0.0:
			_smoke_timer = 0.035
			_smoke.append([_sprite.position - _start().normalized() * 12.0, 0.0])
		_hit_player(_sprite.global_position, HIT_R)
	elif ft >= FALL:
		if not _boomed:
			_boomed = true
			_sprite.visible = false
			Sfx.play("plane_crash")
		if ft < FALL + BLAST_TIME:
			_hit_player(global_position + Vector2(0, -8), BLAST_R)
		if ft > FALL + LINGER:
			queue_free()
	queue_redraw()

func _hit_player(at: Vector2, r: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p and (p.global_position + Vector2(0, -16)).distance_to(at) < r + 8.0:
		p.call("take_damage", 1, at)

func _draw() -> void:
	var ft := _t - WARN
	# target mark: flattened ring and cross, blinking faster as the plane nears
	if ft < FALL:
		var urgency := clampf(_t / (WARN + FALL), 0.0, 1.0)
		var blink := sin(_t * (10.0 + 30.0 * urgency)) > -0.2
		if blink:
			var w := 14.0 - 4.0 * urgency
			_ellipse(Vector2(0, -1), Vector2(w, 3), MARK, 1.0)
			draw_line(Vector2(-w - 3, -1), Vector2(-w + 3, -1), MARK)
			draw_line(Vector2(w - 3, -1), Vector2(w + 3, -1), MARK)
		if ft > 0.0: # growing shadow
			_ellipse(Vector2(0, -1), Vector2(4.0 + 10.0 * ft / FALL, 2), Color(0, 0, 0, 0.5), 0.0)
	for s in _smoke:
		var a: float = s[1]
		draw_circle((s[0] as Vector2).round(), 2.0 + a * 6.0, Color(SMOKE, 0.7 * (1.0 - a / 0.7)))
	if _boomed:
		var b := (ft - FALL) / LINGER
		for i in FIRE.size():
			var r := (26.0 - i * 6.0) * minf(1.0, b * 4.0) * (1.0 - b * 0.6)
			if r > 0.5:
				draw_circle(Vector2(0, -8), r, Color(FIRE[FIRE.size() - 1 - i] as Color, 1.0 - b))
		for k in 8: # debris
			var ang := k * TAU / 8.0 + 0.4
			var d := 6.0 + b * 40.0
			var pos := Vector2(cos(ang) * d, -8.0 + sin(ang) * d * 0.6 + b * b * 30.0)
			draw_rect(Rect2(pos.round(), Vector2(2, 2)), Color("2a2228", 1.0 - b))

func _ellipse(c: Vector2, r: Vector2, col: Color, width: float) -> void:
	var pts := PackedVector2Array()
	for i in 21:
		var a := i * TAU / 20.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	if width > 0.0:
		draw_polyline(pts, col, width)
	else:
		draw_colored_polygon(pts, col)
