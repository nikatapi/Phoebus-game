extends Node2D
## Builds a greybox level from data so layouts can be iterated as text.
## Platforms are tiled with textures from tools/sprites/tiles.py.

const EARTH := preload("res://assets/tiles/earth.png")
const COBBLE := preload("res://assets/tiles/cobble_top.png")
const SLAB := preload("res://assets/tiles/slab.png")
const BRICK := preload("res://assets/tiles/brick.png")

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
	["cartridge", "cart_lava_blaster", Vector2(1250, -30)],
	["cd", "cd_nave_05", Vector2(1520, -20)],
	["cd", "cd_nave_06", Vector2(1700, -40)],
]

## Enemies: [type, position on the ground].
## "serpent" patrols, "drake" spits fire, "salamander" rears up and charges.
@export var enemies: Array = [
	["serpent", Vector2(250, 0)],
	["serpent", Vector2(650, 0)],
	["drake", Vector2(1020, 0)],
	["serpent", Vector2(1250, 0)],
	["salamander", Vector2(1600, 0)],
	["drake", Vector2(1780, 0)],
]

## Checkpoint perches: ground positions.
@export var checkpoints: Array[Vector2] = [Vector2(520, 0), Vector2(1480, 0)]

## Breakable walls: top-left positions.
@export var cracked_walls: Array[Vector2] = [Vector2(1100, -48)]

## Doors: [tag, ground position, target scene, target door tag].
@export var doors: Array = [
	["nest_door", Vector2(-80, 0), "res://scenes/levels/nest.tscn", "nave_door"],
	["nave_end", Vector2(1820, 0), "res://scenes/levels/nest.tscn", "nave_door"],
]

@export var spawn := Vector2(0, -20)

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("3b1a1f"))
	add_child(GothicBackdrop.new())
	for r in platforms:
		_add_platform(r)
	for w in cracked_walls:
		var wall := CrackedWall.new()
		wall.position = w
		add_child(wall)
	for cp_pos in checkpoints:
		var cp := Checkpoint.new()
		cp.position = cp_pos
		add_child(cp)
	for e in enemies:
		var enemy: Enemy
		match String(e[0]):
			"serpent": enemy = Walker.new()
			"drake": enemy = Shooter.new()
			"salamander": enemy = Charger.new()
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
		add_child(door)
		if GameState.entry == d[0]:
			at = d[1] + Vector2(24, -20) # step out beside the door
	GameState.entry = ""
	var player: Player = $Player
	player.global_position = at
	player.spawn_point = at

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
		body.add_child(_tiled(SLAB, Vector2.ZERO, r.size))
	elif r.size.x <= 24.0:
		body.add_child(_tiled(BRICK, Vector2.ZERO, r.size))
	else:
		body.add_child(_tiled(EARTH, Vector2.ZERO, r.size))
		body.add_child(_tiled(COBBLE, Vector2(0, -1), Vector2(r.size.x, COBBLE.get_height())))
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
