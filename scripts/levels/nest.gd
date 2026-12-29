extends Node2D
## The Nest: Feebus's tower loft and the game's hub.
## Straw nest (start point), the cartridge console, a shelf that fills with
## found cartridges, and a door per world under its banner.
## Room art is world-space pixel art from tools/sprites/nest.py.

const ROOM := preload("res://assets/nest/room.png")
const SHELF := preload("res://assets/nest/shelf.png")
const CART := preload("res://assets/sprites/cartridge.png")
const PLANKS := preload("res://assets/tiles/planks.png")
const PLANK_TOP := preload("res://assets/tiles/plank_top.png")
const LEVEL_NAVE := "res://scenes/levels/test_level.tscn"
const LEVEL_CRYPT := "res://scenes/levels/drowned_crypt.tscn"
const LEVEL_STAGE := "res://scenes/levels/concert_stage.tscn"
const LEVEL_CATACOMBS := "res://scenes/levels/root_catacombs.tscn"
const LEVEL_SPIRES := "res://scenes/levels/bell_spires.tscn"

const ROOM_ORIGIN := Vector2(-24, -260) # top-left of room.png in world space
const WIDTH := 760.0
const CONSOLE_X := 296.0
const SHELF_AT := Vector2(380, -90) # two planks; cartridge i at column i % 3, row i / 3
const SHELF_COLS := 3
const SHELF_ROW_H := 30
const DOOR_X := 560.0       # to the Burning Nave
const CRYPT_DOOR_X := 214.0 # to the Drowned Crypt (clear of the window above)
const STAGE_DOOR_X := 508.0 # to the Concert Stage, between the shelf and the Nave door
const CATACOMBS_DOOR_X := 636.0 # to the Root Catacombs, past the Nave door
const SPIRES_DOOR_X := 708.0    # to the Bell Spires, by the far wall
const BANNER_Y := -96.0     # top of the banner hung over each door
const SPAWNS := {"": Vector2(70, -20), "console": Vector2(CONSOLE_X - 34, -20),
	"nave_door": Vector2(DOOR_X - 24, -20), "crypt_door": Vector2(CRYPT_DOOR_X + 24, -20),
	"stage_door": Vector2(STAGE_DOOR_X - 24, -20), "catacombs_door": Vector2(CATACOMBS_DOOR_X - 24, -20),
	"spires_door": Vector2(SPIRES_DOOR_X - 24, -20)}

func _ready() -> void:
	Music.play("nest")
	RenderingServer.set_default_clear_color(Color("1a1012"))
	var room := Sprite2D.new()
	room.texture = ROOM
	room.centered = false
	room.position = ROOM_ORIGIN
	room.z_index = -5
	add_child(room)

	_solid(Rect2(-24, 0, WIDTH + 48, 80), true)
	_solid(Rect2(-64, -400, 64, 480), false)   # walls keep Feebus inside
	_solid(Rect2(WIDTH, -400, 64, 480), false)

	var console := CartridgeConsole.new()
	console.position = Vector2(CONSOLE_X, 0)
	add_child(console)
	_build_shelf()
	_door("nave_door", DOOR_X, LEVEL_NAVE, "BURNING NAVE", "nave", "")
	_door("catacombs_door", CATACOMBS_DOOR_X, LEVEL_CATACOMBS, "ROOT CATACOMBS", "catacombs",
		"The way in is at the far end of the Burning Nave")
	_door("spires_door", SPIRES_DOOR_X, LEVEL_SPIRES, "BELL SPIRES", "spires",
		"The way in is at the far end of the Root Catacombs")
	_door("crypt_door", CRYPT_DOOR_X, LEVEL_CRYPT, "DROWNED CRYPT", "crypt",
		"The way in is at the far end of the Bell Spires")
	_door("stage_door", STAGE_DOOR_X, LEVEL_STAGE, "CONCERT STAGE", "stage",
		"The way in is at the far end of the Drowned Crypt")

	var player: Player = $Player
	var at: Vector2 = SPAWNS.get(GameState.entry, SPAWNS[""])
	player.global_position = at
	player.spawn_point = SPAWNS[""]
	if GameState.entry in ["nave_door", "stage_door", "catacombs_door", "spires_door"]:
		player.facing = -1
	GameState.entry = ""
	var cam: Camera2D = player.get_node("Camera2D")
	cam.limit_left = int(ROOM_ORIGIN.x)
	cam.limit_right = int(ROOM_ORIGIN.x + ROOM.get_width())
	cam.limit_top = int(ROOM_ORIGIN.y)
	cam.limit_bottom = 40
	cam.reset_smoothing()

	var hud := get_node_or_null("HUD")
	if hud and hud.has_method("toast"):
		hud.call("toast", "THE NEST", "Play your cartridges at the console")

## A door plus the banner above it: the emblem of the world it leads to
## (assets/nest/banner_<world>.png, from tools/sprites/nest.py).
## A world's door is locked until GameState.has_reached(world); the first
## Nest visit after that announces the shortcut.
func _door(tag: String, x: float, scene: String, place: String, world: String, hint: String) -> void:
	var banner := Sprite2D.new()
	banner.texture = load("res://assets/nest/banner_%s.png" % world)
	banner.centered = false
	banner.position = Vector2(x - banner.texture.get_width() / 2.0, BANNER_Y).round()
	banner.z_index = -2
	add_child(banner)
	var door := Door.new()
	door.tag = tag
	door.target_scene = scene
	door.target_entry = "nest_door"
	door.prompt = "ENTER: " + place
	door.place = place
	door.position = Vector2(x, 0)
	if hint != "" and not GameState.has_reached(world):
		door.locked_hint = hint
	elif hint != "" and not world in GameState.shortcuts_seen:
		GameState.shortcuts_seen.append(world)
		GameState.save_game()
		_announce.call_deferred("SHORTCUT OPEN: " + place, "Its Nest door now opens from this side")
	add_child(door)

func _announce(title: String, line: String) -> void:
	var hud := get_node_or_null("HUD")
	if hud and hud.has_method("toast"):
		hud.call("toast", title, line)

func _build_shelf() -> void:
	var shelf := Sprite2D.new()
	shelf.texture = SHELF
	shelf.centered = false
	shelf.position = SHELF_AT
	shelf.z_index = -2
	add_child(shelf)
	var slot := 0
	for c in Cartridges.LIST:
		if GameState.has_item("cartridge", c["id"]):
			var t := AtlasTexture.new()
			t.atlas = CART
			t.region = Rect2(0, 0, 20, 16) # first frame of the spin
			var s := Sprite2D.new()
			s.texture = t
			s.centered = false
			s.position = SHELF_AT + Vector2(9 + (slot % SHELF_COLS) * 26, 8 + (slot / SHELF_COLS) * SHELF_ROW_H)
			s.z_index = -1
			add_child(s)
		slot += 1

func _solid(r: Rect2, floor_art: bool) -> void:
	var body := StaticBody2D.new()
	body.position = r.position
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	shape.shape = rect
	shape.position = r.size / 2.0
	body.add_child(shape)
	if floor_art:
		body.add_child(_tiled(PLANKS, Vector2(0, 0), r.size))
		body.add_child(_tiled(PLANK_TOP, Vector2(0, -1), Vector2(r.size.x, PLANK_TOP.get_height())))
	add_child(body)

func _tiled(tex: Texture2D, pos: Vector2, size: Vector2) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.position = pos
	sp.region_enabled = true
	sp.region_rect = Rect2(Vector2.ZERO, size)
	sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	return sp
