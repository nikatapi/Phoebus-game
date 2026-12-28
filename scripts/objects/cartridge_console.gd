class_name CartridgeConsole
extends Interactable
## CRT TV and console in the Nest. Opens the cartridge menu.

const ART := preload("res://assets/nest/console.png")

func _enter_tree() -> void:
	add_to_group("console")

func _ready() -> void:
	verb = "PLAY"
	icon = "play"
	area_size = Vector2(56, 40)
	var s := Sheets.sprite(ART, Vector2i(52, 44), [["on", 2, 3.0, true]], true)
	s.z_index = -1
	add_child(s)
	super()

func interact(_player: Player) -> void:
	if get_tree().get_nodes_in_group("cartridge_menu").is_empty():
		get_tree().current_scene.add_child(CartridgeMenu.new())
