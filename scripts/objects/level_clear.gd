class_name LevelClear
extends CanvasLayer
## The end-of-level celebration, played when Feebus uses a level's exit:
## he stands still and twirls the Lasso over his head like a cowboy while
## "Rikse Lasso!" pops up in gold with a burst of sparks and falling stars,
## to a short fanfare. Then the exit carries on to the next scene.
##   await LevelClear.celebrate(player, "BELL SPIRES")

const TEXT := "Rikse Lasso!"
const DURATION := 2.6
const POP := 0.25
const GOLD := Color("ffd25a")
const SHADOW := Color("8a1a20")
const INK := Color("efe3c6")

var subtitle := ""
var _t := 0.0
var _font: Font
var _art: _Art

func _enter_tree() -> void:
	add_to_group("level_clear")

func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = UiFont.head()
	_art = _Art.new()
	_art.owner_clear = self
	add_child(_art)

## Plays the celebration on `player` and resolves when it is over.
static func celebrate(player: Player, place: String) -> void:
	var c := LevelClear.new()
	c.subtitle = (place + " cleared").to_upper() if place != "" else "LEVEL CLEARED"
	player.get_tree().current_scene.add_child(c)
	await c.run(player)
	c.queue_free()

func run(player: Player) -> void:
	player.cutscene = true
	player.velocity.x = 0.0
	player.anim_override = "lasso"
	player.twirl = true
	Music.stop()
	Sfx.play("level_clear")
	await get_tree().create_timer(DURATION).timeout
	player.twirl = false
	player.anim_override = ""
	player.cutscene = false

func _process(delta: float) -> void:
	_t += delta
	_art.queue_redraw()

class _Art extends Control:
	var owner_clear: LevelClear
	var _stars: Array = [] # [x 0..1, speed, phase, size]

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 26:
			_stars.append([rng.randf(), rng.randf_range(50, 110), rng.randf() * TAU, 1 + rng.randi() % 2])

	func _draw() -> void:
		var c := owner_clear
		var vis := Screen.visible_size(get_viewport())
		var safe := Screen.safe_rect(get_viewport())
		var t := c._t
		var centre := Vector2(vis.x / 2.0, safe.position.y + vis.y * 0.2)
		# falling gold stars over the whole screen
		for s in _stars:
			var y := fmod(-20.0 + t * float(s[1]) + float(s[2]) * 40.0, vis.y + 20.0)
			var x := float(s[0]) * vis.x + sin(t * 3.0 + float(s[2])) * 6.0
			_star(Vector2(x, y).round(), int(s[3]), Color(LevelClear.GOLD, 0.85))
		# a ring of sparks bursting out behind the words
		if t < 1.0:
			for i in 16:
				var v := Vector2.from_angle(TAU * i / 16.0) * Vector2(1.6, 1.0)
				var p := centre + v * (20.0 + 170.0 * t)
				draw_rect(Rect2(p.round(), Vector2(3, 3)), Color(LevelClear.GOLD, 1.0 - t))
		# the words pop in and settle
		var k := clampf(t / LevelClear.POP, 0.0, 1.0)
		# Jersey 15 only at whole multiples of 15 px: pops 15, 30, 60, settles at 45
		var size := 15 * clampi(int(roundf(lerpf(1.0, 3.0, k) + sin(k * PI) * 1.2)), 1, 4)
		var fade := clampf((LevelClear.DURATION - t) / 0.3, 0.0, 1.0)
		var font := c._font if c._font else ThemeDB.fallback_font
		var at := Vector2(0, centre.y + size * 0.35)
		draw_string(font, at + Vector2(3, 3), LevelClear.TEXT, HORIZONTAL_ALIGNMENT_CENTER, vis.x, size, Color(LevelClear.SHADOW, fade))
		draw_string(font, at, LevelClear.TEXT, HORIZONTAL_ALIGNMENT_CENTER, vis.x, size, Color(LevelClear.GOLD, fade))
		if t > 0.35:
			var a := clampf((t - 0.35) / 0.3, 0.0, 1.0) * fade
			draw_string(ThemeDB.fallback_font, Vector2(0, centre.y + 40), c.subtitle, HORIZONTAL_ALIGNMENT_CENTER, vis.x, 10, Color(LevelClear.INK, a))

	func _star(p: Vector2, s: int, col: Color) -> void:
		draw_rect(Rect2(p - Vector2(s, 0), Vector2(s * 2 + 1, 1)), col)
		draw_rect(Rect2(p - Vector2(0, s), Vector2(1, s * 2 + 1)), col)
