class_name GothicBackdrop
extends CanvasLayer
## Pixel-art dusk backdrop (assets/backdrop, made by tools/sprites/backdrop.py).
##
## Drawn in screen space and scrolled by hand from the camera, so the horizon
## always sits where the art puts it. Adapts to any aspect ratio:
## - each layer is tiled with as many copies as the screen width needs;
## - the art is shifted down on taller screens so its horizon stays just
##   above the world floor, which the camera keeps at height/2 + 36;
## - a sky-coloured fill covers any space above the art.
## Layers only shift down a little when the camera rises, never up, so the
## ground painted at the bottom of each layer always covers the screen edge.

const ART := Vector2(640, 360)
const FLOOR_IN_ART := 216.0  # where the world floor lands on a 360-high view
const FLOOR_BELOW_CENTER := 36.0
const SKY_TOP := Color("2a1420")
const SUN_AT := Vector2(0.73, 95.0) # x as a fraction of screen width, y in art space
const LAYERS := [ # file, horizontal factor, vertical factor
	["sky", 0.02, 0.0],
	["far", 0.06, 0.03],
	["mid", 0.16, 0.07],
	["near", 0.32, 0.12],
]

## Art folder: res://assets/backdrop/ (Burning Nave dusk) or a theme
## subfolder such as crypt/ (tools/sprites/crypt_theme.py).
var folder := "res://assets/backdrop/"
var sky_top := SKY_TOP
## With no camera (title screen), scroll on its own at this many px/s.
var auto_scroll := 0.0
var _auto_x := 0.0
const MAX_DROP := 24.0

var _fill: ColorRect
var _sun: Sprite2D
var _layers: Array = [] # per layer: [Node2D holder, fx, fy]
var _base_y := INF
var _art_dy := 0.0

func _ready() -> void:
	layer = -10
	_fill = ColorRect.new()
	_fill.color = sky_top
	add_child(_fill)
	for i in LAYERS.size():
		var holder := Node2D.new()
		add_child(holder)
		_layers.append([holder, LAYERS[i][1], LAYERS[i][2]])
		if i == 0: # sun sits in front of the sky, behind the cathedral
			_sun = Sprite2D.new()
			_sun.texture = load(folder + "sun.png")
			add_child(_sun)
	_layout()
	get_viewport().size_changed.connect(_layout)

func _layout() -> void:
	var size := Screen.visible_size(get_viewport())
	_fill.size = size
	_art_dy = round(size.y / 2.0 + FLOOR_BELOW_CENTER - FLOOR_IN_ART)
	var copies := int(ceil(size.x / ART.x)) + 1
	for i in _layers.size():
		var holder: Node2D = _layers[i][0]
		for c in holder.get_children():
			c.queue_free()
		for k in copies:
			var s := Sprite2D.new()
			s.texture = load(folder + String(LAYERS[i][0]) + ".png")
			s.centered = false
			s.position = Vector2(k * ART.x, 0)
			holder.add_child(s)
	_sun.position = Vector2(round(size.x * SUN_AT.x), SUN_AT.y + _art_dy)

func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	var c := Vector2.ZERO
	if cam:
		c = cam.get_screen_center_position()
	elif auto_scroll != 0.0:
		_auto_x += auto_scroll * delta
		c = Vector2(_auto_x, 0.0)
	else:
		return
	if _base_y == INF:
		_base_y = c.y
	for p in _layers:
		var fx: float = p[1]
		var fy: float = p[2]
		var x := -fposmod(round(c.x * fx), ART.x)
		var y := clampf(round((_base_y - c.y) * fy), 0.0, MAX_DROP)
		(p[0] as Node2D).position = Vector2(x, y + _art_dy)
