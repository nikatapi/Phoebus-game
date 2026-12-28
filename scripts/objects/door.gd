class_name Door
extends Interactable
## Arched wooden door to another scene. "tag" names this door so the scene
## can place Feebus here when he arrives through it.

const ART := preload("res://assets/nest/door.png")

@export var tag := ""
@export var target_scene := ""
@export var target_entry := ""

func _enter_tree() -> void:
	add_to_group("door")

func _ready() -> void:
	verb = "ENTER"
	icon = "door"
	area_size = Vector2(30, 48)
	var s := Sprite2D.new()
	s.texture = ART
	s.centered = false
	s.position = Vector2(-ART.get_width() / 2.0, -ART.get_height())
	s.z_index = -1
	add_child(s)
	super()

func interact(_player: Player) -> void:
	GameState.go_to(target_scene, target_entry)
