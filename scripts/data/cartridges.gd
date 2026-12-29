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
	{"id": "cart_glass_half_full", "title": "Glass Half Full", "where": "the Drowned Crypt",
		"blurb": "Catch the clean drips, dodge the germs.",
		"scene": "res://scenes/microgames/glass_half_full.tscn"},
	{"id": "cart_backbeat", "title": "Backbeat", "where": "the Concert Stage",
		"blurb": "Hit the drums on the beat. Keep the crowd.",
		"scene": "res://scenes/microgames/backbeat.tscn"},
	{"id": "cart_root_runner", "title": "Root Runner", "where": "the Root Catacombs",
		"blurb": "Grow down through the soil. Miss the stones.",
		"scene": "res://scenes/microgames/root_runner.tscn"},
	{"id": "cart_bell_bounce", "title": "Bell Bounce", "where": "the Bell Spires",
		"blurb": "Bounce the clapper, ring every bell.",
		"scene": "res://scenes/microgames/bell_bounce.tscn"},
]

static func get_info(id: String) -> Dictionary:
	for c in LIST:
		if c["id"] == id:
			return c
	return {}
