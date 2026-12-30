extends Node
## Dev-only screenshot runner and gameplay self-test used by CI.
##   --scene=res://...       start in this scene instead of the main scene (the Nest)
##   --collect=kind:id,...   grant items first, e.g. cartridge:cart_lava_blaster
##   --act=2                 before shot 2, use whatever Feebus stands at (door, console)
##   --wait=3                seconds before the first shot (default 1)
##   --act-wait=3            seconds between the --act and its shot (default 1.6)
##   --swing                 the --act shot swings the drumstick at the nearest enemy
##   --power=cancer          the --act shot switches to that power and uses it
##   --face=-1               face left for the --act
##   godot --headless ++ --selftest   prints SELFTEST PASS/FAIL lines, exit 1 on failure Does nothing unless user args ask:
##   godot ... ++ --shots=0,1000,1600 --shot-dir=/abs/path [--unlock=aries,taurus]
## Teleports Feebus to each x, waits for the camera and animations to settle,
## saves shot_<i>.png, then quits.

var _act := -1
var _wait := 1.0
var _act_wait := 1.6
var _swing_shot := false
var _power_shot := ""
var _face := 1
var _controls := false
var _pause := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # keeps running while menus pause the tree
	var xs: Array[float] = []
	var dir := "user://shots"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="):
			GameState.go_to.call_deferred(a.substr(8), "")
		elif a.begins_with("--collect="):
			for kv in a.substr(10).split(","):
				var parts := kv.split(":")
				if parts.size() == 2:
					GameState.collect(parts[0], parts[1])
		elif a.begins_with("--act="):
			_act = int(a.substr(6))
		elif a.begins_with("--wait="):
			_wait = float(a.substr(7))
		elif a == "--swing":
			_swing_shot = true
		elif a.begins_with("--power="):
			_power_shot = a.substr(8)
		elif a.begins_with("--face="):
			_face = int(a.substr(7))
		elif a.begins_with("--act-wait="):
			_act_wait = float(a.substr(11))
		if a.begins_with("--shots="):
			for part in a.substr(8).split(","):
				xs.append(float(part))
		elif a.begins_with("--shot-dir="):
			dir = a.substr(11)
		elif a.begins_with("--device="): # touch, keys or pad: which hints to show
			InputSetup.set_device(a.substr(9))
		elif a == "--controls": # open the title's Controls screen before the shots
			_controls = true
		elif a == "--pause": # open the pause menu before the shots
			_pause = true
		elif a.begins_with("--unlock="): # preview UI states, e.g. --unlock=aries,taurus
			for id in a.substr(9).split(","):
				GameState.unlock_sign(id)
	if "--selftest" in OS.get_cmdline_user_args():
		_selftest()
	elif not xs.is_empty():
		_run(xs, dir)

func _run(xs: Array[float], dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(_wait).timeout
	if _controls and get_tree().current_scene.has_method("open_controls"):
		get_tree().current_scene.call("open_controls")
		await get_tree().create_timer(0.3).timeout
	if _pause and _pause_menu():
		_pause_menu().call("open")
		await get_tree().create_timer(0.3).timeout
	for i in xs.size():
		# Untyped on purpose: an autoload must not reference game classes that
		# preload textures, or a fresh --import parses them before the PNGs exist.
		var p: Node2D = get_tree().get_first_node_in_group("player")
		if p and xs[i] > -9000.0: # -9999 = leave Feebus where he is
			p.global_position = Vector2(xs[i], -30)
			p.set("spawn_point", p.global_position)
		if i == _act and p:
			await get_tree().create_timer(0.5).timeout
			var obj = p.get("interactable")
			if _power_shot != "":
				p.set("facing", _face)
				GameState.select_power(GameState.powers().find(_power_shot))
				p.call("_use_power")
			elif _swing_shot:
				var near: Node2D = null
				for e in get_tree().get_nodes_in_group("enemy"):
					if near == null or (e as Node2D).global_position.distance_to(p.global_position) < near.global_position.distance_to(p.global_position):
						near = e
				if near:
					p.global_position = near.global_position + Vector2(-24, 0)
					p.set("facing", 1)
					await _physics_frames(2)
					p.call("_swing")
			elif obj:
				obj.call("interact", p)
		await get_tree().create_timer(_act_wait if i == _act else 1.6).timeout
		var img := get_viewport().get_texture().get_image()
		var vis := get_viewport().get_visible_rect().size
		img.resize(int(vis.x), int(vis.y), Image.INTERPOLATE_NEAREST) # native resolution, smaller file
		var path := "%s/shot_%d.png" % [dir, i]
		img.save_png(path)
		print("DevTools: saved ", path)
	get_tree().quit()

# --- Self-test ------------------------------------------------------------------
# Scripts are loaded by path at runtime: an autoload must not reference game
# classes at parse time (see the note in _run).

var _fails := 0

func _check(ok: bool, what: String) -> void:
	print("SELFTEST %s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1

func _physics_frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _change_scene(path: String, entry := "") -> void:
	GameState.go_to(path, entry)
	for i in 6:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout

func _sfx_is(sound: String) -> bool:
	var s := get_node_or_null("/root/Sfx")
	return s != null and s.get("last") == sound

func _music_is(track: String) -> bool:
	var m := get_node_or_null("/root/Music")
	if m == null or m.get("current") != track:
		return false
	var players: Array = m.get("_players")
	var active: AudioStreamPlayer = players[int(m.get("_active"))]
	return active.playing and active.stream != null and (active.stream as AudioStreamOggVorbis).loop

func _scene_is(path: String) -> bool:
	var s := get_tree().current_scene
	return s != null and s.scene_file_path == path

func _selftest() -> void:
	for i in 10:
		await get_tree().process_frame
	_check(_scene_is(TITLE), "game boots to the title screen")
	_check(_music_is("title"), "title plays its theme")
	GameState.reset_progress()
	await _change_scene(TITLE)
	var title := get_tree().current_scene
	var labels: Array = []
	for b in title.get("_buttons"):
		labels.append(b.text)
	_check(labels == ["Start", "Controls"], "fresh save shows Start and Controls (got %s)" % [labels])
	title.call("start_new")
	await get_tree().create_timer(0.6).timeout
	for i in 4:
		await get_tree().process_frame
	_check(_scene_is(NEST), "Start goes to the Nest")
	_check(_music_is("nest"), "the Nest plays its waltz")
	GameState.collect("cd", "selftest_title_cd")
	await _change_scene(TITLE)
	title = get_tree().current_scene
	labels.clear()
	for b in title.get("_buttons"):
		labels.append(b.text)
	_check(labels == ["Continue", "New Game", "Controls"], "a save with progress shows Continue, New Game and Controls")
	title.call("_ask_new_game")
	await get_tree().process_frame
	_check(title.get("_confirm") != null, "New Game asks before erasing the save")
	title.call("_close_confirm")
	await _selftest_controls(title)
	GameState.reset_progress()
	await _change_scene(NAVE)
	var level := get_tree().current_scene
	var p: Node2D = get_tree().get_first_node_in_group("player")
	if p == null:
		_check(false, "player exists")
		get_tree().quit(1)
		return
	# Clear ground to the left of the spawn, away from placed enemies.
	# Invulnerable, so contact knockback cannot push Feebus out of range.
	var spot := Vector2(-150, 0)
	p.set("_invuln", 1000.0)
	for e in [["syringe", "res://scripts/enemies/walker.gd", 1],
			["salamander", "res://scripts/enemies/charger.gd", 2],
			["drake", "res://scripts/enemies/shooter.gd", 2],
			["glass", "res://scripts/enemies/glass_walker.gd", 2],
			["virus", "res://scripts/enemies/floater.gd", 1],
			["skull", "res://scripts/enemies/skull_roller.gd", 1],
			["snapper", "res://scripts/enemies/root_snapper.gd", 2],
			["crow", "res://scripts/enemies/storm_crow.gd", 1],
			["bell", "res://scripts/enemies/bell_mimic.gd", 2]]:
		p.global_position = spot
		p.velocity = Vector2.ZERO
		p.set("facing", 1)
		var enemy: Node2D = load(e[1]).new()
		enemy.position = spot + Vector2(22, -4 if e[0] == "virus" else 0)
		level.add_child(enemy)
		await _physics_frames(3)
		if e[0] == "snapper": # buried and unhittable until Feebus is close: wait for it to rise
			_check(not bool(enemy.call("is_up")), "a root snapper starts buried")
			await get_tree().create_timer(0.8).timeout
			_check(bool(enemy.call("is_up")), "a root snapper rises when Feebus comes close")
		for hit in int(e[2]):
			if is_instance_valid(enemy):
				p.global_position = Vector2(enemy.global_position.x - 22.0, spot.y)
				p.set("facing", 1)
				await _physics_frames(1)
			p.call("_swing")
			await _physics_frames(2)
			await get_tree().create_timer(0.32).timeout # swing cooldown
		_check(not is_instance_valid(enemy) or bool(enemy.get("_dead")), "the drumstick beats a %s" % e[0])
		_check(not get_tree().get_nodes_in_group("fx_confetti").is_empty(), "a defeated %s bursts into confetti" % e[0])
		_check(_sfx_is("stick_hit"), "a drumstick hit on a %s cracks" % e[0])
		_check(not get_tree().get_nodes_in_group("pow").is_empty(), "a drumstick hit on a %s pops a POW!" % e[0])
		if is_instance_valid(enemy):
			enemy.queue_free()
		await _physics_frames(2)
	# Pickups: walk-through collection for every collectible kind.
	for kind in ["cd", "cartridge", "controller"]:
		var c: Node2D = load("res://scripts/objects/collectible.gd").new()
		c.set("kind", kind)
		c.set("item_id", "selftest_" + kind)
		c.position = spot + Vector2(0, -12)
		p.global_position = spot
		level.add_child(c)
		await _physics_frames(4)
		_check(GameState.has_item(kind, "selftest_" + kind), "player collects %s" % kind)
		_check(_sfx_is("pickup_" + kind), "%s pickup plays its sound" % kind)
	# Lasso: hits an enemy three body lengths away, reels in a CD.
	p.global_position = spot + Vector2(0, -1)
	p.velocity = Vector2.ZERO
	p.set("facing", 1)
	await get_tree().create_timer(0.6).timeout # past any cooldown
	var target: Node2D = (load("res://scripts/enemies/walker.gd") as GDScript).new()
	get_tree().current_scene.add_child(target)
	target.global_position = spot + Vector2(60, 0)
	await _physics_frames(4)
	await _press("lasso")
	await _physics_frames(20)
	_check(not is_instance_valid(target) or bool(target.get("_dead")), "lasso hits a syringe at range")
	if is_instance_valid(target):
		target.queue_free()
	await get_tree().create_timer(0.6).timeout
	var cd: Node2D = (load("res://scripts/objects/collectible.gd") as GDScript).new()
	cd.set("kind", "cd")
	cd.set("item_id", "selftest_lasso_cd")
	var scene_root := get_tree().current_scene as Node2D
	cd.position = scene_root.to_local(p.global_position + Vector2(55, -15)) # before _ready reads its bob height
	scene_root.add_child(cd)
	await _physics_frames(4)
	await _press("lasso")
	await _physics_frames(40)
	_check(GameState.has_item("cd", "selftest_lasso_cd"), "lasso reels in a CD")
	# Jump and a drumstick swing at thin air.
	p.global_position = spot + Vector2(0, -1)
	p.velocity = Vector2.ZERO
	await _physics_frames(8)
	await _press("jump")
	_check(_sfx_is("jump"), "jumping plays the jump sound")
	await _physics_frames(30)
	await get_tree().create_timer(0.35).timeout
	p.call("_swing")
	_check(_sfx_is("stick"), "a drumstick swing that misses swishes")
	await _selftest_jump()
	await _selftest_powers()
	await _selftest_hub()
	await _selftest_level_clear()
	await _selftest_pause()
	GameState.reset_progress() # leave a clean save for the screenshot runs
	print("SELFTEST DONE fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)

## Zodiac powers: swap order and number keys, Ground Pound, Frost Pour,
## Shell Guard.
func _selftest_powers() -> void:
	GameState.reset_progress()
	await _change_scene(NAVE)
	var level := get_tree().current_scene
	var p: Node2D = get_tree().get_first_node_in_group("player")
	p.set("_invuln", 1000.0)
	for id in ["cancer", "aries", "aquarius", "taurus"]:
		GameState.unlock_sign(id)
	_check(",".join(GameState.powers()) == "aries,taurus,aquarius,cancer", "powers list in zodiac order (got %s)" % [GameState.powers()])
	_check(GameState.active_sign() == "taurus", "a newly found power becomes the active one")
	var order: Array[String] = []
	for i in 4:
		await _press("swap_power")
		order.append(GameState.active_sign())
	_check(",".join(order) == "aquarius,cancer,aries,taurus", "swap cycles through every power and wraps (got %s)" % [order])
	var strip = level.get_node("HUD").get("_strip")
	_check(strip != null and bool(strip.call("is_showing")), "swapping shows the power strip")
	_check(_triggers(KEY_3, "power_3"), "key 3 picks the third power")
	await _press("power_3")
	_check(GameState.active_sign() == "aquarius", "the number keys pick a power directly")
	# Ground Pound: from the air onto the Nave vault's cracked lid.
	GameState.select_power(1)
	_check(GameState.active_sign() == "taurus", "select_power picks Taurus")
	_check(get_tree().get_nodes_in_group("cracked_floor").size() == 1, "the Nave has a sealed vault")
	p.global_position = Vector2(332, -120)
	p.velocity = Vector2.ZERO
	await _physics_frames(2)
	await _press("power")
	_check(bool(p.get("_pounding")), "Ground Pound in the air dives straight down")
	await _physics_frames(30)
	_check(get_tree().get_nodes_in_group("cracked_floor").is_empty(), "Ground Pound breaks the vault's cracked lid")
	_check(p.global_position.y > -20.0, "Feebus drops into the vault (y %.0f)" % p.global_position.y)
	_check(GameState.has_item("controller", "pad_nave_02"), "the vault's controller is collected")
	# Shockwave on the ground: hurts and stuns a salamander beside him.
	var spot := Vector2(-150, 0)
	p.global_position = spot + Vector2(0, -1)
	p.velocity = Vector2.ZERO
	await get_tree().create_timer(0.7).timeout # past the cooldown
	var sal: Node2D = (load("res://scripts/enemies/charger.gd") as GDScript).new()
	level.add_child(sal)
	sal.global_position = spot + Vector2(30, 0)
	await _physics_frames(3)
	await _press("power")
	_check(_sfx_is("pound_land"), "Ground Pound on the ground booms")
	_check(int(sal.get("hp")) < 2 and float(sal.get("_stun")) > 0.0, "the shockwave hurts and stuns a nearby salamander")
	sal.queue_free()
	# Frost Pour: ice on the Crypt's water, and a frozen enemy.
	await _change_scene(CRYPT)
	level = get_tree().current_scene
	p = get_tree().get_first_node_in_group("player")
	p.set("_invuln", 1000.0)
	GameState.select_power(2)
	_check(GameState.active_sign() == "aquarius", "select_power picks Aquarius")
	p.global_position = Vector2(-190, -1)
	p.velocity = Vector2.ZERO
	p.set("facing", -1)
	await _physics_frames(6)
	await _press("power")
	await _physics_frames(40)
	var slabs := get_tree().get_nodes_in_group("ice_slab")
	_check(not slabs.is_empty(), "Frost Pour freezes the water into an ice slab")
	if not slabs.is_empty():
		var slab := slabs[0] as Node2D
		_check(slab.position.x < -200.0 and absf(slab.position.y - 22.0) < 3.0, "the slab sits on the water ahead (at %s)" % [slab.position])
		p.global_position = slab.position + Vector2(0, -2)
		p.velocity = Vector2.ZERO
		await _physics_frames(10)
		_check(p.is_on_floor() and p.global_position.y < 24.0, "Feebus can stand on the ice")
	p.global_position = Vector2(40, -1)
	p.velocity = Vector2.ZERO
	p.set("facing", 1)
	await get_tree().create_timer(0.7).timeout # past the cooldown
	var glass: Node2D = (load("res://scripts/enemies/walker.gd") as GDScript).new()
	level.add_child(glass)
	glass.global_position = Vector2(105, 0)
	await _physics_frames(2)
	await _press("power")
	await _physics_frames(30)
	_check(is_instance_valid(glass) and bool(glass.call("is_frozen")), "Frost Pour freezes an enemy solid")
	if is_instance_valid(glass):
		glass.queue_free()
	# Shell Guard: blocks one hit, bounces a fireball back.
	GameState.select_power(3)
	p.global_position = Vector2(40, -1)
	p.set("_invuln", 0.0)
	await get_tree().create_timer(0.7).timeout
	await _press("power")
	_check(float(p.get("shell")) > 0.0, "Shell Guard raises the shell")
	var h := int(p.get("hearts"))
	var took := bool(p.call("take_damage", 1, p.global_position + Vector2(10, 0)))
	_check(not took and int(p.get("hearts")) == h, "the shell blocks a hit")
	_check(float(p.get("shell")) <= 0.0 and _sfx_is("shell_block"), "the shell is spent on the hit, with a clack")
	p.set("_invuln", 1000.0)
	await get_tree().create_timer(2.6).timeout
	await _press("power")
	var fb: Area2D = (load("res://scripts/enemies/projectile.gd") as GDScript).new()
	fb.set("velocity", Vector2(-120, 0))
	level.add_child(fb)
	fb.global_position = p.global_position + Vector2(40, -14)
	await _physics_frames(12)
	_check(is_instance_valid(fb) and bool(fb.get("reflected")) and (fb.get("velocity") as Vector2).x > 0.0,
		"the shell bounces a fireball back")
	if is_instance_valid(fb):
		fb.queue_free()
	GameState.reset_progress()

const NEST := "res://scenes/levels/nest.tscn"
const NAVE := "res://scenes/levels/test_level.tscn"
const LAVA := "res://scenes/microgames/lava_blaster.tscn"
const CRYPT := "res://scenes/levels/drowned_crypt.tscn"
const STAGE := "res://scenes/levels/concert_stage.tscn"
const GLASS := "res://scenes/microgames/glass_half_full.tscn"
const BACKBEAT := "res://scenes/microgames/backbeat.tscn"
const TITLE := "res://scenes/title.tscn"
const CATACOMBS := "res://scenes/levels/root_catacombs.tscn"
const SPIRES := "res://scenes/levels/bell_spires.tscn"
const ROOT_RUNNER := "res://scenes/microgames/root_runner.tscn"
const BELL_BOUNCE := "res://scenes/microgames/bell_bounce.tscn"

## Nest hub: console menu, launching a cartridge, returning, and doors.
func _key_event(key: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	ev.pressed = true
	return ev

func _triggers(key: Key, action: String) -> bool:
	return InputMap.event_is_action(_key_event(key), action)

## Controls screen: rebinding, swapping on conflict, saving, reset, hints.
func _selftest_controls(title: Node) -> void:
	InputSetup.reset_defaults()
	var menu: Node = title.call("open_controls")
	await get_tree().process_frame
	_check(menu != null, "the title opens the Controls screen")
	if menu == null:
		return
	menu.call("_start_rebind", "jump")
	_check(bool(menu.call("is_waiting")), "choosing a key waits for the new one")
	menu.call("take_key", KEY_Q)
	_check(_triggers(KEY_Q, "jump") and not _triggers(KEY_SPACE, "jump"), "jump rebinds to Q")
	_check(InputSetup.key_for("jump") != "" and InputSetup.key_for("jump") != "Space", "the hint shows the new jump key (%s)" % InputSetup.key_for("jump"))
	menu.call("_start_rebind", "attack")
	menu.call("take_key", KEY_Q)
	_check(_triggers(KEY_Q, "attack") and _triggers(KEY_X, "jump") and not _triggers(KEY_Q, "jump"),
		"taking another action's key swaps the two")
	menu.call("_start_rebind", "lasso")
	menu.call("take_key", KEY_UP)
	_check(_triggers(KEY_UP, "lasso") and not _triggers(KEY_UP, "jump"), "a spare key taken as a main key leaves its old action")
	menu.call("_start_rebind", "power")
	menu.call("take_key", KEY_ESCAPE)
	_check(_triggers(KEY_C, "power"), "Esc cancels a rebind")
	var cfg := ConfigFile.new()
	_check(cfg.load(InputSetup.SAVE_PATH) == OK and int(cfg.get_value("keys", "jump", 0)) == KEY_X, "rebinds are saved")
	InputSetup.reset_defaults()
	_check(_triggers(KEY_SPACE, "jump") and _triggers(KEY_UP, "jump") and _triggers(KEY_X, "attack") and _triggers(KEY_F, "lasso"),
		"Reset restores the default keys")
	menu.call("close")
	await get_tree().process_frame
	_check(title.get("_controls") == null, "Back closes the Controls screen")
	Input.parse_input_event(_key_event(KEY_A))
	var up := _key_event(KEY_A)
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().process_frame
	_check(InputSetup.device == "keys" and InputSetup.hint("jump") == InputSetup.key_for("jump"), "keyboard play shows key hints")
	InputSetup.set_device("pad")
	_check(InputSetup.hint("jump") == "A" and InputSetup.hint("lasso") == "RB", "gamepad play shows pad buttons")
	InputSetup.set_device("touch")
	_check(InputSetup.hint("jump") == "" and not InputSetup.shows_hints(), "touch play shows no key hints")
	InputSetup.set_device("keys")

## Jump reach: a held jump plus a quick flutter tap clears about 100 px,
## and the ledge assist lifts Feebus onto a ledge just above that.
func _jump_and_flutter() -> void:
	Input.action_press("jump")
	await get_tree().create_timer(0.3).timeout
	Input.action_release("jump")
	await _physics_frames(1)
	await _press("jump") # a quick tap, as on a touchscreen

func _selftest_jump() -> void:
	await _change_scene(NAVE)
	var level := get_tree().current_scene
	var p: CharacterBody2D = get_tree().get_first_node_in_group("player")
	if p == null:
		return
	p.set("_invuln", 1000.0)
	p.global_position = Vector2(-150, -2)
	p.velocity = Vector2.ZERO
	await _physics_frames(20)
	var y0 := p.global_position.y
	await _jump_and_flutter()
	var top := y0
	# Landing from that height squashes the sprite and kicks up dust.
	var squashed := false
	var dusty := false
	for i in 120:
		await get_tree().physics_frame
		top = minf(top, p.global_position.y)
		var sq: Vector2 = p.get("squash")
		if top < y0 - 40.0 and sq.y < 0.9 and sq.x > 1.1:
			squashed = true
			dusty = dusty or not get_tree().get_nodes_in_group("fx").is_empty()
	_check(y0 - top >= 92.0, "a held jump plus a tapped flutter rises over 90 px (rose %d)" % int(y0 - top))
	_check(squashed and dusty, "Feebus squashes and kicks up dust when he lands")
	await _physics_frames(60)
	var block := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	var ledge := roundf(y0 - top) + 8.0 # just out of reach of the jump itself
	rect.size = Vector2(60, ledge)
	shape.shape = rect
	shape.position = rect.size / 2.0
	block.add_child(shape)
	p.global_position = Vector2(-150, y0)
	p.velocity = Vector2.ZERO
	await _physics_frames(10)
	block.position = Vector2(p.global_position.x + 14.0, y0 - ledge)
	level.add_child(block)
	await _physics_frames(2)
	Input.action_press("move_right")
	_jump_and_flutter()
	for i in 72: # stop pushing once he is up, so he doesn't run off the far side
		await get_tree().physics_frame
		if p.is_on_floor() and p.global_position.y < y0 - 20.0:
			break
	Input.action_release("move_right")
	await _physics_frames(10)
	_check(p.is_on_floor() and p.global_position.y <= y0 - ledge + 1.0,
		"the ledge assist lifts Feebus onto a ledge just out of reach (y %d, top %d)" % [int(p.global_position.y - y0), -int(ledge)])
	block.queue_free()
	await _physics_frames(2)

## A level's exit plays the celebration: Feebus twirls the Lasso overhead,
## "Rikse Lasso!" and a fanfare, then the next level loads.
func _selftest_level_clear() -> void:
	await _change_scene(NAVE)
	var p: Node2D = get_tree().get_first_node_in_group("player")
	var door := _door_tagged("nave_end")
	if p == null or door == null:
		_check(false, "the Nave has its exit door")
		return
	p.global_position = door.global_position + Vector2(0, -1)
	await _physics_frames(6)
	await _press("attack")
	await get_tree().create_timer(0.5).timeout
	var clear := get_tree().get_nodes_in_group("level_clear")
	_check(not clear.is_empty() and bool(p.get("twirl")) and bool(p.get("cutscene")) and String(p.get("anim_override")) == "lasso",
		"a level's exit starts the celebration: Feebus twirls the Lasso overhead")
	_check(_sfx_is("level_clear"), "the celebration plays its fanfare")
	_check(not clear.is_empty() and String(clear[0].get_script().get_script_constant_map().get("TEXT", "")) == "Rikse Lasso!" and String(clear[0].get("subtitle")) == "BURNING NAVE CLEARED",
		"the celebration says Rikse Lasso! and names the level")
	_check(_scene_is(NAVE), "the next level waits for the celebration")
	for i in 25:
		if _scene_is(CATACOMBS):
			break
		await get_tree().create_timer(0.2).timeout
	_check(_scene_is(CATACOMBS), "after the celebration the next level loads")

func _pause_menu() -> Node:
	return get_tree().get_first_node_in_group("pause_menu")

func _pause_labels() -> Array:
	var out: Array = []
	for b in _pause_menu().get("_buttons"):
		out.append(b.text)
	return out

## Pause menu: opens on the pause action, pauses the game, resumes, and
## leaves for the Nest (at the world's door) or the title screen.
func _selftest_pause() -> void:
	await _change_scene(NEST)
	await _physics_frames(4)
	await _tap("pause")
	var menu := _pause_menu()
	_check(menu != null and bool(menu.call("is_open")) and get_tree().paused, "pause opens the pause menu and pauses the game")
	if menu == null:
		return
	_check(_pause_labels() == ["Resume", "Controls", "Title screen"], "the Nest's pause menu has Resume, Controls and Title screen (got %s)" % [_pause_labels()])
	var music: HSlider = menu.call("slider", "Music")
	var sound: HSlider = menu.call("slider", "SFX")
	_check(music != null and sound != null, "the pause menu has Music and Sound sliders")
	if music and sound:
		music.value = 5
		var bus := AudioServer.get_bus_index("Music")
		_check(is_equal_approx(Music.volume("Music"), 0.5) and absf(AudioServer.get_bus_volume_db(bus) - linear_to_db(0.5)) < 0.1,
			"the Music slider sets the music volume")
		sound.value = 0
		_check(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "Sound at 0 mutes sound effects")
		var cfg := ConfigFile.new()
		_check(cfg.load(Music.SETTINGS) == OK and is_equal_approx(float(cfg.get_value("volume", "Music", 0.0)), 0.5),
			"volumes are saved")
		music.value = 8
		sound.value = 8
		_check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "raising Sound unmutes it")
	await _tap("pause")
	_check(not bool(menu.call("is_open")) and not get_tree().paused, "pause again resumes")
	GameState.reach("catacombs")
	await _change_scene(CATACOMBS)
	await _physics_frames(4)
	await _tap("pause")
	menu = _pause_menu()
	_check(_pause_labels() == ["Resume", "Controls", "Return to the Nest", "Title screen"], "a level's pause menu can return to the Nest")
	menu.call("_open_controls")
	await get_tree().process_frame
	_check(menu.get("_controls") != null, "the pause menu opens Controls")
	(menu.get("_controls") as Node).call("close")
	await get_tree().process_frame
	_check(bool(menu.call("is_open")) and menu.get("_controls") == null, "closing Controls returns to the pause menu")
	menu.call("_to_nest")
	for i in 6:
		await get_tree().process_frame
	var p: Node2D = get_tree().get_first_node_in_group("player")
	var spawn: Vector2 = get_tree().current_scene.get("SPAWNS")["catacombs_door"] if _scene_is(NEST) else Vector2.INF
	_check(_scene_is(NEST) and not get_tree().paused and p != null and p.global_position.distance_to(spawn) < 24.0,
		"Return to the Nest lands at that world's door, unpaused")
	await _physics_frames(4)
	await _tap("pause")
	_pause_menu().call("_to_title")
	for i in 6:
		await get_tree().process_frame
	_check(_scene_is(TITLE) and not get_tree().paused, "Title screen leaves to the title, unpaused")

## Sends an action as a real input event (as the touch buttons do), so
## _unhandled_input handlers see it; _press only sets the polled state.
func _tap(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	var up := InputEventAction.new()
	up.action = action
	Input.parse_input_event(up)
	await get_tree().process_frame

func _press(action: String) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)
	await get_tree().physics_frame

func _selftest_hub() -> void:
	GameState.collect("cartridge", "cart_lava_blaster")
	await _change_scene(NEST)
	_check(_scene_is(NEST), "nest loads")
	var legends := get_tree().get_nodes_in_group("key_legend")
	_check(not legends.is_empty() and bool(legends[0].call("is_showing")), "the key legend shows when a room loads on a keyboard")
	var touch := get_tree().get_nodes_in_group("touch_controls")
	_check(not touch.is_empty() and not bool(touch[0].get("visible")), "on-screen buttons hide during keyboard play")
	if not touch.is_empty():
		var btns: Dictionary = touch[0].get("_buttons")
		var l: TouchScreenButton = btns["move_left"]["btn"]
		var r: TouchScreenButton = btns["move_right"]["btn"]
		var lc := l.position + l.texture_normal.get_size() / 2.0
		var rc := r.position + r.texture_normal.get_size() / 2.0
		var lw: float = (l.shape as RectangleShape2D).size.x if l.shape is RectangleShape2D else 0.0
		var rw: float = (r.shape as RectangleShape2D).size.x if r.shape is RectangleShape2D else 0.0
		_check(l.texture_normal.get_width() >= 76 and lc.x + lw / 2.0 >= rc.x - rw / 2.0 - 0.5,
			"the movement buttons are large and their touch areas meet with no gap")
	var p: Node2D = get_tree().get_first_node_in_group("player")
	var console: Node2D = get_tree().get_first_node_in_group("console")
	if p == null or console == null:
		_check(false, "nest has player and console")
		return
	p.global_position = console.global_position + Vector2(0, -1)
	await _physics_frames(6)
	_check(p.get("interactable") == console, "standing at the console offers PLAY")
	await _press("attack")
	await _physics_frames(2)
	var menus := get_tree().get_nodes_in_group("cartridge_menu")
	_check(menus.size() == 1 and get_tree().paused, "attack at the console opens the cartridge menu")
	if menus.is_empty():
		return
	menus[0].call("launch", "cart_lava_blaster")
	for i in 6:
		await get_tree().process_frame
	_check(_scene_is(LAVA) and not get_tree().paused, "menu launches Lava Blaster")
	await get_tree().create_timer(3.0).timeout # READY then a few seconds of play
	var game := get_tree().current_scene
	_check(game != null and int(game.get("state")) == 1, "Lava Blaster is running")
	game.set("score", 123)
	game.call("_game_over")
	_check(int(GameState.microgame_best.get("cart_lava_blaster", 0)) == 123, "microgame best score is saved")
	game.call("finish")
	for i in 6:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	_check(_scene_is(NEST), "finishing returns to the Nest")
	p = get_tree().get_first_node_in_group("player")
	var door := _door_tagged("nave_door")
	if p == null or door == null:
		_check(false, "nest has a door")
		return
	p.global_position = door.global_position + Vector2(0, -1)
	await _physics_frames(6)
	await _press("attack")
	for i in 6:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	_check(_scene_is(NAVE), "nest door leads to the Burning Nave")
	_check(_music_is("nave"), "the Burning Nave plays its track")
	p = get_tree().get_first_node_in_group("player")
	_check(p != null and absf(p.global_position.x - (-56.0)) < 30.0, "arrive beside the Nave's nest door")
	await _selftest_catacombs()

func _door_tagged(tag: String) -> Node2D:
	for d in get_tree().get_nodes_in_group("door"):
		if d.get("tag") == tag:
			return d
	return null

## Use the door with this tag in the current scene; true if it led to `to`.
func _use_door(tag: String, to: String) -> bool:
	var p: Node2D = get_tree().get_first_node_in_group("player")
	var door := _door_tagged(tag)
	if p == null or door == null:
		return false
	p.global_position = door.global_position + Vector2(0, -1)
	await _physics_frames(6)
	await _press("attack")
	for i in 6:
		await get_tree().process_frame
	# Level exits celebrate first ("Rikse Lasso!"), so allow a few seconds.
	for i in 25:
		if _scene_is(to):
			break
		await get_tree().create_timer(0.2).timeout
	await get_tree().create_timer(0.3).timeout
	return _scene_is(to)

## A level's Nest door is locked until the chain of exits reaches it, then
## opens as a shortcut.
func _selftest_chain(nest_tag: String, level_id: String, from_scene: String, from_tag: String, to: String, name: String) -> void:
	await _change_scene(NEST)
	var door := _door_tagged(nest_tag)
	_check(door != null and bool(door.call("is_locked")), "the %s's Nest door starts locked" % name)
	var stayed := not await _use_door(nest_tag, to)
	_check(stayed and _scene_is(NEST) and _sfx_is("door_locked"), "a locked Nest door rattles and stays shut")
	await _change_scene(from_scene)
	_check(await _use_door(from_tag, to), "the previous level's exit leads into the %s" % name)
	var p: Node2D = get_tree().get_first_node_in_group("player")
	_check(p != null and absf(p.global_position.x) < 30.0, "arrive at the %s's start" % name)
	_check(GameState.has_reached(level_id), "reaching the %s is saved" % name)
	await _change_scene(NEST)
	door = _door_tagged(nest_tag)
	_check(door != null and not bool(door.call("is_locked")), "the %s's Nest door is now open" % name)

## Root Catacombs: reached from the Nave's exit; bone bridges give way.
func _selftest_catacombs() -> void:
	await _selftest_chain("catacombs_door", "catacombs", NAVE, "nave_end", CATACOMBS, "Root Catacombs")
	_check(await _use_door("catacombs_door", CATACOMBS), "nest door leads to the Root Catacombs")
	_check(_music_is("catacombs"), "the Root Catacombs play their track")
	_check(_has_pickup("cart_root_runner"), "the Root Runner cartridge is in the Root Catacombs")
	_check(get_tree().get_nodes_in_group("enemy").size() >= 7, "the catacombs have their skulls and snappers")
	var p: Node2D = get_tree().get_first_node_in_group("player")
	var bridge: Node2D = null
	for b in get_tree().get_nodes_in_group("crumble"):
		if bridge == null or (b as Node2D).position.x < bridge.position.x:
			bridge = b
	if p and bridge:
		p.set("_invuln", 1000.0)
		p.global_position = bridge.global_position + Vector2(24, -2)
		p.velocity = Vector2.ZERO
		p.set("spawn_point", Vector2(520, -20))
		await get_tree().create_timer(0.8).timeout
		_check(not bool(bridge.call("is_solid")), "a bone bridge gives way under Feebus")
		await get_tree().create_timer(3.0).timeout
		_check(bool(bridge.call("is_solid")), "a fallen bone bridge is rebuilt")
	else:
		_check(false, "the catacombs have bone bridges")
	await _selftest_spires()

## Bell Spires: reached from the Catacombs' exit; gusts push Feebus.
func _selftest_spires() -> void:
	await _selftest_chain("spires_door", "spires", CATACOMBS, "catacombs_end", SPIRES, "Bell Spires")
	_check(await _use_door("spires_door", SPIRES), "nest door leads to the Bell Spires")
	_check(_music_is("spires"), "the Bell Spires play their track")
	_check(_has_pickup("cart_bell_bounce"), "the Bell Bounce cartridge is in the Bell Spires")
	_check(get_tree().get_nodes_in_group("enemy").size() >= 6, "the spires have their crows and bells")
	var p: Node2D = get_tree().get_first_node_in_group("player")
	var zone: Node2D = null
	for z in get_tree().get_nodes_in_group("wind_zone"):
		if zone == null or (z as Node2D).get("x0") < zone.get("x0"):
			zone = z
	if p and zone:
		p.set("_invuln", 1000.0)
		p.global_position = Vector2(600, -6) # on the second half of the first bridge
		p.velocity = Vector2.ZERO
		await _physics_frames(6)
		zone.call("_go", 2) # force a gust
		var x0 := p.global_position.x
		await get_tree().create_timer(0.3).timeout
		_check(p.global_position.x < x0 - 12.0, "a gust blows Feebus along the bridge")
	else:
		_check(false, "the spires have wind zones")
	await _selftest_crypt()

## Drowned Crypt: reached from the Spires' exit, deep water costs a feather.
func _selftest_crypt() -> void:
	await _selftest_chain("crypt_door", "crypt", SPIRES, "spires_end", CRYPT, "Drowned Crypt")
	_check(await _use_door("crypt_door", CRYPT), "nest door leads to the Drowned Crypt")
	var p: Node2D
	_check(_music_is("crypt"), "the Drowned Crypt plays its track")
	var m := get_node("/root/Music")
	m.call("play", "nest")
	await get_tree().create_timer(0.3).timeout
	m.call("play", "crypt")
	await get_tree().create_timer(1.2).timeout # past every pending fade
	_check(_music_is("crypt"), "quick track changes never silence the music")
	p = get_tree().get_first_node_in_group("player")
	if p == null:
		return
	_check(get_tree().get_nodes_in_group("enemy").size() >= 8, "crypt has its tumblers and motes")
	_check(_has_pickup("cart_glass_half_full"), "the Glass Half Full cartridge is in the Drowned Crypt")
	var before := int(p.get("hearts"))
	p.set("_invuln", 1000.0) # only the water should cost a feather
	p.global_position = Vector2(360, 40) # in the first water gap
	await _physics_frames(4)
	await get_tree().process_frame
	_check(int(p.get("hearts")) == before - 1 and p.global_position.y < 0.0, "falling in deep water costs a feather and respawns")
	await _selftest_stage()

## Concert Stage: planes hurt, a truss shields, the finale plays the solo
## and returns to the Nest.
func _selftest_stage() -> void:
	await _selftest_chain("stage_door", "stage", CRYPT, "crypt_end", STAGE, "Concert Stage")
	_check(await _use_door("stage_door", STAGE), "nest door leads to the Concert Stage")
	var p: Node2D
	_check(_music_is("stage"), "the Concert Stage plays its track")
	_check(_has_pickup("cart_backbeat"), "the Backbeat cartridge is on the Concert Stage")
	p = get_tree().get_first_node_in_group("player")
	if p == null:
		return
	# Planes drop while Feebus is in a zone.
	p.global_position = Vector2(820, -1)
	p.set("spawn_point", p.global_position)
	await get_tree().create_timer(0.8).timeout
	var planes := 0
	for n in get_tree().current_scene.get_children():
		if n.get_script() == load("res://scripts/enemies/falling_plane.gd"):
			planes += 1
	_check(planes > 0, "planes fall while Feebus is on stage")
	# Away from the zones, so only the test's own plane is in play.
	p.global_position = Vector2(150, -1)
	p.set("spawn_point", p.global_position)
	await _physics_frames(10)
	var before := int(p.get("hearts"))
	var plane: Node2D = (load("res://scripts/enemies/falling_plane.gd") as GDScript).new()
	get_tree().current_scene.add_child(plane)
	plane.global_position = p.global_position + Vector2(0, 1)
	await get_tree().create_timer(2.5).timeout
	_check(int(p.get("hearts")) == before - 1, "a plane landing on Feebus costs a feather")
	_check(not is_instance_valid(plane), "the plane is gone after its blast")
	# Under a truss the plane hits the truss instead (zone aims at the first surface).
	await get_tree().create_timer(1.2).timeout # past invulnerability
	before = int(p.get("hearts"))
	var zone: Node2D = (load("res://scripts/levels/plane_zone.gd") as GDScript).new()
	zone.set("x0", 330.0)
	zone.set("x1", 370.0)
	zone.set("interval", 0.3)
	get_tree().current_scene.add_child(zone)
	p.global_position = Vector2(350, -1) # under the truss at x 300..396, y -60
	await get_tree().create_timer(2.5).timeout
	_check(int(p.get("hearts")) == before, "a truss overhead shields Feebus from planes")
	zone.queue_free()
	# Finale: open the exit door, Feebus drums, ends up in the Nest.
	var finale := _door_tagged("stage_end")
	if finale == null:
		_check(false, "the stage has its finale door")
		return
	p.global_position = finale.global_position + Vector2(0, -1)
	await _physics_frames(6)
	await _press("attack")
	await get_tree().create_timer(2.8).timeout
	_check(bool(p.get("cutscene")) and _sfx_is("drum_solo"), "the exit door starts the drum solo")
	await get_tree().create_timer(7.0).timeout # the solo ends 9.15 s in
	_check(not get_tree().get_nodes_in_group("level_clear").is_empty() and bool(p.get("twirl")),
		"after the solo Feebus twirls the Lasso (Rikse Lasso!)")
	await get_tree().create_timer(3.0).timeout
	_check(_scene_is(NEST), "after the solo Feebus is back in the Nest")
	await _selftest_microgames()

func _has_pickup(item_id: String) -> bool:
	for c in get_tree().get_nodes_in_group("collectible"):
		if c.get("item_id") == item_id:
			return true
	return false

## Launches a cartridge from the console menu; returns the running game or null.
func _launch_cart(cart_id: String, scene: String) -> Node:
	GameState.collect("cartridge", cart_id)
	await _change_scene(NEST)
	var p: Node2D = get_tree().get_first_node_in_group("player")
	var console: Node2D = get_tree().get_first_node_in_group("console")
	if p == null or console == null:
		return null
	p.global_position = console.global_position + Vector2(0, -1)
	await _physics_frames(6)
	await _press("attack")
	await _physics_frames(2)
	var menus := get_tree().get_nodes_in_group("cartridge_menu")
	if menus.is_empty():
		return null
	menus[0].call("launch", cart_id)
	for i in 6:
		await get_tree().process_frame
	return get_tree().current_scene if _scene_is(scene) else null

## The two newer cartridges: each launches, plays, saves a best and returns.
func _touch(at: Vector2, down: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = at
	t.pressed = down
	# Straight to the viewport in its own coordinates: the headless window
	# has no size, so window-to-viewport mapping would scramble positions.
	get_viewport().push_input(t, true)

func _selftest_microgames() -> void:
	var game := await _launch_cart("cart_glass_half_full", GLASS)
	_check(game != null, "menu launches Glass Half Full")
	if game:
		game.call("_start")
		game.set("_spawn_t", 999.0) # only the test's own drops fall
		# Touch steering: holding the left panel moves the glass left, the
		# right panel right, and a tap in the middle doesn't steer.
		var prev_device: String = InputSetup.device
		var pads: SteerPads = game.get("_pads")
		var x0: float = game.get("glass_x")
		_touch(pads.left_rect().get_center(), true)
		await get_tree().create_timer(0.4).timeout
		_touch(pads.left_rect().get_center(), false)
		var x1: float = game.get("glass_x")
		_check(x1 < x0 - 10.0 and pads.visible, "Glass Half Full: holding the left panel steers left (moved %d)" % int(x1 - x0))
		_touch(pads.right_rect().get_center(), true)
		await get_tree().create_timer(0.4).timeout
		_touch(pads.right_rect().get_center(), false)
		var x2: float = game.get("glass_x")
		_check(x2 > x1 + 10.0, "Glass Half Full: holding the right panel steers right (moved %d)" % int(x2 - x1))
		var mid := Screen.visible_size(get_viewport()) / 2.0
		_touch(mid, true)
		await get_tree().create_timer(0.3).timeout
		_touch(mid, false)
		_check(absf(float(game.get("glass_x")) - x2) < 0.5, "Glass Half Full: a touch in the middle doesn't steer")
		InputSetup.set_device(prev_device)
		var gx: float = game.get("glass_x")
		game.call("spawn", 0, gx, 60.0)
		await get_tree().create_timer(2.4).timeout
		_check(int(game.get("fill")) == 1, "Glass Half Full: a caught drip fills the glass")
		gx = game.get("glass_x")
		game.call("spawn", 1, gx, 60.0)
		await get_tree().create_timer(2.4).timeout
		_check(int(game.get("lives")) == 2 and int(game.get("fill")) == 0, "Glass Half Full: a caught germ shatters the glass")
		game.set("score", 77)
		game.call("_game_over")
		_check(int(GameState.microgame_best.get("cart_glass_half_full", 0)) == 77, "Glass Half Full saves its best")
		game.call("finish")
		for i in 6:
			await get_tree().process_frame
		_check(_scene_is(NEST), "Glass Half Full returns to the Nest")
	game = await _launch_cart("cart_backbeat", BACKBEAT)
	_check(game != null, "menu launches Backbeat")
	if game:
		game.call("_start")
		var notes: Array = game.get("notes")
		var first: Array = notes[0]
		while float(game.get("song_t")) < float(first[0]) - 0.02:
			await get_tree().process_frame
		game.call("press_lane", int(first[1]))
		_check(int(game.get("combo")) == 1 and int(game.get("score")) > 0, "Backbeat: a hit on the beat scores")
		game.call("press_lane", (int(first[1]) + 1) % 3)
		_check(int(game.get("combo")) == 1, "Backbeat: a stray hit doesn't count")
		game.call("_game_over")
		_check(int(GameState.microgame_best.get("cart_backbeat", 0)) > 0, "Backbeat saves its best")
		game.call("finish")
		for i in 6:
			await get_tree().process_frame
		_check(_scene_is(NEST), "Backbeat returns to the Nest")
	game = await _launch_cart("cart_root_runner", ROOT_RUNNER)
	_check(game != null, "menu launches Root Runner")
	if game:
		game.call("_start")
		game.set("_spawn_d", 99999.0) # only the test's own stones fall
		var tx: float = game.get("tip_x")
		var tip_y := 44.0 # Root Runner TIP_Y
		game.call("spawn", 0, tx, tip_y + 12.0)
		await get_tree().create_timer(1.0).timeout
		_check(int(game.get("lives")) == 2, "Root Runner: a stone snaps the root")
		await get_tree().create_timer(1.3).timeout # past the grace
		var before := int(game.get("score"))
		game.call("spawn", 2, float(game.get("tip_x")), tip_y + 10.0)
		await get_tree().create_timer(1.0).timeout
		_check(int(game.get("score")) >= before + 25, "Root Runner: water pockets score")
		game.call("_game_over")
		_check(int(GameState.microgame_best.get("cart_root_runner", 0)) > 0, "Root Runner saves its best")
		game.call("finish")
		for i in 6:
			await get_tree().process_frame
		_check(_scene_is(NEST), "Root Runner returns to the Nest")
	game = await _launch_cart("cart_bell_bounce", BELL_BOUNCE)
	_check(game != null, "menu launches Bell Bounce")
	if game:
		game.call("_start")
		game.call("launch")
		var bells: Array = game.get("bells")
		var c: Vector2 = (bells[bells.size() - 1] as Array)[0] # bottom row
		game.set("ball", c + Vector2(0, 10))
		game.set("vel", Vector2(0, -60))
		await get_tree().create_timer(0.4).timeout
		_check(int(game.call("_bells_left")) == bells.size() - 1 and int(game.get("score")) > 0, "Bell Bounce: the clapper rings a bell")
		game.set("ball", Vector2(80, 140))
		game.set("vel", Vector2(0, 90))
		await get_tree().create_timer(0.3).timeout
		_check(int(game.get("balls")) == 2 and bool(game.get("held")), "Bell Bounce: a missed clapper costs a ball")
		game.call("_game_over")
		_check(int(GameState.microgame_best.get("cart_bell_bounce", 0)) > 0, "Bell Bounce saves its best")
		game.call("finish")
		for i in 6:
			await get_tree().process_frame
		_check(_scene_is(NEST), "Bell Bounce returns to the Nest")
