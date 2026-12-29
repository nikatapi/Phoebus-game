extends Node2D
## ROOT RUNNER, the Root Catacombs' cartridge microgame.
##
## A peat-green LCD. A root tip grows down through the soil while the earth
## scrolls up past it; steer it left and right around stones and buried
## bones, and drink the water pockets for points. Depth scores too, and the
## soil speeds up the deeper it goes. Hitting a stone snaps the tip (a life,
## a moment of grace). Drag anywhere to steer on touch, left/right on keys or
## a pad. 3 lives, no clock; best score saved.
## Drawn at 160x144 and scaled by a whole number to fit any screen.

const LCD := Vector2i(160, 144)
const SHADES := [Color("101a0c"), Color("2e4a1c"), Color("6a8a34"), Color("c8dc8a")] # dark .. light
const BODY := Color("1e1a12")
const BODY_LIGHT := Color("34301e")
const TRIM := Color("a8c060")
const CART_ID := "cart_root_runner"

const LIVES := 3
const TIP_Y := 44.0
const STEER := 90.0
const SPEED_START := 28.0
const SPEED_MAX := 72.0
const SPEED_RAMP := 0.6     # px/s gained per second
const WATER_POINTS := 25
const DEPTH_PER_POINT := 4.0
const GRACE := 1.2
const HIT_R := 3.0

const STONE := [
	"..xxxx..",
	".xxxxxx.",
	"xxoxxxxx",
	"xxxxxxxx",
	".xxxxxx.",
]
const BONE := [
	"x........x",
	"xxxxxxxxxx",
	"x........x",
]
const WATER := [
	".x.",
	"xox",
	".x.",
]

enum State { READY, PLAY, OVER }

var state := State.READY
var tip_x := 80.0
var target_x := -1.0
var lives := LIVES
var score := 0
var best := 0
var new_best := false
var speed := SPEED_START
var depth := 0.0
var trail: Array = []      # past tip x positions, one per pixel of depth (newest last)
var things: Array = []     # [pos: Vector2, kind: 0 stone / 1 bone / 2 water]
var bursts: Array = []     # [pos, t]
var _depth_scored := 0.0
var _grace := 0.0
var _spawn_d := 30.0       # depth until the next row of obstacles
var _state_t := 0.0
var _scale := 2
var _origin := Vector2.ZERO
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	Music.stop()
	RenderingServer.set_default_clear_color(Color("0a0c08"))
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
	_grace = maxf(_grace - delta, 0.0)
	speed = minf(speed + SPEED_RAMP * delta, SPEED_MAX)
	var dir := Input.get_axis("move_left", "move_right")
	if target_x >= 0.0 and absf(dir) < 0.1:
		dir = clampf((target_x - tip_x) / 6.0, -1.0, 1.0)
	tip_x = clampf(tip_x + dir * STEER * delta, 4.0, LCD.x - 4.0)
	var step := speed * delta
	depth += step
	_depth_scored += step
	while _depth_scored >= DEPTH_PER_POINT:
		_depth_scored -= DEPTH_PER_POINT
		score += 1
	trail.append(tip_x)
	while trail.size() > int(TIP_Y):
		trail.pop_front()
	_spawn_d -= step
	if _spawn_d <= 0.0:
		_spawn_row()
	var keep: Array = []
	for t in things:
		t[0].y -= step
		if t[0].y < -8.0:
			continue
		var hit := false
		match int(t[1]):
			0: hit = absf(t[0].x - tip_x) < 4.0 + HIT_R and absf(t[0].y - TIP_Y) < 2.5 + HIT_R
			1: hit = absf(t[0].x - tip_x) < 5.0 + HIT_R and absf(t[0].y - TIP_Y) < 1.5 + HIT_R
			2: hit = absf(t[0].x - tip_x) < 4.0 and absf(t[0].y - TIP_Y) < 4.0
		if hit:
			if int(t[1]) == 2:
				score += WATER_POINTS
				bursts.append([t[0], 0.0])
				Sfx.play("pickup_cd")
				continue
			if _grace <= 0.0:
				_snap()
		keep.append(t)
	things = keep

func _spawn_row() -> void:
	var k := clampf((speed - SPEED_START) / (SPEED_MAX - SPEED_START), 0.0, 1.0)
	_spawn_d = lerpf(34.0, 20.0, k) * _rng.randf_range(0.8, 1.2)
	var n := 1 + int(_rng.randf() < lerpf(0.2, 0.6, k))
	for i in n:
		spawn(0 if _rng.randf() < 0.65 else 1, _rng.randf_range(8, LCD.x - 8), LCD.y + 6.0)
	if _rng.randf() < 0.45:
		spawn(2, _rng.randf_range(8, LCD.x - 8), LCD.y + 14.0)

func spawn(kind: int, x: float, y: float) -> void:
	things.append([Vector2(x, y), kind])

func _snap() -> void:
	lives -= 1
	_grace = GRACE
	bursts.append([Vector2(tip_x, TIP_Y), 0.0])
	trail.clear()
	Sfx.play("bone_crack")
	if lives <= 0:
		_game_over()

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
	draw_rect(screen.grow(4), Color("060804"))
	draw_rect(screen.grow(5), TRIM, false, 1.0)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(body.position.x, body.end.y - 8), "ROOT RUNNER", HORIZONTAL_ALIGNMENT_CENTER, body.size.x, 10, TRIM)
	draw_circle(Vector2(body.position.x + 10, body.end.y - 12), 2.0, Color("b8ff60"))

	draw_set_transform(_origin, 0.0, Vector2(s, s))
	draw_rect(Rect2(Vector2.ZERO, Vector2(LCD)), SHADES[0])
	# soil speckle scrolling with the depth
	var off := int(depth) % 12
	for y in range(-off, LCD.y, 12):
		for x in range(3 + (y / 12) % 2 * 6, LCD.x, 12):
			draw_rect(Rect2(x, y, 1, 1), SHADES[1])
	draw_rect(Rect2(0, 0, LCD.x, 10), SHADES[1])                        # the surface above
	for x in range(2, LCD.x, 7):
		draw_rect(Rect2(x, 8 - (x / 7) % 3, 1, 2 + (x / 7) % 3), SHADES[2])   # grass roots
	for t in things:
		match int(t[1]):
			0: _pattern(STONE, t[0], SHADES[2], SHADES[3])
			1: _pattern(BONE, t[0], SHADES[3], SHADES[3])
			2: _pattern(WATER, t[0], SHADES[3], SHADES[0])
	# the root: its trail up to the surface, and the tip
	var blink := _grace > 0.0 and int(_grace * 12.0) % 2 == 0
	if not blink:
		var n := trail.size()
		for i in n:
			var y := TIP_Y - (n - 1 - i)
			draw_rect(Rect2(round(float(trail[i])) - 1, y, 3, 1), SHADES[2])
			draw_rect(Rect2(round(float(trail[i])), y, 1, 1), SHADES[3])
		draw_rect(Rect2(round(tip_x) - 1, TIP_Y, 3, 2), SHADES[3])
		draw_rect(Rect2(round(tip_x), TIP_Y + 2, 1, 2), SHADES[3])
	for b in bursts:
		var k: float = b[1] / 0.4
		for i in 6:
			var v := Vector2.from_angle(TAU * i / 6.0) * (2.0 + 8.0 * k)
			draw_rect(Rect2((b[0] + v).round(), Vector2(1, 1)), SHADES[3])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var ink: Color = SHADES[3]
	var top := _origin.y + 6.0 * s
	_text("SCORE %d" % score, Vector2(_origin.x + 4 * s, top + 14), 10, ink)
	_text("%dm" % int(depth / 10.0), Vector2(_origin.x + LCD.x * s / 2.0 - 8, top + 14), 10, ink)
	for i in lives:
		draw_rect(Rect2(Vector2(_origin.x + (LCD.x - 8 - i * 8) * s, top + 6), Vector2(3, 8) * maxf(1.0, s / 2.0)), ink)
	match state:
		State.READY:
			_center("ROOT RUNNER", screen, -24, 16, ink)
			_center("Grow down, miss the stones", screen, 0, 9, ink)
			_center(InputSetup.press_word() + " TO START" if int(_state_t * 2.0) % 2 == 0 else "", screen, 22, 10, ink)
			if InputSetup.shows_hints():
				_center(InputSetup.steer_hint(), screen, 38, 9, ink)
		State.OVER:
			_center("SNAPPED", screen, -26, 16, ink)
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

func _text(t: String, at: Vector2, size: int, col: Color) -> void:
	draw_string(ThemeDB.fallback_font, at.round(), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _center(t: String, r: Rect2, dy: float, size: int, col: Color) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(r.position.x, round(r.get_center().y + dy)), t,
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size, col)
