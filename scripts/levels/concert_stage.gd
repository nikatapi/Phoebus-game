extends "res://scripts/levels/data_level.gd"
## The Concert Stage: an arena show at night. Planes dive onto the stage
## (PlaneZone / FallingPlane): a red mark blinks where each will hit, and a
## lighting truss overhead takes the hit instead. Speaker stacks to hop,
## orchestra pits to clear. No enemies; the planes are the danger, and they
## come faster the further Feebus gets. The exit is a FinaleDoor: opening it
## plays the drum-solo finale. A controller sits behind a cracked amp stack
## past the exit: come back with the Aries Ram Dash.

## Plane zones: [x0, x1, seconds between planes].
var plane_zones: Array = [
	[600.0, 1110.0, 1.7],
	[1210.0, 1890.0, 1.35],
	[1990.0, 2440.0, 1.05],
]
const FINALE_X := 2620.0

func _init() -> void:
	level_name = "THE CONCERT STAGE"
	level_hint = "Planes incoming: watch for the red marks"
	tile_folder = "res://assets/tiles/stage/"
	backdrop_folder = "res://assets/backdrop/stage/"
	sky_top = Color("1e2a34")
	clear_color = Color("141c24")
	door_art = "res://assets/stage/door.png"
	music = "stage"
	level_id = "stage"

	platforms = [
		Rect2(-200, 0, 700, 200),    # backstage and the first stretch; Nest door at -80
		Rect2(300, -60, 96, 12),     # truss
		Rect2(560, 0, 560, 200),     # orchestra pit 500..560
		Rect2(640, -64, 96, 12),     # truss: cover from planes
		Rect2(780, -40, 24, 40),     # speaker stack
		Rect2(900, -70, 128, 12),
		Rect2(1200, 0, 700, 200),    # pit 1120..1200
		Rect2(1260, -48, 24, 48),
		Rect2(1380, -72, 96, 12),
		Rect2(1560, -40, 24, 40),
		Rect2(1700, -64, 96, 12),
		Rect2(1830, -136, 64, 12),   # high truss: the cartridge, in the plane zone
		Rect2(1980, 0, 800, 200),    # pit 1900..1980; finale door at 2620
		Rect2(2060, -64, 128, 12),
		Rect2(2250, -40, 24, 40),
		Rect2(2700, -200, 16, 152),  # amp wall past the exit; its bottom 48 px is cracked
	]
	pickups = [
		["cd", "cd_stage_01", Vector2(340, -85)],
		["cd", "cd_stage_02", Vector2(450, -20)],
		["cd", "cd_stage_03", Vector2(690, -90)],
		["cd", "cd_stage_04", Vector2(960, -95)],
		["cd", "cd_stage_05", Vector2(1272, -75)],
		["cd", "cd_stage_06", Vector2(1428, -97)],
		["cd", "cd_stage_07", Vector2(1748, -90)],
		["cd", "cd_stage_08", Vector2(2124, -90)],
		["controller", "pad_stage_01", Vector2(2745, -20)],
		["cartridge", "cart_backbeat", Vector2(1862, -156)], # jump and flutter up from the truss below
	]
	enemies = []
	checkpoints = [Vector2(580, 0), Vector2(1220, 0), Vector2(2000, 0)]
	cracked_walls = [Vector2(2700, -48)]
	vaults = []
	doors = [
		["nest_door", Vector2(-80, 0), "res://scenes/levels/nest.tscn", "stage_door"],
	]
	spawn = Vector2(0, -20)

func _ready() -> void:
	super()
	for z in plane_zones:
		var zone := PlaneZone.new()
		zone.x0 = z[0]
		zone.x1 = z[1]
		zone.interval = z[2]
		add_child(zone)
	var finale := FinaleDoor.new()
	finale.tag = "stage_end"
	finale.target_scene = "res://scenes/levels/nest.tscn"
	finale.target_entry = "stage_door"
	finale.prompt = "ENTER: THE NEST"
	finale.position = Vector2(FINALE_X, 0)
	finale.art = load(door_art)
	add_child(finale)
