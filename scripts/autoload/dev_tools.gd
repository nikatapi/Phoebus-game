extends Node
## Dev-only screenshot runner and gameplay self-test used by CI.
##   godot --headless ++ --selftest   prints SELFTEST PASS/FAIL lines, exit 1 on failure Does nothing unless user args ask:
##   godot ... ++ --shots=0,1000,1600 --shot-dir=/abs/path [--unlock=aries,leo]
## Teleports Feebus to each x, waits for the camera and animations to settle,
## saves shot_<i>.png, then quits.

func _ready() -> void:
	var xs: Array[float] = []
	var dir := "user://shots"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			for part in a.substr(8).split(","):
				xs.append(float(part))
		elif a.begins_with("--shot-dir="):
			dir = a.substr(11)
		elif a.begins_with("--unlock="): # preview UI states, e.g. --unlock=aries,leo
			for id in a.substr(9).split(","):
				GameState.unlock_sign(id)
	if "--selftest" in OS.get_cmdline_user_args():
		_selftest()
	elif not xs.is_empty():
		_run(xs, dir)

func _run(xs: Array[float], dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(1.0).timeout
	for i in xs.size():
		# Untyped on purpose: an autoload must not reference game classes that
		# preload textures, or a fresh --import parses them before the PNGs exist.
		var p: Node2D = get_tree().get_first_node_in_group("player")
		if p:
			p.global_position = Vector2(xs[i], -30)
			p.set("spawn_point", p.global_position)
		await get_tree().create_timer(1.6).timeout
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

func _selftest() -> void:
	await get_tree().create_timer(0.5).timeout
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
	for e in [["serpent", "res://scripts/enemies/walker.gd", 1],
			["salamander", "res://scripts/enemies/charger.gd", 2],
			["drake", "res://scripts/enemies/shooter.gd", 2]]:
		p.global_position = spot
		p.velocity = Vector2.ZERO
		p.set("facing", 1)
		var enemy: Node2D = load(e[1]).new()
		enemy.position = spot + Vector2(22, 0)
		level.add_child(enemy)
		await _physics_frames(3)
		for hit in int(e[2]):
			if is_instance_valid(enemy):
				p.global_position = Vector2(enemy.global_position.x - 22.0, spot.y)
				p.set("facing", 1)
				await _physics_frames(1)
			p.call("_peck")
			await _physics_frames(2)
			await get_tree().create_timer(0.32).timeout # peck cooldown
		_check(bool(enemy.get("_dead")) or not is_instance_valid(enemy), "head-butt kills %s" % e[0])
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
	print("SELFTEST DONE fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
