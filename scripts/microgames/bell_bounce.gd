extends Node2D
## BELL BOUNCE, the Bell Spires' cartridge microgame.
##
## A slate-and-brass LCD. Bells hang in rows at the top of a belfry; keep a
## bronze clapper bouncing off a wooden beam and ring every bell. Each bell
## rung before the clapper comes back to the beam is worth more than the
## last. Gusts sweep the belfry now and then (streaks warn first) and push
## the clapper sideways. Clear the bells for a faster round. Drag anywhere
## to steer the beam on touch, left/right on keys or a pad; tap or jump
## launches. 3 clappers; best score saved.
## Drawn at 160x144 and scaled by a whole number to fit any screen.

const LCD := Vector2i(160, 144)
const SHADES := [Color("141824"), Color("34405a"), Color("8a96b0"), Color("e8d8a0")] # dark .. light (brass)
const BODY := Color("1c2030")
const BODY_LIGHT := Color("343c56")
const TRIM := Color("c8962a")
const CART_ID := "cart_bell_bounce"

const BALLS := 3
const BEAM_Y := 130.0
const BEAM_HALF := 13.0
const BEAM_SPEED := 130.0
const BALL_R := 1.5
const SPEED_START := 70.0
const SPEED_STEP := 10.0     # faster each round
const COLS := 7
const ROWS := 3
const BELL_W := 14.0
const BELL_H := 9.0
const BELL_POINTS := 10
const GUST_EVERY := 9.0
const GUST_WARN := 1.0
const GUST_TIME := 2.0
const GUST_PUSH := 36.0      # px/s^2 sideways

const BELL := [
	"....xx....",
	"...xxxx...",
	"..xxxxxx..",
	"..xxxxxx..",
	".xxxxxxxx.",
	".xxxxxxxx.",
	"xxxxxxxxxx",
	"....oo....",
]

enum State { READY, PLAY, OVER }

var state := State.READY
var beam_x := 80.0
var target_x := -1.0
var balls := BALLS
var score := 0
var best := 0
var new_best := false
var round_no := 1
var combo := 0
var ball := Vector2(80, BEAM_Y - 4)
var vel := Vector2.ZERO
var held := true             # clapper resting on the beam, waiting for launch
var bells: Array = []        # [center: Vector2, alive: bool, ring_t: float]
var bursts: Array = []       # [pos, t]
var _gust_t := 0.0
var _gust_dir := 1.0
var _state_t := 0.0
var _scale := 2
var _origin := Vector2.ZERO
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	Music.stop()
	RenderingServer.set_default_clear_color(Color("0c0e16"))
	best = int(GameState.microgame_best.get(CART_ID, 0))
	_hang_bells()
	_layout()
	get_viewport().size_changed.connect(_layout)

func _layout() -> void:
	var vis := Screen.visible_size(get_viewport())
	_scale = maxi(1, int(min((vis.x - 24.0) / LCD.x, (vis.y - 40.0) / LCD.y)))
	_origin = ((vis - Vector2(LCD) * _scale) / 2.0 + Vector2(0, -6)).round()
	queue_redraw()

func _hang_bells() -> void:
	bells.clear()
	var x0 := (LCD.x - COLS * (BELL_W + 6.0) + 6.0) / 2.0 + BELL_W / 2.0
	for r in ROWS:
		for c in COLS:
			var stagger := 0.0 if r % 2 == 0 else 3.0
			bells.append([Vector2(x0 + c * (BELL_W + 6.0) + stagger, 24.0 + r * 14.0), true, 0.0])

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
		match state:
			State.READY:
				_start()
			State.PLAY:
				if held:
					launch()
			State.OVER:
				if _state_t > 0.8:
					finish()

func _start() -> void:
	state = State.PLAY
	_state_t = 0.0

## Leave the cartridge and return to the console in the Nest.
func finish() -> void:
	GameState.go_to(Cartridges.NEST, "console")

func launch() -> void:
	if not held:
		return
	held = false
	combo = 0
	var spd := SPEED_START + SPEED_STEP * (round_no - 1)
	vel = Vector2.from_angle(-PI / 2.0 + _rng.randf_range(-0.5, 0.5)) * spd

# --- Simulation ----------------------------------------------------------------

func _process(delta: float) -> void:
	_state_t += delta
	for b in bursts:
		b[1] += delta
	bursts = bursts.filter(func(b: Array) -> bool: return b[1] < 0.35)
	for b in bells:
		b[2] = maxf(float(b[2]) - delta, 0.0)
	match state:
		State.READY:
			if _state_t > 2.5:
				_start()
		State.PLAY:
			_play(delta)
	queue_redraw()

func gust_phase() -> int:
	## 0 calm, 1 warning, 2 gusting
	var t := fmod(_gust_t, GUST_EVERY)
	if t > GUST_EVERY - GUST_TIME:
		return 2
	if t > GUST_EVERY - GUST_TIME - GUST_WARN:
		return 1
	return 0

func _play(delta: float) -> void:
	var was := gust_phase()
	_gust_t += delta
	if gust_phase() == 1 and was == 0:
		_gust_dir = 1.0 if _rng.randf() < 0.5 else -1.0
	var dir := Input.get_axis("move_left", "move_right")
	if target_x >= 0.0 and absf(dir) < 0.1:
		dir = clampf((target_x - beam_x) / 6.0, -1.0, 1.0)
	beam_x = clampf(beam_x + dir * BEAM_SPEED * delta, BEAM_HALF, LCD.x - BEAM_HALF)
	if held:
		ball = Vector2(beam_x, BEAM_Y - 3.0)
		return
	if gust_phase() == 2:
		vel.x += _gust_dir * GUST_PUSH * delta
	var spd := vel.length()
	ball += vel * delta
	# walls and the belfry roof
	if ball.x < 3.0 or ball.x > LCD.x - 3.0:
		ball.x = clampf(ball.x, 3.0, LCD.x - 3.0)
		vel.x = -vel.x
	if ball.y < 12.0:
		ball.y = 12.0
		vel.y = absf(vel.y)
	# the beam: angle depends on where the clapper lands on it
	if vel.y > 0.0 and absf(ball.y - (BEAM_Y - 1.0)) < 2.5 and absf(ball.x - beam_x) <= BEAM_HALF + 1.0:
		var k := clampf((ball.x - beam_x) / BEAM_HALF, -1.0, 1.0)
		vel = Vector2.from_angle(-PI / 2.0 + k * 1.0) * spd
		ball.y = BEAM_Y - 3.5
		combo = 0
		Sfx.play("skull_bonk")
	# bells
	for b in bells:
		if not b[1]:
			continue
		var c: Vector2 = b[0]
		if absf(ball.x - c.x) < BELL_W / 2.0 + BALL_R and absf(ball.y - c.y) < BELL_H / 2.0 + BALL_R:
			ring(bells.find(b))
			if absf(ball.x - c.x) / BELL_W > absf(ball.y - c.y) / BELL_H:
				vel.x = -vel.x
			else:
				vel.y = -vel.y
			break
	if ball.y > LCD.y + 4.0:
		_lose_ball()
	if _bells_left() == 0:
		round_no += 1
		score += 100 * round_no
		_hang_bells()
		held = true

func ring(i: int) -> void:
	if i < 0 or not bells[i][1]:
		return
	bells[i][1] = false
	bells[i][2] = 0.3
	combo += 1
	score += BELL_POINTS * combo
	bursts.append([bells[i][0], 0.0])
	Sfx.play("bell_ding")

func _bells_left() -> int:
	var n := 0
	for b in bells:
		if b[1]:
			n += 1
	return n

func _lose_ball() -> void:
	balls -= 1
	Sfx.play("bone_crack")
	if balls <= 0:
		_game_over()
		return
	held = true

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
	draw_rect(screen.grow(4), Color("06070c"))
	draw_rect(screen.grow(5), TRIM, false, 1.0)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(body.position.x, body.end.y - 8), "BELL BOUNCE", HORIZONTAL_ALIGNMENT_CENTER, body.size.x, 10, TRIM)
	draw_circle(Vector2(body.position.x + 10, body.end.y - 12), 2.0, Color("f0d070"))

	draw_set_transform(_origin, 0.0, Vector2(s, s))
	draw_rect(Rect2(Vector2.ZERO, Vector2(LCD)), SHADES[0])
	draw_rect(Rect2(0, 0, LCD.x, 10), SHADES[1])                              # belfry roof beam
	for x in range(0, LCD.x, 20):
		draw_rect(Rect2(x, 10, 2, 6), SHADES[1])
	for b in bells:
		var c: Vector2 = b[0]
		draw_rect(Rect2(c.x, 16, 1, c.y - 20), SHADES[1])                     # bell ropes
		if b[1]:
			_pattern(BELL, c, SHADES[3], SHADES[2])
		elif float(b[2]) > 0.0:
			_pattern(BELL, c + Vector2(0, -2), SHADES[2], SHADES[2])
	var g := gust_phase()
	if g > 0:
		var streak: Color = SHADES[2]
		var col := Color(streak, 0.35 if g == 1 else 0.8)
		var drift := fmod(_gust_t * 120.0 * _gust_dir, 40.0)
		for i in 9:
			var y := 50.0 + i * 8.0
			var x := fmod(i * 37.0 + drift + 160.0, 160.0)
			draw_rect(Rect2(x, y, 10 if g == 2 else 5, 1), col)
	draw_rect(Rect2(round(beam_x - BEAM_HALF), BEAM_Y, BEAM_HALF * 2.0, 3), SHADES[2])  # the beam
	draw_rect(Rect2(round(beam_x - BEAM_HALF), BEAM_Y, BEAM_HALF * 2.0, 1), SHADES[3])
	draw_rect(Rect2(ball.round() - Vector2(1, 1), Vector2(3, 3)), SHADES[3])       # the clapper
	for b in bursts:
		var k: float = b[1] / 0.35
		for i in 8:
			var v := Vector2.from_angle(TAU * i / 8.0) * (4.0 + 8.0 * k)
			draw_rect(Rect2((b[0] + v).round(), Vector2(1, 1)), SHADES[3])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var ink: Color = SHADES[3]
	var top := _origin.y + 4.0 * s
	_text("SCORE %d" % score, Vector2(_origin.x + 4 * s, top + 4), 9, ink)
	_text("ROUND %d" % round_no, Vector2(_origin.x + LCD.x * s / 2.0 - 16, top + 4), 9, ink)
	for i in balls:
		draw_rect(Rect2(Vector2(_origin.x + (LCD.x - 6 - i * 6) * s, top - 4), Vector2(3, 3) * maxf(1.0, s / 2.0)), ink)
	match state:
		State.READY:
			_center("BELL BOUNCE", screen, -10, 16, ink)
			_center("Ring every bell", screen, 12, 9, ink)
			_center(InputSetup.press_word() + " TO START" if int(_state_t * 2.0) % 2 == 0 else "", screen, 32, 10, ink)
			if InputSetup.shows_hints():
				_center(InputSetup.steer_hint(), screen, 48, 9, ink)
		State.PLAY:
			if held:
				_center(InputSetup.press_word() + " TO LAUNCH", screen, 30, 9, ink)
		State.OVER:
			_center("SILENCE", screen, -10, 16, ink)
			_center("SCORE %d" % score, screen, 10, 12, ink)
			_center("NEW BEST!" if new_best else "BEST %d" % best, screen, 28, 10, ink)
			if _state_t > 0.8:
				_center(InputSetup.press_word() + " TO RETURN", screen, 46, 9, ink)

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
