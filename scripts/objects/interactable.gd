class_name Interactable
extends Area2D
## Something Feebus can use by standing at it and pressing the attack
## button, which turns into a context button (verb + icon) while in range.
## Subclasses override interact().

const BUBBLE_INK := Color("efe3c6")

@export var verb := "USE"
@export var icon := "play" # assets/ui/icon_<icon>.png
## Bubble text; defaults to the verb. Doors name where they lead.
@export var prompt := ""
var area_size := Vector2(32, 40)
var _bubble: _Bubble

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = area_size
	shape.shape = rect
	shape.position = Vector2(0, -area_size.y / 2.0)
	add_child(shape)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_bubble = _Bubble.new()
	_bubble.text = prompt if prompt != "" else verb
	_bubble.position = Vector2(0, -area_size.y - 12)
	_bubble.z_index = 20
	_bubble.visible = false
	add_child(_bubble)

func interact(_player: Player) -> void:
	pass

func _on_body_entered(body: Node) -> void:
	if body is Player:
		(body as Player).set_interactable(self)
		_bubble.visible = true

func _on_body_exited(body: Node) -> void:
	if body is Player:
		(body as Player).clear_interactable(self)
		_bubble.visible = false

## Small gilded speech bubble with the verb, bobbing above the object.
class _Bubble extends Node2D:
	var text := ""
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var key := InputSetup.hint("attack")
		var key_w := 0.0
		if key != "":
			key_w = maxf(10.0, font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 6.0) + 4.0
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 10.0 + key_w
		var bob := roundf(sin(_t * 4.0))
		var r := Rect2(Vector2(round(-w / 2.0), -7 + bob), Vector2(round(w), 13))
		draw_rect(r.grow(1), Color("6e5410"))
		draw_rect(r, Color("1a1214"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color("c9a227"))
		draw_colored_polygon(PackedVector2Array([Vector2(-3, r.end.y), Vector2(3, r.end.y), Vector2(0, r.end.y + 3)]), Color("6e5410"))
		if key != "":
			KeyCap.draw(self, Vector2(r.position.x + 3.0, r.get_center().y), key, 10)
		draw_string(font, Vector2(r.position.x + key_w, r.position.y + 10), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - key_w, 10, Interactable.BUBBLE_INK)
