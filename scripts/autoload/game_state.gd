extends Node
## Persistent progress: collections (cartridges, CDs, controllers), unlocked zodiac signs and the active one,
## birth sign. Saved as JSON in user://.

signal collected(kind: String, id: String)
signal loadout_changed

const SAVE_PATH := "user://save.json"

var birth_sign := ""
var unlocked_signs: Array[String] = []
## The zodiac power the power button uses ("" = none yet). Swap cycles
## through every unlocked sign; number keys pick one directly.
var active_power := ""
var cartridges: Array[String] = []
var cds: Array[String] = []
var controllers: Array[String] = []
var microgame_best := {} # cartridge id -> best score
## Levels Feebus has set foot in ("nave", "catacombs", "spires", "crypt", "stage"). A level's Nest
## door stays locked until it has been reached through the chain of exits.
var reached: Array[String] = []
## Nest shortcuts whose opening has been announced.
var shortcuts_seen: Array[String] = []

## Door tag the next scene should place Feebus at ("" = the scene's default).
var entry := ""

func _ready() -> void:
	UiFont.install() # Jersey 10 for every bit of text in the game
	load_game()

## True once the player has anything worth continuing.
func has_progress() -> bool:
	return not (cartridges.is_empty() and cds.is_empty() and controllers.is_empty()
		and unlocked_signs.is_empty() and microgame_best.is_empty() and reached.is_empty())

# --- Level chain -------------------------------------------------------------

func reach(level_id: String) -> void:
	if level_id != "" and not level_id in reached:
		reached.append(level_id)
		save_game()

func has_reached(level_id: String) -> bool:
	return level_id in reached

# --- Scene routing -----------------------------------------------------------

func go_to(scene_path: String, entry_tag := "") -> void:
	entry = entry_tag
	get_tree().paused = false
	# Deferred: callers are often mid physics step (a door used from the
	# player's _physics_process) or mid scene setup.
	get_tree().change_scene_to_file.call_deferred(scene_path)

# --- Microgames ---------------------------------------------------------------

## Returns true when the score is a new best.
func record_score(cart_id: String, score: int) -> bool:
	if score <= int(microgame_best.get(cart_id, 0)):
		return false
	microgame_best[cart_id] = score
	save_game()
	return true

# --- Collection -------------------------------------------------------------

func has_item(kind: String, id: String) -> bool:
	match kind:
		"cartridge": return id in cartridges
		"cd": return id in cds
		"controller": return id in controllers
		"zodiac": return id in unlocked_signs
	return false

func collect(kind: String, id: String) -> void:
	if has_item(kind, id):
		return
	match kind:
		"cartridge": cartridges.append(id)
		"cd": cds.append(id)
		"controller": controllers.append(id)
		"zodiac": unlock_sign(id)
	collected.emit(kind, id)
	save_game()

# --- Zodiac powers ------------------------------------------------------------

## Unlocked signs in a fixed order (the zodiac table's), so the swap order
## and the number keys stay the same however they were found.
func powers() -> Array[String]:
	var out: Array[String] = []
	for id in Zodiac.SIGNS:
		if id in unlocked_signs:
			out.append(id)
	return out

func unlock_sign(id: String) -> void:
	if id in unlocked_signs:
		return
	unlocked_signs.append(id)
	active_power = id # a new power is ready to use at once
	loadout_changed.emit()

func active_sign() -> String:
	return active_power

## Next unlocked power, wrapping round.
func swap_active() -> void:
	var list := powers()
	if list.size() < 2:
		return
	active_power = list[(list.find(active_power) + 1) % list.size()]
	loadout_changed.emit()

## Picks the power at `index` in powers() (number keys 1 to 4).
func select_power(index: int) -> void:
	var list := powers()
	if index < 0 or index >= list.size() or list[index] == active_power:
		return
	active_power = list[index]
	loadout_changed.emit()

## Season bonus: the real-world zodiac season boosts that sign's power.
func is_in_season(id: String) -> bool:
	return id != "" and id == Zodiac.current_season()

## Birth-sign bonus: a small passive picked once at first launch.
func is_birth_sign(id: String) -> bool:
	return id != "" and id == birth_sign

# --- Save / load ------------------------------------------------------------

func save_game() -> void:
	var data := {
		"version": 4,
		"birth_sign": birth_sign,
		"unlocked_signs": unlocked_signs,
		"active_power": active_power,
		"cartridges": cartridges,
		"cds": cds,
		"controllers": controllers,
		"microgame_best": microgame_best,
		"reached": reached,
		"shortcuts_seen": shortcuts_seen,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	birth_sign = data.get("birth_sign", "")
	unlocked_signs.assign(data.get("unlocked_signs", []))
	active_power = String(data.get("active_power", ""))
	if active_power == "" and data.has("equipped"): # saves from the two-slot loadout
		for id in data["equipped"]:
			if String(id) != "":
				active_power = String(id)
				break
	if active_power not in unlocked_signs:
		active_power = unlocked_signs[0] if not unlocked_signs.is_empty() else ""
	cartridges.assign(data.get("cartridges", []))
	cds.assign(data.get("cds", []))
	controllers.assign(data.get("controllers", []))
	var best = data.get("microgame_best", {})
	microgame_best = best if typeof(best) == TYPE_DICTIONARY else {}
	shortcuts_seen.assign(data.get("shortcuts_seen", []))
	if data.has("reached"):
		reached.assign(data["reached"])
	else: # saves from before the chain: anything found in a level means it was reached
		reached.clear()
		var found: Array[String] = []
		found.append_array(cartridges)
		found.append_array(cds)
		found.append_array(controllers)
		for id in found:
			for lvl in ["nave", "catacombs", "spires", "crypt", "stage"]:
				if lvl in id and not lvl in reached:
					reached.append(lvl)
		if "cart_glass_half_full" in cartridges and not "crypt" in reached:
			reached.append("crypt")
		if "cart_backbeat" in cartridges and not "stage" in reached:
			reached.append("stage")

func reset_progress() -> void:
	birth_sign = ""
	unlocked_signs.clear()
	active_power = ""
	cartridges.clear()
	cds.clear()
	controllers.clear()
	microgame_best.clear()
	reached.clear()
	shortcuts_seen.clear()
	save_game()
	loadout_changed.emit()
