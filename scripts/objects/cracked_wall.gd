class_name CrackedWall
extends StaticBody2D
## Breakable by Aries Ram Dash (the player calls smash()).

const TEX := preload("res://assets/tiles/cracked_wall.png")

var size := Vector2(16, 48)

func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = size / 2.0
	add_child(shape)

func smash() -> void:
	queue_free()

func _draw() -> void:
	draw_texture(TEX, Vector2.ZERO)
