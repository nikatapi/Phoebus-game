class_name WindZone
extends Node2D
## Gusts over a stretch of the Bell Spires. The wind is calm, then a
## warning (faint streaks and a rising whistle, WARN seconds), then a gust
## that pushes Feebus sideways for GUST seconds: standing still he is blown
## along at the gust's speed, running into it he barely moves, gliding he
## drifts. The streaks show the direction. Waiting out a gust on solid
## ground is the safe play on the broken bridges.

const WARN := 0.9
const GUST := 1.6
const STREAKS := 28
const TOP := -260.0
const BOTTOM := 40.0

@export var x0 := 0.0
@export var x1 := 300.0
@export var push := -110.0 # px/s; negative blows left
@export var calm := 2.2
@export var offset := 0.0  # phase, so neighbouring zones don't gust together

enum Phase { CALM, WARN, GUST }

var phase := Phase.CALM
var _t := 0.0
var _streaks: Array = [] # [x, y, length, speed]
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	add_to_group("wind_zone")
	z_index = 5
	_rng.seed = int(x0)
	_t = offset
	for i in STREAKS:
		_streaks.append([_rng.randf_range(x0, x1), _rng.randf_range(TOP, BOTTOM), _rng.randf_range(10, 26), _rng.randf_range(0.8, 1.3)])

func is_gusting() -> bool:
	return phase == Phase.GUST

func _physics_process(delta: float) -> void:
	_t += delta
	match phase:
		Phase.CALM:
			if _t >= calm:
				_go(Phase.WARN)
				if _player_inside():
					Sfx.play("wind_gust")
		Phase.WARN:
			if _t >= WARN:
				_go(Phase.GUST)
		Phase.GUST:
			if _t >= GUST:
				_go(Phase.CALM)
	var p := get_tree().get_first_node_in_group("player") as Player
	if p and phase == Phase.GUST and _player_inside():
		p.push_wind(push)
	var speed := 0.0
	if phase == Phase.WARN:
		speed = push * 1.5
	elif phase == Phase.GUST:
		speed = push * 4.0
	for s in _streaks:
		s[0] += speed * float(s[3]) * delta
		if s[0] < x0:
			s[0] += x1 - x0
		elif s[0] > x1:
			s[0] -= x1 - x0
	queue_redraw()

func _go(next: Phase) -> void:
	phase = next
	_t = 0.0

func _player_inside() -> bool:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	return p != null and p.global_position.x >= x0 and p.global_position.x <= x1

func _draw() -> void:
	if phase == Phase.CALM:
		return
	var a := 0.22 if phase == Phase.WARN else 0.55
	var dir := signf(push)
	for s in _streaks:
		var ln: float = s[2] * (0.6 if phase == Phase.WARN else 1.0)
		var at := Vector2(s[0], s[1]).round()
		draw_rect(Rect2(at, Vector2(ln, 1)), Color(0.85, 0.9, 1.0, a))
		draw_rect(Rect2(at + Vector2(ln if dir > 0.0 else -2.0, 0), Vector2(2, 1)), Color(1, 1, 1, a)) # head of the streak
