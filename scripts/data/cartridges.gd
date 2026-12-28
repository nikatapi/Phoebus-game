class_name Cartridges
extends RefCounted
## Every cartridge in the game, in shelf order. A cartridge found in a level
## becomes playable at the Nest console. "scene" is empty until its microgame
## exists; "where" is the hint shown while it is still undiscovered.

const NEST := "res://scenes/levels/nest.tscn"

const LIST := [
	{"id": "cart_lava_blaster", "title": "Lava Blaster", "where": "the Burning Nave",
		"blurb": "Shoot the falling lava before it lands.",
		"scene": "res://scenes/microgames/lava_blaster.tscn"},
	{"id": "cart_root_runner", "title": "Root Runner", "where": "the Root Catacombs",
		"blurb": "", "scene": ""},
	{"id": "cart_bell_bounce", "title": "Bell Bounce", "where": "the Bell Spires",
		"blurb": "", "scene": ""},
]

static func get_info(id: String) -> Dictionary:
	for c in LIST:
		if c["id"] == id:
			return c
	return {}
