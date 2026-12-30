extends "res://scripts/levels/data_level.gd"
## The Root Catacombs, the earth world: a dead forest over an ossuary, under
## a sick green moon. Bone bridges (CrumbleBridge) span the pits and give way
## a moment after Feebus lands, so the long crossing has to be taken at a
## run. Root Snappers burst out of the soil when he comes near; Skull Rollers
## barrel along the ground and are dazed when they hit a wall. The Root
## Runner cartridge sits on a slab above the crumbling crossing. A controller
## waits behind a cracked skull wall past the exit (Aries Ram Dash).
## Taurus's shrine (Ground Pound) is in the ossuary, and a second controller
## sits in a sealed vault just after it: pound through its cracked lid.

## Crumbling bone bridges: Rect2(x, y, width, height).
var crumbles: Array[Rect2] = [
	Rect2(372, -12, 48, 12),     # helps over the first pit (360..470)
	Rect2(1340, -20, 56, 12),    # the long crossing 1320..1640
	Rect2(1436, -40, 56, 12),
	Rect2(1532, -22, 56, 12),
	Rect2(2010, -14, 48, 12),    # last pit 2000..2080
]

func _init() -> void:
	level_name = "THE ROOT CATACOMBS"
	level_hint = "The bones give way. Keep moving"
	tile_folder = "res://assets/tiles/catacombs/"
	backdrop_folder = "res://assets/backdrop/catacombs/"
	sky_top = Color("1a5a5a")
	clear_color = Color("2a120c")
	music = "catacombs"
	level_id = "catacombs"

	platforms = [
		Rect2(-200, 0, 560, 200),    # the dead forest; Nest door at -80
		Rect2(470, 0, 330, 200),     # pit 360..470
		Rect2(640, -80, 64, 12),     # bone slab up high (CD trail)
		Rect2(900, 0, 420, 200),     # pit 800..900
		Rect2(1060, -70, 56, 12),
		Rect2(1500, -108, 40, 12),   # the cartridge: beside the middle bridge, not over it
		Rect2(1640, 0, 360, 200),    # into the ossuary
		Rect2(1780, -70, 64, 12),
		Rect2(2080, 0, 420, 200),    # last stretch, exit at 2300
		Rect2(2400, -200, 16, 152),  # skull wall past the exit; its bottom 48 px is cracked
	]
	pickups = [
		["cd", "cd_catacombs_01", Vector2(150, -20)],
		["cd", "cd_catacombs_02", Vector2(560, -40)],
		["cd", "cd_catacombs_03", Vector2(672, -100)],
		["cd", "cd_catacombs_04", Vector2(980, -30)],
		["cd", "cd_catacombs_05", Vector2(1088, -90)],
		["cd", "cd_catacombs_06", Vector2(1368, -45)],
		["cd", "cd_catacombs_07", Vector2(1560, -48)],
		["cd", "cd_catacombs_08", Vector2(1812, -90)],
		["cartridge", "cart_root_runner", Vector2(1520, -128)], # jump and flutter up off the middle bridge
		["controller", "pad_catacombs_01", Vector2(2452, -20)],
		["controller", "pad_catacombs_02", Vector2(2142, -14)], # in the vault: Ground Pound
		["zodiac", "taurus", Vector2(1700, -30)], # Ground Pound
	]
	enemies = [
		["snapper", Vector2(290, 0)],
		["skull", Vector2(620, 0)],
		["skull", Vector2(1150, 0)],
		["snapper", Vector2(1240, 0)],
		["skull", Vector2(1720, 0)],
		["snapper", Vector2(1920, 0)],
		["skull", Vector2(2200, 0)],
	]
	checkpoints = [Vector2(520, 0), Vector2(1680, 0)]
	cracked_walls = [Vector2(2400, -48)]
	vaults = [2110.0]
	doors = [
		["nest_door", Vector2(-80, 0), "res://scenes/levels/nest.tscn", "catacombs_door"],
		["catacombs_end", Vector2(2300, 0), "res://scenes/levels/bell_spires.tscn", "", "ENTER: BELL SPIRES"],
	]
	spawn = Vector2(0, -20)

func _ready() -> void:
	super()
	var art: Texture2D = load(tile_folder + "crumble.png")
	for r in crumbles:
		var b := CrumbleBridge.new()
		b.position = r.position
		b.size = r.size
		b.art = art
		add_child(b)
