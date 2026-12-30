extends "res://scripts/levels/data_level.gd"
## The Bell Spires, the air world: tower tops joined by broken plank bridges,
## high in a storm. Wind gusts (WindZone) sweep the crossings: faint streaks
## and a whistle warn, then a gust shoves Feebus sideways, toward the gaps.
## Storm Crows hang on the wind and dive when he passes under; Bell Mimics
## hop after him. The Bell Bounce cartridge floats over the long bridge.
## A controller waits behind a cracked column past the exit (Ram Dash).

## Wind zones: [x0, x1, push px/s (negative = leftward), calm seconds, phase].
var winds: Array = [
	[320.0, 640.0, -110.0, 2.2, 0.0],
	[940.0, 1280.0, 100.0, 2.6, 1.2],
	[1640.0, 2100.0, -120.0, 2.0, 0.5],
]

func _init() -> void:
	level_name = "THE BELL SPIRES"
	level_hint = "Mind the wind on the bridges"
	tile_folder = "res://assets/tiles/spires/"
	backdrop_folder = "res://assets/backdrop/spires/"
	sky_top = Color("2a3a8a")
	clear_color = Color("4a2040")
	music = "spires"
	level_id = "spires"

	platforms = [
		Rect2(-200, 0, 520, 200),    # first tower top; Nest door at -80
		Rect2(320, -4, 120, 12),     # broken bridge: gap 440..500
		Rect2(500, -4, 140, 12),
		Rect2(640, 0, 300, 200),     # second tower
		Rect2(980, -50, 60, 12),     # stepping planks over 940..1280
		Rect2(1080, -100, 60, 12),
		Rect2(1180, -60, 60, 12),
		Rect2(1280, 0, 360, 200),    # third tower
		Rect2(1640, -4, 140, 12),    # the long bridge: gaps 1780..1830, 1930..1990
		Rect2(1830, -4, 100, 12),
		Rect2(1940, -84, 40, 12),    # the cartridge, over the second gap
		Rect2(1990, -4, 110, 12),
		Rect2(2100, 0, 460, 200),    # last tower, exit at 2340
		Rect2(2460, -200, 16, 152),  # column past the exit; its bottom 48 px is cracked
	]
	pickups = [
		["cd", "cd_spires_01", Vector2(150, -20)],
		["cd", "cd_spires_02", Vector2(380, -30)],
		["cd", "cd_spires_03", Vector2(560, -30)],
		["cd", "cd_spires_04", Vector2(760, -40)],
		["cd", "cd_spires_05", Vector2(1010, -75)],
		["cd", "cd_spires_06", Vector2(1110, -125)],
		["cd", "cd_spires_07", Vector2(1210, -85)],
		["cd", "cd_spires_08", Vector2(1460, -30)],
		["zodiac", "aquarius", Vector2(1340, -40)], # Frost Pour
		["cartridge", "cart_bell_bounce", Vector2(1960, -104)], # jump and flutter up off the middle plank
		["controller", "pad_spires_01", Vector2(2512, -20)],
	]
	enemies = [
		["bell", Vector2(220, 0)],
		["crow", Vector2(820, -96)],
		["bell", Vector2(1420, 0)],
		["crow", Vector2(1560, -104)],
		["crow", Vector2(1880, -122)],
		["bell", Vector2(2230, 0)],
	]
	checkpoints = [Vector2(680, 0), Vector2(1310, 0), Vector2(2130, 0)]
	cracked_walls = [Vector2(2460, -48)]
	vaults = []
	doors = [
		["nest_door", Vector2(-80, 0), "res://scenes/levels/nest.tscn", "spires_door"],
		["spires_end", Vector2(2340, 0), "res://scenes/levels/drowned_crypt.tscn", "", "ENTER: DROWNED CRYPT"],
	]
	spawn = Vector2(0, -20)

func _ready() -> void:
	super()
	for w in winds:
		var z := WindZone.new()
		z.x0 = w[0]
		z.x1 = w[1]
		z.push = w[2]
		z.calm = w[3]
		z.offset = w[4]
		add_child(z)
