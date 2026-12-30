extends Node2D
## Builds a level from data so layouts can be iterated as text.
## Platforms are tiled with textures from tools/sprites/tiles.py.
## The defaults below are the Burning Nave; other levels extend this script
## and replace the arrays and theme in _init() (see drowned_crypt.gd).

## Theme: tile and backdrop folders (the Nave's candy colors come from
## tools/sprites/nave_theme.py, the crypt's from crypt_theme.py), clear
## colour, and optional deep water.
var level_name := "THE BURNING NAVE"
var level_hint := "Find the cartridge, mind the drakes"
var tile_folder := "res://assets/tiles/nave/"        # tools/sprites/nave_theme.py
var backdrop_folder := "res://assets/backdrop/nave/"
var sky_top := Color("3a1a5c")
var clear_color := Color("1e0c2a")
var water_y := 0.0 # world y of the water surface; 0 = no water
var music := "nave" # track name in Music.TRACKS
var level_id := "nave" # for GameState.reach(): opens this level's Nest door
var door_art := "" # res:// path to this level's own door picture; "" = the gothic door

## Solid platforms: Rect2(x, y, width, height). Gothic ruins palette.
@export var platforms: Array[Rect2] = [
	Rect2(-200, 0, 600, 200),
	Rect2(480, 0, 300, 200),     # after first gap
	Rect2(560, -70, 80, 12),
	Rect2(700, -130, 80, 12),
	Rect2(860, 0, 500, 200),     # after wide gap (needs flutter)
	Rect2(1100, -200, 16, 152),  # tall wall; the bottom 48px is a CrackedWall
	Rect2(1450, 0, 400, 200),
]

## Pickups: [kind, id, position]. CDs are common, a controller is the
## hidden reward, a cartridge unlocks a microgame.
@export var pickups: Array = [
	["zodiac", "aries", Vector2(620, -100)],
	["cd", "cd_nave_01", Vector2(150, -20)],
	["cd", "cd_nave_02", Vector2(440, -40)],
	["cd", "cd_nave_03", Vector2(600, -95)],
	["cd", "cd_nave_04", Vector2(820, -40)],
	["controller", "pad_nave_01", Vector2(740, -160)],
	["controller", "pad_nave_02", Vector2(332, -14)], # in the vault: Taurus's Ground Pound
	["cartridge", "cart_lava_blaster", Vector2(1250, -30)],
	["cd", "cd_nave_05", Vector2(1520, -20)],
	["cd", "cd_nave_06", Vector2(1700, -40)],
]

## Enemies: [type, position on the ground].
## "syringe" patrols, "drake" spits fire, "salamander" rears up and charges,
## "glass" and "virus" are the Drowned Crypt's, "skull" and "snapper" the
## Root Catacombs', "crow" and "bell" the Bell Spires'.
@export var enemies: Array = [
	["syringe", Vector2(250, 0)],
	["syringe", Vector2(650, 0)],
	["drake", Vector2(1020, 0)],
	["syringe", Vector2(1250, 0)],
	["salamander", Vector2(1600, 0)],
	["drake", Vector2(1780, 0)],
]

## Checkpoint perches: ground positions.
@export var checkpoints: Array[Vector2] = [Vector2(520, 0), Vector2(1480, 0)]

## Breakable walls: top-left positions.
@export var cracked_walls: Array[Vector2] = [Vector2(1100, -48)]

## Ground Pound vaults: ground x of the left edge. Each is two brick
## pillars under a cracked slab lid, 64 wide and 52 high, with room for a
## pickup inside (put it at x + 32, y -14). Only Taurus's Ground Pound opens it.
@export var vaults: Array[float] = [300.0]
const VAULT_W := 64.0
const VAULT_H := 52.0

## Doors: [tag, ground position, target scene, target door tag, prompt].
## The far-end door leads on to the next level (target tag "" = its start);
## the prompt defaults to "ENTER: THE NEST".
@export var doors: Array = [
	["nest_door", Vector2(-80, 0), "res://scenes/levels/nest.tscn", "nave_door"],
	["nave_end", Vector2(1820, 0), "res://scenes/levels/root_catacombs.tscn", "", "ENTER: ROOT CATACOMBS"],
]

@export var spawn := Vector2(0, -20)

var _earth: Texture2D
var _cobble: Texture2D
var _slab: Texture2D
var _brick: Texture2D

func _ready() -> void:
	Music.play(music)
	RenderingServer.set_default_clear_color(clear_color)
	_earth = load(tile_folder + "earth.png")
	_cobble = load(tile_folder + "cobble_top.png")
	_slab = load(tile_folder + "slab.png")
	_brick = load(tile_folder + "brick.png")
	var bd := GothicBackdrop.new()
	bd.folder = backdrop_folder
	bd.sky_top = sky_top
	add_child(bd)
	if water_y != 0.0:
		var water := Water.new()
		water.position = Vector2(0, water_y)
		var x0 := INF
		var x1 := -INF
		for r in platforms:
			x0 = minf(x0, r.position.x)
			x1 = maxf(x1, r.end.x)
		water.span = Vector2(x0 - 400.0, x1 + 400.0)
		add_child(water)
	for x in vaults:
		_add_platform(Rect2(x, -(VAULT_H - 12.0), 16, VAULT_H - 12.0))
		_add_platform(Rect2(x + VAULT_W - 16.0, -(VAULT_H - 12.0), 16, VAULT_H - 12.0))
		var lid := CrackedFloor.new()
		lid.art = _slab
		lid.size = Vector2(VAULT_W, 12)
		lid.position = Vector2(x, -VAULT_H)
		add_child(lid)
	for r in platforms:
		_add_platform(r)
	for w in cracked_walls:
		var wall := CrackedWall.new()
		wall.art = load(tile_folder + "cracked_wall.png")
		wall.position = w
		add_child(wall)
	for cp_pos in checkpoints:
		var cp := Checkpoint.new()
		cp.position = cp_pos
		add_child(cp)
	for e in enemies:
		var enemy: Enemy
		match String(e[0]):
			"syringe": enemy = Walker.new()
			"drake": enemy = Shooter.new()
			"salamander": enemy = Charger.new()
			"glass": enemy = GlassWalker.new()
			"virus": enemy = Floater.new()
			"skull": enemy = SkullRoller.new()
			"snapper": enemy = RootSnapper.new()
			"crow": enemy = StormCrow.new()
			"bell": enemy = BellMimic.new()
			_:
				push_error("Unknown enemy type %s" % e[0])
				continue
		enemy.position = e[1]
		add_child(enemy)
	for p in pickups:
		var c := Collectible.new()
		c.kind = p[0]
		c.item_id = p[1]
		c.position = p[2]
		add_child(c)
	var at := spawn
	for d in doors:
		var door := Door.new()
		door.tag = d[0]
		door.position = d[1]
		door.target_scene = d[2]
		door.target_entry = d[3]
		door.prompt = String(d[4]) if d.size() > 4 else "ENTER: THE NEST"
		door.celebrate = String(d[0]).ends_with("_end")
		if door_art != "":
			door.art = load(door_art)
		add_child(door)
		if GameState.entry == d[0]:
			at = d[1] + Vector2(24, -20) # step out beside the door
	GameState.entry = ""
	GameState.reach(level_id)
	var player: Player = $Player
	player.global_position = at
	player.spawn_point = at
	var hud := get_node_or_null("HUD")
	if hud and hud.has_method("toast"):
		hud.call("toast", level_name, level_hint)

func _add_platform(r: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = r.position
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	shape.shape = rect
	shape.position = r.size / 2.0
	body.add_child(shape)
	# Pick the look from the shape: thin = stone slab, narrow = brick wall,
	# otherwise earth with a cobbled lip.
	if r.size.y <= 16.0:
		body.add_child(_tiled(_slab, Vector2.ZERO, r.size))
	elif r.size.x <= 24.0:
		body.add_child(_tiled(_brick, Vector2.ZERO, r.size))
	else:
		body.add_child(_tiled(_earth, Vector2.ZERO, r.size))
		body.add_child(_tiled(_cobble, Vector2(0, -1), Vector2(r.size.x, _cobble.get_height())))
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
