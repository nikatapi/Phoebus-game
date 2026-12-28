class_name Water
extends Area2D
## Deep water filling the gaps of a level. Drawn behind the platforms, so it
## only shows between them. Falling in counts as a pit (Player.drown()).

const SURFACE := Color("86c8ee")
const SHALLOW := Color("2f6a96")
const DEEP := Color("10283e")
const DEPTH := 220.0

var span := Vector2(-400, 2400) # world x from, to
var _t := 0.0

func _ready() -> void:
	z_index = -1
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(span.y - span.x, DEPTH)
	shape.shape = rect
	shape.position = Vector2((span.x + span.y) / 2.0, DEPTH / 2.0 + 6.0)
	add_child(shape)
	body_entered.connect(func(b: Node) -> void:
		var p := b as Player
		if p:
			_splash(p.global_position.x)
			p.call_deferred("drown"))

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _splash(x: float) -> void:
	var pop := PickupPop.new()
	pop.text = "SPLASH"
	pop.color = SURFACE
	pop.position = Vector2(x, position.y)
	get_parent().add_child(pop)

func _draw() -> void:
	var w := span.y - span.x
	draw_rect(Rect2(span.x, 2, w, DEPTH), DEEP)
	draw_rect(Rect2(span.x, 2, w, 10), SHALLOW)
	for y in range(12, 22, 2): # dithered blend into the deep
		for x in range(int(span.x) + (y / 2) % 2 * 2, int(span.y), 4):
			draw_rect(Rect2(x, y, 2, 1), SHALLOW)
	var shift := int(_t * 12.0) % 8
	for x in range(int(span.x) - 8, int(span.y), 8): # moving ripples
		draw_rect(Rect2(x + shift, 0, 4, 1), SURFACE)
		draw_rect(Rect2(x + 4 + shift, 1, 3, 1), Color(SURFACE, 0.5))
