extends Node2D
## GLASS HALF FULL, the Drowned Crypt's cartridge microgame.
##
## A cold blue LCD. Clean water drips from the cracked ceiling; steer a
## glass to catch it. Five drops fill the glass and it is drunk for a bonus
## that grows with every glass in a row. Germs (little spiky motes) fall too:
## catch one and the glass shatters, costing a life and the streak. Golden
## drops are worth five. Drag anywhere to steer on touch, left/right on keys
## or a pad. 60 seconds, 3 lives; best score saved.
## Drawn at 160x144 and scaled by a whole number to fit any screen.

const LCD := Vector2i(160, 144)
const SHADES := [Color("0b1a2c"), Color("24506e"), Color("5aa0c8"), Color("b8e4f4")] # dark .. light
const BODY := Color("1a2230")
const BODY_LIGHT := Color("2e3a4c")
const TRIM := Color("8ac8e8")
const CART_ID := "cart_glass_half_full"

const ROUND_TIME := 60.0
const LIVES := 3
const GLASS_SPEED := 120.0
const GLASS_Y := 124.0
const FULL := 5
const DROP_POINTS := 5
const GLASS_BONUS := 40     # x the streak
const CATCH_R := 7.0

const GLASS := [
	"x.........x",
	"x.........x",
	"x.........x",
	"x.........x",
	".x.......x.",
	".x.......x.",
	".x.......x.",
	"..xxxxxxx..",
	".....x.....",
	"...xxxxx...",
]
const DROP := [
	"..x..",
	"..x..",
	".xxx.",
	"xxoxx",
	"xxxxx",
	".xxx.",
]
const GERM := [
	"x..x..x",
	".x.x.x.",
	"..xxx..",
	"xxxoxxx",
	"..xxx..",
	".x.x.x.",
	"x..x..x",
]

enum State { READY, PLAY, OVER }

var state := State.READY
var glass_x := 80.0
var target_x := -1.0
var lives := LIVES
var score := 0
var best := 0
var new_best := false
var time_left := ROUND_TIME
var fill := 0
var streak := 0
var falling: Array = [] # [pos: Vector2, speed: float, kind: 0 drop / 1 germ / 2 gold, age, spawn x]
var bursts: Array = []  # [pos, t, kind]
var _state_t := 0.0
var _spawn_t := 0.8
var _flash := 0.0
var _scale := 2
var _origin := Vector2.ZERO
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	Music.stop()
	RenderingServer.set_default_clear_color(Color("080c14"))
	best = int(GameState.microgame_best.get(CART_ID, 0))
	_layout()
	get_viewport().size_changed.connect(_layout)

func _layout() -> void:
	var vis := Screen.visible_size(get_viewport())
	_scale = maxi(1, int(min((vis.x - 24.0) / LCD.x, (vis.y - 40.0) / LCD.y)))
	_origin = ((vis - Vector2(LCD) * _scale) / 2.0 + Vector2(0, -6)).round()
	queue_redraw()

# --- Input ---------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		finish()
		return
	var tap := false
	var pointer := Vector2(-1, -1)
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		tap = t.pressed
		pointer = t.position if t.pressed else Vector2(-1, -1)
		if not t.pressed:
			target_x = -1.0
	elif event is InputEventScreenDrag:
		pointer = (event as InputEventScreenDrag).position
	elif event is InputEventMouseButton:
		var m := event as InputEventMouseButton
		tap = m.pressed and m.button_index == MOUSE_BUTTON_LEFT
		if tap:
			pointer = m.position
		elif m.button_index == MOUSE_BUTTON_LEFT:
			target_x = -1.0
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			pointer = mm.position
	if pointer.x >= 0.0:
		target_x = (pointer.x - _origin.x) / _scale
	var confirm := tap or event.is_action_pressed("jump") or event.is_action_pressed("attack")
	if confirm:
		if state == State.READY:
			_start()
		elif state == State.OVER and _state_t > 0.8:
			finish()

func _start() -> void:
	state = State.PLAY
	_state_t = 0.0

## Leave the cartridge and return to the console in the Nest.
func finish() -> void:
	GameState.go_to(Cartridges.NEST, "console")

# --- Simulation ----------------------------------------------------------------

func _process(delta: float) -> void:
	_state_t += delta
	_flash = maxf(_flash - delta, 0.0)
	for b in bursts:
		b[1] += delta
	bursts = bursts.filter(func(b: Array) -> bool: return b[1] < 0.4)
	match state:
		State.READY:
			if _state_t > 2.5:
				_start()
		State.PLAY:
			_play(delta)
	queue_redraw()

func _play(delta: float) -> void:
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		score += lives * 50 # survival bonus
		_game_over()
		return
	var dir := Input.get_axis("move_left", "move_right")
	if target_x >= 0.0 and absf(dir) < 0.1:
		dir = clampf((target_x - glass_x) / 6.0, -1.0, 1.0)
	glass_x = clampf(glass_x + dir * GLASS_SPEED * delta, 8.0, LCD.x - 8.0)
	# More drips and more germs as the clock runs down.
	var k := (ROUND_TIME - time_left) / ROUND_TIME
	_spawn_t -= delta
	if _spawn_t <= 0.0:
		_spawn_t = lerpf(0.85, 0.4, k) * _rng.randf_range(0.7, 1.3)
		var roll := _rng.randf()
		var kind := 1 if roll < lerpf(0.22, 0.42, k) else (2 if roll > 0.95 else 0)
		spawn(kind, _rng.randf_range(8, LCD.x - 8), lerpf(30, 58, k) * _rng.randf_range(0.85, 1.15))
	var keep: Array = []
	for f in falling:
		f[0].y += f[1] * delta
		f[3] += delta
		if f[2] == 1: # germs wobble around where they started
			f[0].x = clampf(float(f[4]) + sin(float(f[3]) * 4.0) * 5.0, 4.0, LCD.x - 4.0)
		if absf(f[0].y - (GLASS_Y - 4.0)) < 4.0 and absf(f[0].x - glass_x) < CATCH_R:
			_catch(int(f[2]), f[0])
			continue
		if f[0].y >= LCD.y - 6:
			bursts.append([Vector2(f[0].x, LCD.y - 7), 0.0, f[2]])
			continue
		keep.append(f)
	falling = keep

func spawn(kind: int, x: float, speed: float) -> void:
	falling.append([Vector2(x, 6), speed, kind, 0.0, x])

func _catch(kind: int, at: Vector2) -> void:
	if kind == 1:
		bursts.append([at, 0.0, 1])
		_flash = 0.3
		fill = 0
		streak = 0
		lives -= 1
		if lives <= 0:
			_game_over()
		return
	var amount := 5 if kind == 2 else 1
	score += DROP_POINTS * amount
	fill = mini(fill + amount, FULL)
	bursts.append([at, 0.2, 0])
	if fill >= FULL:
		streak += 1
		score += GLASS_BONUS * streak
		fill = 0
		bursts.append([Vector2(glass_x, GLASS_Y - 10), 0.0, 2])

func _game_over() -> void:
	state = State.OVER
	_state_t = 0.0
	new_best = GameState.record_score(CART_ID, score)
	best = maxi(best, score)

# --- Drawing -------------------------------------------------------------------

func _draw() -> void:
	var s := float(_scale)
	var screen := Rect2(_origin, Vector2(LCD) * s)
	var body := screen.grow_individual(14, 14, 14, 26)
	draw_rect(body, BODY)
	draw_rect(Rect2(body.position, Vector2(body.size.x, 2)), BODY_LIGHT)
	draw_rect(screen.grow(4), Color("06080c"))
	draw_rect(screen.grow(5), TRIM, false, 1.0)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(body.position.x, body.end.y - 8), "GLASS HALF FULL", HORIZONTAL_ALIGNMENT_CENTER, body.size.x, 10, TRIM)
	draw_circle(Vector2(body.position.x + 10, body.end.y - 12), 2.0, Color("3cd8ff"))

	draw_set_transform(_origin, 0.0, Vector2(s, s))
	draw_rect(Rect2(Vector2.ZERO, Vector2(LCD)), SHADES[0] if _flash <= 0.0 else SHADES[1])
	draw_rect(Rect2(0, 0, LCD.x, 4), SHADES[1])                                  # cracked ceiling
	for x in range(3, LCD.x, 9):
		draw_rect(Rect2(x, 4, 1, 1 + (x / 9) % 3), SHADES[1])
	draw_rect(Rect2(0, LCD.y - 6, LCD.x, 6), SHADES[1])                          # flagstones
	for x in range(0, LCD.x, 10):
		draw_rect(Rect2(x, LCD.y - 6, 1, 6), SHADES[0])
	for f in falling:
		match int(f[2]):
			0: _pattern(DROP, f[0], SHADES[2], SHADES[3])
			1: _pattern(GERM, f[0], SHADES[3], SHADES[1])
			2: _pattern(DROP, f[0], SHADES[3], SHADES[0])
	# the glass and its water
	var lvl := int(round(7.0 * fill / FULL))
	for i in lvl:
		var y := GLASS_Y + 2 - i
		var half := 4 if i < 3 else 5
		draw_rect(Rect2(round(glass_x) - half + 1, y, half * 2 - 1, 1), SHADES[2])
	if _flash <= 0.0 or int(_flash * 20.0) % 2 == 0:
		_pattern(GLASS, Vector2(glass_x, GLASS_Y), SHADES[3], SHADES[2])
	for b in bursts:
		var t: float = b[1] / 0.4
		var col: Color = SHADES[3] if int(b[2]) != 0 else SHADES[2]
		for i in 6:
			var v := Vector2.from_angle(TAU * i / 6.0 - PI / 2.0) * (2.0 + 9.0 * t)
			draw_rect(Rect2((b[0] + v).round(), Vector2(1, 1)), col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var ink: Color = SHADES[3]
	var top := _origin.y + 6.0 * s
	_text("SCORE %d" % score, Vector2(_origin.x + 4 * s, top + 8), 10, ink)
	_text("%02d" % int(ceil(time_left)), Vector2(_origin.x + LCD.x * s / 2.0 - 8, top + 8), 10, ink)
	_text("x%d" % streak if streak > 0 else "", Vector2(_origin.x + LCD.x * s / 2.0 + 18, top + 8), 10, SHADES[2])
	for i in lives:
		_pattern_at_screen(GLASS, Vector2(_origin.x + (LCD.x - 10 - i * 13) * s, top), ink)
	match state:
		State.READY:
			_center("GLASS HALF FULL", screen, -24, 16, ink)
			_center("Catch the drips, dodge the germs", screen, 0, 9, ink)
			_center(InputSetup.press_word() + " TO START" if int(_state_t * 2.0) % 2 == 0 else "", screen, 22, 10, ink)
			if InputSetup.shows_hints():
				_center(InputSetup.steer_hint(), screen, 38, 9, ink)
		State.OVER:
			_center("TIME UP" if lives > 0 else "SHATTERED", screen, -26, 16, ink)
			_center("SCORE %d" % score, screen, -4, 12, ink)
			_center("NEW BEST!" if new_best else "BEST %d" % best, screen, 14, 10, ink)
			if _state_t > 0.8:
				_center(InputSetup.press_word() + " TO RETURN", screen, 34, 9, ink)

func _pattern(rows: Array, center: Vector2, ink: Color, hi: Color) -> void:
	var w: int = String(rows[0]).length()
	var h: int = rows.size()
	var o := (center - Vector2(w, h) / 2.0).round()
	for y in h:
		var row: String = rows[y]
		for x in w:
			var c := row[x]
			if c == "x":
				draw_rect(Rect2(o.x + x, o.y + y, 1, 1), ink)
			elif c == "o":
				draw_rect(Rect2(o.x + x, o.y + y, 1, 1), hi)

func _pattern_at_screen(rows: Array, at: Vector2, ink: Color) -> void:
	var px := maxf(1.0, _scale / 2.0)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] != ".":
				draw_rect(Rect2(at + Vector2(x, y) * px, Vector2(px, px)), ink)

func _text(t: String, at: Vector2, size: int, col: Color) -> void:
	draw_string(ThemeDB.fallback_font, at.round(), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _center(t: String, r: Rect2, dy: float, size: int, col: Color) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(r.position.x, round(r.get_center().y + dy)), t,
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size, col)
