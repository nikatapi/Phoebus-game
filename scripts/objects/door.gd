class_name Door
extends Interactable
## Arched wooden door to another scene. "tag" names this door so the scene
## can place Feebus here when he arrives through it.

const ART := preload("res://assets/nest/door.png")
## Door picture; a level with its own look sets this (bottom = floor).
var art: Texture2D = ART

@export var tag := ""
@export var target_scene := ""
@export var target_entry := ""
## Non-empty = locked; this is the toast line telling where the way in is.
@export var locked_hint := ""
@export var place := "" # destination name, for the locked toast
## A level's far-end exit: play the "Rikse Lasso!" celebration first.
@export var celebrate := false
var _leaving := false

const IRON := Color("2a2428")
const IRON_LIT := Color("6a6068")
const LOCK := Color("b08a3a")
const LOCK_LIT := Color("e8c060")

func _enter_tree() -> void:
	add_to_group("door")

func _ready() -> void:
	verb = "ENTER"
	icon = "door"
	area_size = Vector2(30, 48)
	var s := Sprite2D.new()
	s.texture = art
	s.centered = false
	s.position = Vector2(-art.get_width() / 2.0, -art.get_height())
	s.z_index = -2 # behind Feebus and his Lasso (drawn at -1)
	add_child(s)
	if is_locked():
		verb = "LOCKED"
		icon = "door"
		prompt = "LOCKED"
	super()

func is_locked() -> bool:
	return locked_hint != ""

func unlock() -> void:
	locked_hint = ""
	prompt = "ENTER: " + place if place != "" else ""
	_bubble.text = prompt if prompt != "" else "ENTER"
	queue_redraw()

func interact(player: Player) -> void:
	if is_locked():
		Sfx.play("door_locked")
		var hud := get_tree().current_scene.get_node_or_null("HUD")
		if hud and hud.has_method("toast"):
			hud.call("toast", "LOCKED: " + place, locked_hint)
		return
	if _leaving:
		return
	_leaving = true
	if celebrate:
		_bubble.visible = false # keep the twirling Lasso in view
		var level := get_tree().current_scene
		var name_text := String(level.get("level_name")) if level.get("level_name") != null else ""
		await LevelClear.celebrate(player, name_text.trim_prefix("THE "))
	GameState.go_to(target_scene, target_entry)

## Two iron bands and a padlock across a locked door.
func _draw() -> void:
	if not is_locked():
		return
	for y in [-40.0, -18.0]:
		draw_rect(Rect2(-17, y, 34, 4), IRON)
		draw_rect(Rect2(-17, y, 34, 1), IRON_LIT)
		for x in [-14.0, 12.0]:
			draw_rect(Rect2(x, y + 1, 2, 2), IRON_LIT) # rivets
	# padlock hanging from the lower band
	draw_rect(Rect2(-4, -22, 8, 2), IRON)
	draw_rect(Rect2(-4, -22, 1, 5), IRON)
	draw_rect(Rect2(3, -22, 1, 5), IRON)
	draw_rect(Rect2(-5, -17, 10, 8), IRON)
	draw_rect(Rect2(-4, -16, 8, 6), LOCK)
	draw_rect(Rect2(-4, -16, 8, 1), LOCK_LIT)
	draw_rect(Rect2(-1, -14, 2, 3), IRON) # keyhole
