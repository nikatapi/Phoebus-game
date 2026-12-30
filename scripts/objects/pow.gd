class_name Pow
extends Node2D
## Cartoon "POW!" burst over the spot where the drumstick connects: a
## jagged yellow star with a red rim and bold lettering. It pops in larger
## than life, settles, holds a moment and fades. Tilt alternates per hit.

const LIFE := 0.55
const POINTS := 12
const OUTER := 19.0
const INNER := 12.0
const FILL := Color("ffe24a")
const RIM := Color("e8402a")
const INK := Color("2a1020")
const TEXT := "POW!"

static var _tilt_flip := false
var _t := 0.0

## Adds a burst at `pos` (world space) to the current scene.
static func spawn(pos: Vector2) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	var p := Pow.new()
	p.global_position = pos.round()
	_tilt_flip = not _tilt_flip
	p.rotation = deg_to_rad(-12.0 if _tilt_flip else 10.0)
	tree.current_scene.add_child(p)

func _ready() -> void:
	add_to_group("pow")
	z_index = 20
	scale = Vector2.ZERO

func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	# pop: 0 -> 1.35 -> 1.0, then a slight drift up
	var k := _t / 0.09
	var s := 1.35 * k if k < 1.0 else lerpf(1.35, 1.0, clampf((_t - 0.09) / 0.08, 0.0, 1.0))
	scale = Vector2(s, s)
	position.y -= 10.0 * delta
	modulate.a = clampf((LIFE - _t) / 0.15, 0.0, 1.0)

func _draw() -> void:
	var star := PackedVector2Array()
	for i in POINTS * 2:
		var a := TAU * i / (POINTS * 2)
		var r := OUTER if i % 2 == 0 else INNER
		r *= 1.0 + 0.12 * sin(i * 2.3) # uneven spikes, hand-drawn feel
		star.append(Vector2(cos(a) * r * 1.25, sin(a) * r))
	var rim := PackedVector2Array()
	for v in star:
		rim.append(v * 1.18)
	draw_colored_polygon(rim, RIM)
	draw_colored_polygon(star, FILL)
	var font := ThemeDB.fallback_font
	var size := 20
	var w := font.get_string_size(TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := Vector2(-w / 2.0, size / 2.0 - 1.0)
	draw_string_outline(font, at, TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, INK)
	draw_string(font, at, TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, size, RIM)
