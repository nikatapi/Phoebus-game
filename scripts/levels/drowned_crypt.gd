extends "res://scripts/levels/data_level.gd"
## The Drowned Crypt, first level of the water world: a flooded graveyard
## under the moon. Deep water fills every gap (falling in costs a feather).
## Shattered Tumblers patrol the stone; Plague Motes float over the water
## and drift toward Feebus, so the long crossings need timing.
## A controller sits behind a cracked wall past the exit: come back with
## the Aries Ram Dash. Another waits on a lone ledge far out over the water
## left of the start, too far to glide: freeze a path with Aquarius's Frost
## Pour. Cancer's shrine (Shell Guard) is on the second island.

func _init() -> void:
	level_name = "THE DROWNED CRYPT"
	level_hint = "Mind the water and what floats above it"
	tile_folder = "res://assets/tiles/crypt/"
	backdrop_folder = "res://assets/backdrop/crypt/"
	sky_top = Color("0a1440")
	clear_color = Color("0c1430")
	water_y = 24.0
	music = "crypt"
	level_id = "crypt"

	platforms = [
		Rect2(-560, -30, 44, 12),    # far out over the water left of the start: Frost Pour across
		Rect2(-200, 0, 520, 200),    # start; door to the Nest at -80
		Rect2(400, 0, 200, 200),     # water gap 320..400
		Rect2(670, -40, 70, 12),     # stepping slab over 600..800
		Rect2(800, 0, 360, 200),
		Rect2(900, -90, 64, 12),     # CD trail up high
		Rect2(1010, -150, 64, 12),
		Rect2(1240, 0, 120, 200),    # water gap 1160..1240
		Rect2(1176, -120, 44, 12),   # lone slab over the water: the cartridge
		Rect2(1420, -30, 60, 12),    # long crossing 1360..1640 on slabs
		Rect2(1540, -60, 60, 12),
		Rect2(1640, 0, 520, 200),    # last stretch, exit door at 1960
		Rect2(2020, -200, 16, 152),  # wall; its bottom 48 px is cracked
	]
	pickups = [
		["cd", "cd_crypt_01", Vector2(140, -20)],
		["cd", "cd_crypt_02", Vector2(360, -50)],
		["cd", "cd_crypt_03", Vector2(705, -65)],
		["cd", "cd_crypt_04", Vector2(932, -115)],
		["cd", "cd_crypt_05", Vector2(1042, -175)],
		["cd", "cd_crypt_06", Vector2(1200, -50)],
		["cd", "cd_crypt_07", Vector2(1570, -85)],
		["cd", "cd_crypt_08", Vector2(1800, -20)],
		["controller", "pad_crypt_01", Vector2(2090, -20)],
		["controller", "pad_crypt_02", Vector2(-538, -50)], # too far to glide: freeze a path with Frost Pour
		["zodiac", "cancer", Vector2(860, -40)], # Shell Guard
		["cartridge", "cart_glass_half_full", Vector2(1198, -140)], # glide over from the high CD trail
	]
	enemies = [
		["glass", Vector2(220, 0)],
		["virus", Vector2(360, -60)],
		["glass", Vector2(500, 0)],
		["virus", Vector2(740, -100)],
		["glass", Vector2(1000, 0)],
		["virus", Vector2(1200, -70)],
		["virus", Vector2(1490, -100)],
		["glass", Vector2(1760, 0)],
		["virus", Vector2(1880, -50)],
	]
	checkpoints = [Vector2(820, 0), Vector2(1660, 0)]
	cracked_walls = [Vector2(2020, -48)]
	vaults = []
	doors = [
		["nest_door", Vector2(-80, 0), "res://scenes/levels/nest.tscn", "crypt_door"],
		["crypt_end", Vector2(1960, 0), "res://scenes/levels/concert_stage.tscn", "", "ENTER: CONCERT STAGE"],
	]
	spawn = Vector2(0, -20)
