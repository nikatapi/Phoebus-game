class_name FrostShot
extends Area2D
## Aquarius's Frost Pour: a splash of icy water thrown ahead in an arc. On a
## water surface it freezes into an IceSlab; on an enemy it freezes the
## enemy solid; on anything else it splashes away.

const GRAVITY := 500.0
const FREEZE := 2.0

var velocity := Vector2.ZERO
var slab_life := IceSlab.LIFE
var _water_y := 0.0
var _t := 0.0

func _ready() -> void:
	add_to_group("frost_shot")
	collision_layer = 0
	collision_mask = 1 | 4
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 3.0
	shape.shape = c
	add_child(shape)
	body_entered.connect(_on_body_entered)
	var level := get_tree().current_scene
	if level and level.get("water_y") != null:
		_water_y = float(level.get("water_y"))

func _physics_process(delta: float) -> void:
	_t += delta
	velocity.y += GRAVITY * delta
	position += velocity * delta
	if _water_y != 0.0 and position.y >= _water_y:
		_freeze_water()
	elif _t > 2.0:
		queue_free()
	queue_redraw()

func _freeze_water() -> void:
	var slab := IceSlab.new()
	slab.life = slab_life
	slab.position = Vector2(round(position.x), _water_y - 2.0)
	get_parent().add_child(slab)
	Sfx.play("ice_form")
	queue_free()

func _on_body_entered(body: Node) -> void:
	if body.has_method("freeze"):
		body.call("freeze", FREEZE)
		Sfx.play("ice_form")
	Fx.puff(global_position, 3, 4.0)
	queue_free()

func _draw() -> void:
	draw_circle(Vector2.ZERO, 3.0, Color("6ab8e0"))
	draw_circle(Vector2(-1, -1), 1.5, Color("e8faff"))
	for i in 3: # trailing drops
		draw_rect(Rect2(-velocity.normalized() * (5.0 + i * 4.0) - Vector2(1, 1), Vector2(2, 2)), Color(0.75, 0.93, 1.0, 0.7 - i * 0.2))
