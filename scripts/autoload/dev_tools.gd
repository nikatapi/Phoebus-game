extends Node
## Dev-only screenshot runner used by CI. Does nothing unless user args ask:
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
	if not xs.is_empty():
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
