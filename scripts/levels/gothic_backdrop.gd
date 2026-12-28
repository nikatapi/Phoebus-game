class_name GothicBackdrop
extends CanvasLayer
## Pixel-art dusk backdrop (assets/backdrop, made by tools/sprites/backdrop.py).
##
## Drawn in screen space at native 640x360 and scrolled by hand from the
## camera position, so the horizon always sits where the art puts it. Layers
## only ever shift down a little (when the camera rises), never up, so the
## ground painted at the bottom of each layer always covers the screen edge.

const SIZE := Vector2(640, 360)
const LAYERS := [ # texture, horizontal factor, vertical factor
	[preload("res://assets/backdrop/sky.png"), 0.0, 0.0],
	[preload("res://assets/backdrop/far.png"), 0.06, 0.03],
	[preload("res://assets/backdrop/mid.png"), 0.16, 0.07],
	[preload("res://assets/backdrop/near.png"), 0.32, 0.12],
]
const MAX_DROP := 24.0

var _pairs: Array = [] # per layer: [sprite_a, sprite_b, fx, fy]
var _base_y := INF

func _ready() -> void:
	layer = -10
	for l in LAYERS:
		var a := _sprite(l[0])
		var b := _sprite(l[0])
		_pairs.append([a, b, l[1], l[2]])

func _sprite(tex: Texture2D) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	add_child(s)
	return s

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var c := cam.get_screen_center_position()
	if _base_y == INF:
		_base_y = c.y
	for p in _pairs:
		var fx: float = p[2]
		var fy: float = p[3]
		var x := -fposmod(round(c.x * fx), SIZE.x)
		var y := clampf(round((_base_y - c.y) * fy), 0.0, MAX_DROP)
		(p[0] as Sprite2D).position = Vector2(x, y)
		(p[1] as Sprite2D).position = Vector2(x + SIZE.x, y)
