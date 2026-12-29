extends Node2D
## LAVA BLASTER, the first cartridge microgame.
##
## Lava drips from the top of a small 4-shade green screen; the ship fires
## on its own, the player only steers. Drag anywhere to steer on touch,
## left/right on keys or a pad. A drop that lands or hits the ship costs a
## life. 60 seconds, 3 lives; best score is saved.
## Drawn at 160x144 and scaled by a whole number to fit any screen.

const LCD := Vector2i(160, 144)
const SHADES := [Color("0f380f"), Color("306230"), Color("8bac0f"), Color("9bbc0f")] # dark .. light
const BODY := Color("2a2230")
const BODY_LIGHT := Color("443a4c")
const GOLD := Color("c9a227")
const CART_ID := "cart_lava_blaster"

const ROUND_TIME := 60.0
const LIVES := 3
const SHIP_SPEED := 110.0
const FIRE_EVERY := 0.2
const BULLET_SPEED := 190.0
const SHIP_Y := 128.0

const SHIP := [
	"....x....",
	"...xxx...",
	"...xox...",
	"..xxxxx..",
	".xxxxxxx.",
	"xx.xxx.xx",
	"x...x...x",
]
const DROP := [
	"..x..",
	".xxx.",
	"xxoxx",
	"xxxxx",
	".xxx.",
]
const BIG_DROP := [
	"...xx...",
	"..xxxx..",
	".xxxxxx.",
	"xxxooxxx",
	"xxooooxx",
	"xxxxxxxx",
	".xxxxxx.",
	"..xxxx..",
]

enum State { READY, PLAY, OVER }

var state := State.READY
var ship_x := 80.0
var target_x := -1.0
var lives := LIVES
var score := 0
var best := 0
var new_best := false
var time_left := ROUND_TIME
var bullets: Array[Vector2] = []
var drops: Array = [] # [pos: Vector2, speed: float, hp: int, big: bool]
var splashes: Array = [] # [pos, t]
var _state_t := 0.0
var _fire_t := 0.0
var _spawn_t := 1.0
var _flash := 0.0
var _scale := 2
var _origin := Vector2.ZERO
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	Music.stop()
	RenderingServer.set_default_clear_color(Color("140c10"))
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
	for s in splashes:
		s[1] += delta
	splashes = splashes.filter(func(s): return s[1] < 0.35)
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
	# Steering: finger target first, else keys/pad.
	var dir := Input.get_axis("move_left", "move_right")
	if target_x >= 0.0 and absf(dir) < 0.1:
		dir = clampf((target_x - ship_x) / 6.0, -1.0, 1.0)
	ship_x = clampf(ship_x + dir * SHIP_SPEED * delta, 6.0, LCD.x - 6.0)
	# Autofire.
	_fire_t -= delta
	if _fire_t <= 0.0:
		_fire_t = FIRE_EVERY
		bullets.append(Vector2(ship_x, SHIP_Y - 4))
	for i in bullets.size():
		bullets[i].y -= BULLET_SPEED * delta
	bullets = bullets.filter(func(b): return b.y > -4)
	# Drops get faster and more frequent; big ones appear after 20 s.
	var elapsed := ROUND_TIME - time_left
	_spawn_t -= delta
	if _spawn_t <= 0.0:
		_spawn_t = lerpf(1.1, 0.42, elapsed / ROUND_TIME) * _rng.randf_range(0.7, 1.3)
		var big := elapsed > 20.0 and _rng.randf() < 0.25
		drops.append([Vector2(_rng.randf_range(8, LCD.x - 8), -6), lerpf(22, 46, elapsed / ROUND_TIME) * (0.7 if big else 1.0), 3 if big else 1, big])
	var keep: Array = []
	for d in drops:
		d[0].y += d[1] * delta
		var r: float = 4.0 if d[3] else 2.5
		var hit := false
		for i in range(bullets.size() - 1, -1, -1):
			if absf(bullets[i].x - d[0].x) < r + 1.0 and absf(bullets[i].y - d[0].y) < r + 2.0:
				bullets.remove_at(i)
				d[2] -= 1
				hit = true
				break
		if d[2] <= 0:
			score += 30 if d[3] else 10
			splashes.append([d[0], 0.0])
			continue
		if hit:
			splashes.append([d[0], 0.2])
		if absf(d[0].x - ship_x) < r + 3.0 and absf(d[0].y - SHIP_Y) < r + 3.0:
			_lose_life(d[0])
			continue
		if d[0].y >= LCD.y - 6:
			_lose_life(d[0])
			continue
		keep.append(d)
	drops = keep

func _lose_life(at: Vector2) -> void:
	splashes.append([at, 0.0])
	_flash = 0.25
	lives -= 1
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
	# Handheld body and bezel (generic, no real hardware shape).
	var body := screen.grow_individual(14, 14, 14, 26)
	draw_rect(body, BODY)
	draw_rect(Rect2(body.position, Vector2(body.size.x, 2)), BODY_LIGHT)
	draw_rect(screen.grow(4), Color("101014"))
	draw_rect(screen.grow(5), GOLD, false, 1.0)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(body.position.x, body.end.y - 8), "LAVA BLASTER", HORIZONTAL_ALIGNMENT_CENTER, body.size.x, 10, GOLD)
	draw_circle(Vector2(body.position.x + 10, body.end.y - 12), 2.0, Color("c0302a")) # power light

	# LCD contents, in LCD pixels.
	draw_set_transform(_origin, 0.0, Vector2(s, s))
	draw_rect(Rect2(Vector2.ZERO, Vector2(LCD)), SHADES[3] if _flash <= 0.0 else SHADES[2])
	draw_rect(Rect2(0, LCD.y - 6, LCD.x, 6), SHADES[1])                       # ground
	for x in range(0, LCD.x, 4):
		draw_rect(Rect2(x, LCD.y - 6, 2, 1), SHADES[2])
	draw_rect(Rect2(0, 0, LCD.x, 3), SHADES[0])                                # lava ceiling
	for x in range(0, LCD.x, 6):
		draw_rect(Rect2(x + 2, 3, 2, 1 + (x / 6) % 2), SHADES[0])
	for d in drops:
		_pattern(BIG_DROP if d[3] else DROP, d[0], SHADES[0], SHADES[2])
	for b in bullets:
		draw_rect(Rect2(round(b.x), round(b.y), 1, 3), SHADES[0])
	for sp in splashes:
		var k: float = sp[1] / 0.35
		for i in 6:
			var v := Vector2.from_angle(TAU * i / 6.0) * (2.0 + 7.0 * k)
			draw_rect(Rect2((sp[0] + v).round(), Vector2(1, 1)), SHADES[1])
	if state != State.OVER or lives > 0:
		if _flash <= 0.0 or int(_flash * 20.0) % 2 == 0:
			_pattern(SHIP, Vector2(ship_x, SHIP_Y), SHADES[0], SHADES[2])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Text drawn at screen resolution for legibility.
	var ink := SHADES[0]
	var top := _origin.y + 6.0 * s
	_text("SCORE %d" % score, Vector2(_origin.x + 4 * s, top + 8), 10, ink)
	_text("%02d" % int(ceil(time_left)), Vector2(_origin.x + LCD.x * s / 2.0 - 8, top + 8), 10, ink)
	for i in lives:
		_pattern_at_screen(SHIP, Vector2(_origin.x + (LCD.x - 8 - i * 11) * s, top + 2), ink)
	match state:
		State.READY:
			_center("LAVA BLASTER", screen, -24, 16, ink)
			_center("Shoot the lava before it lands", screen, 0, 9, ink)
			_center(InputSetup.press_word() + " TO START" if int(_state_t * 2.0) % 2 == 0 else "", screen, 22, 10, ink)
			if InputSetup.shows_hints():
				_center(InputSetup.steer_hint(), screen, 38, 9, ink)
		State.OVER:
			_center("TIME UP" if lives > 0 else "GAME OVER", screen, -26, 16, ink)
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
