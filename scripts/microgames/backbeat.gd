extends Node2D
## BACKBEAT, the Concert Stage's cartridge microgame.
##
## A neon arcade screen. The band plays a backing track with no drums: you
## are the drummer. Notes fall down three lanes (KICK, SNARE, CYMBAL) and
## must be hit as they cross the pads. Touch: tap the left, middle or right
## third of the screen. Keys/pad: left, jump/attack, right.
## A hit within 60 ms is PERFECT, within 130 ms GOOD; the combo raises the
## multiplier. Misses drain the crowd meter: empty it and you're booed off.
## Finish the song (48 s) for a bonus from the crowd. Best score saved.
## Drawn at 160x144 and scaled by a whole number to fit any screen.

const LCD := Vector2i(160, 144)
const BG := Color("08040e")
const INK := Color("f2fbff")
const DIM := Color("3a2a4a")
const LANE_COLS := [Color("ff3cac"), Color("3cd8ff"), Color("ffd25a")]
const LANE_NAMES := ["KICK", "SNARE", "CYMBAL"]
const LANE_SFX := ["drum_kick", "drum_snare", "drum_cymbal"]
const BODY := Color("140a1c")
const TRIM := Color("ff3cac")
const CART_ID := "cart_backbeat"

const SONG := preload("res://assets/music/backbeat.ogg")
const BPM := 120.0
const STEP := 60.0 / BPM / 2.0      # one eighth note
const BAR := STEP * 8.0
const INTRO_BARS := 2               # count-in before the first note
const SONG_LEN := 48.0
const LEAD := 1.5                   # seconds a note takes to fall to the pads
const PAD_Y := 118.0
const PERFECT := 0.06
const GOOD := 0.13
const LANE_X := [40.0, 80.0, 120.0]

## One string per bar, one char per eighth: L kick, M snare, R cymbal.
## Starts easy and builds; the last bar ends on a lone cymbal.
const CHART := [
	"L...M...", "L...M...", "L...M...", "L...M...",
	"L.R.M.R.", "L.R.M.R.", "L.R.M.R.", "L.R.M.RR",
	"L.RLM.R.", "L.RLM.R.", "L.RLM.R.", "LLR.M.RM",
	"L.RLM.RM", "L.RLM.RM", "LLRLM.RM", "M.M.MMMM",
	"LRLRMRLR", "LRLRMRLR", "LLRRMMRR", "LLRLMRMM",
	"MMMMMMMM", "R.......",
]

enum State { READY, PLAY, OVER }

var state := State.READY
var score := 0
var best := 0
var new_best := false
var combo := 0
var best_combo := 0
var crowd := 60.0
var song_t := -1.0
var notes: Array = [] # [time, lane, status 0 pending / 1 hit / 2 missed]
var pops: Array = []  # [text, lane, age]
var _pad_flash := [0.0, 0.0, 0.0]
var _state_t := 0.0
var _scale := 2
var _origin := Vector2.ZERO
var _player: AudioStreamPlayer

func _ready() -> void:
	Music.stop()
	RenderingServer.set_default_clear_color(Color("05020a"))
	best = int(GameState.microgame_best.get(CART_ID, 0))
	for b in CHART.size():
		var bar: String = CHART[b]
		for k in bar.length():
			var lane := "LMR".find(bar[k])
			if lane >= 0:
				notes.append([(INTRO_BARS + b) * BAR + k * STEP, lane, 0])
	_player = AudioStreamPlayer.new()
	_player.stream = SONG
	_player.bus = "Music"
	_player.volume_db = -4.0
	add_child(_player)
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
	var lane := -1
	var tap := false
	var vis := Screen.visible_size(get_viewport())
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		tap = true
		lane = clampi(int((event as InputEventScreenTouch).position.x / vis.x * 3.0), 0, 2)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		tap = true
		lane = clampi(int((event as InputEventMouseButton).position.x / vis.x * 3.0), 0, 2)
	elif event.is_action_pressed("move_left"):
		lane = 0
	elif event.is_action_pressed("jump") or event.is_action_pressed("attack"):
		lane = 1
		tap = true
	elif event.is_action_pressed("move_right"):
		lane = 2
	match state:
		State.READY:
			if tap:
				_start()
		State.PLAY:
			if lane >= 0:
				press_lane(lane)
		State.OVER:
			if (tap or lane >= 0) and _state_t > 0.8:
				finish()

func _start() -> void:
	state = State.PLAY
	_state_t = 0.0
	song_t = 0.0
	_player.play()

## Leave the cartridge and return to the console in the Nest.
func finish() -> void:
	GameState.go_to(Cartridges.NEST, "console")

## Hit a pad: always sounds, scores if a note in that lane is close enough.
func press_lane(lane: int) -> void:
	Sfx.play(LANE_SFX[lane])
	_pad_flash[lane] = 0.12
	var best_i := -1
	var best_dt := INF
	for i in notes.size():
		var n: Array = notes[i]
		if n[2] == 0 and n[1] == lane:
			var dt := absf(float(n[0]) - song_t)
			if dt < best_dt:
				best_dt = dt
				best_i = i
	if best_i < 0 or best_dt > GOOD:
		crowd = maxf(crowd - 2.0, 0.0) # a stray hit: the crowd notices
		return
	notes[best_i][2] = 1
	combo += 1
	best_combo = maxi(best_combo, combo)
	var mult := mini(1 + combo / 10, 4)
	var perfect := best_dt <= PERFECT
	score += (100 if perfect else 50) * mult
	crowd = minf(crowd + 3.0, 100.0)
	pops.append(["PERFECT" if perfect else "GOOD", lane, 0.0])

# --- Simulation ----------------------------------------------------------------

func _process(delta: float) -> void:
	_state_t += delta
	for i in 3:
		_pad_flash[i] = maxf(_pad_flash[i] - delta, 0.0)
	for p in pops:
		p[2] += delta
	pops = pops.filter(func(p: Array) -> bool: return p[2] < 0.5)
	match state:
		State.READY:
			if _state_t > 3.0:
				_start()
		State.PLAY:
			_play(delta)
	queue_redraw()

func _play(delta: float) -> void:
	song_t += delta
	# Follow the audio clock (minus output latency) so notes line up with
	# what is heard; keep our own clock if the audio isn't advancing.
	if _player.playing:
		var heard := _player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		if heard > 0.1 and absf(heard - song_t) > 0.03:
			song_t = heard
	for n in notes:
		if n[2] == 0 and song_t - float(n[0]) > GOOD:
			n[2] = 2
			combo = 0
			crowd = maxf(crowd - 9.0, 0.0)
			pops.append(["MISS", int(n[1]), 0.0])
	if crowd <= 0.0:
		_game_over()
	elif song_t >= SONG_LEN:
		score += int(crowd) * 10 # the crowd's bonus
		_game_over()

func _game_over() -> void:
	state = State.OVER
	_state_t = 0.0
	_player.stop()
	if crowd > 0.0:
		Sfx.play("cheer")
	new_best = GameState.record_score(CART_ID, score)
	best = maxi(best, score)

# --- Drawing -------------------------------------------------------------------

func _draw() -> void:
	var s := float(_scale)
	var screen := Rect2(_origin, Vector2(LCD) * s)
	var body := screen.grow_individual(14, 14, 14, 26)
	draw_rect(body, BODY)
	draw_rect(screen.grow(4), Color("020104"))
	draw_rect(screen.grow(5), TRIM, false, 1.0)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(body.position.x, body.end.y - 8), "BACKBEAT", HORIZONTAL_ALIGNMENT_CENTER, body.size.x, 10, TRIM)
	draw_circle(Vector2(body.position.x + 10, body.end.y - 12), 2.0, Color("ffd25a"))

	draw_set_transform(_origin, 0.0, Vector2(s, s))
	draw_rect(Rect2(Vector2.ZERO, Vector2(LCD)), BG)
	for i in 3: # lanes
		var lx: float = LANE_X[i]
		var col: Color = LANE_COLS[i]
		draw_rect(Rect2(lx - 15, 12, 30, PAD_Y - 12), Color(col, 0.06))
		draw_rect(Rect2(lx - 15, 12, 1, LCD.y - 12), DIM)
	draw_rect(Rect2(LANE_X[2] + 15, 12, 1, LCD.y - 12), DIM)
	# beat lines scrolling with the music
	if song_t >= 0.0:
		var first := ceili((song_t - 0.2) / (STEP * 2.0))
		for b in range(first, first + 6):
			var y := PAD_Y - (b * STEP * 2.0 - song_t) / LEAD * (PAD_Y - 10.0)
			if y > 12.0 and y < PAD_Y:
				draw_rect(Rect2(LANE_X[0] - 15, round(y), 90, 1), DIM if b % 4 else Color(DIM, 1.0).lightened(0.15))
	for n in notes:
		if n[2] != 0:
			continue
		var dt := float(n[0]) - song_t
		if dt > LEAD:
			continue
		var y := PAD_Y - dt / LEAD * (PAD_Y - 10.0)
		var lx2: float = LANE_X[int(n[1])]
		var c2: Color = LANE_COLS[int(n[1])]
		draw_rect(Rect2(lx2 - 11, round(y) - 2, 22, 4), c2)
		draw_rect(Rect2(lx2 - 11, round(y) - 2, 22, 1), c2.lightened(0.5))
	for i in 3: # pads
		var lx3: float = LANE_X[i]
		var c3: Color = LANE_COLS[i]
		var lit: bool = _pad_flash[i] > 0.0
		draw_rect(Rect2(lx3 - 13, PAD_Y - 3, 26, 6), c3 if lit else Color(c3, 0.35))
		draw_rect(Rect2(lx3 - 13, PAD_Y - 3, 26, 6), c3, false, 1.0)
	# crowd meter
	draw_rect(Rect2(20, 4, 120, 4), DIM)
	draw_rect(Rect2(20, 4, round(120.0 * crowd / 100.0), 4), Color("ffd25a") if crowd > 30.0 else Color("ff3040"))
	# scanlines
	for y in range(0, LCD.y, 2):
		draw_rect(Rect2(0, y, LCD.x, 1), Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var top := _origin.y + 12.0 * s
	_text("%d" % score, Vector2(_origin.x + 4 * s, top + 8), 10, INK)
	if combo >= 2:
		_text("COMBO %d  x%d" % [combo, mini(1 + combo / 10, 4)], Vector2(_origin.x + LCD.x * s - 92, top + 8), 9, LANE_COLS[2])
	for i in 3:
		var lx4: float = LANE_X[i]
		draw_string(font, Vector2(_origin.x + (lx4 - 20) * s, _origin.y + (PAD_Y + 16) * s), LANE_NAMES[i],
			HORIZONTAL_ALIGNMENT_CENTER, 40 * s, 10, LANE_COLS[i])
	for p in pops:
		var lx5: float = LANE_X[int(p[1])]
		var a: float = 1.0 - float(p[2]) / 0.5
		draw_string(font, Vector2(_origin.x + (lx5 - 20) * s, _origin.y + (PAD_Y - 14 - float(p[2]) * 30.0) * s),
			String(p[0]), HORIZONTAL_ALIGNMENT_CENTER, 40 * s, 10, Color(INK, a) if p[0] != "MISS" else Color("ff3040", a))
	match state:
		State.READY:
			_center("BACKBEAT", screen, -24, 16, INK)
			_center("Hit the drums as the notes cross the pads", screen, 0, 9, INK)
			_center(InputSetup.press_word() + " TO START" if int(_state_t * 2.0) % 2 == 0 else "", screen, 22, 10, INK)
			if InputSetup.shows_hints():
				_center(("%s  %s  %s  for the three drums" % [InputSetup.hint("move_left"), InputSetup.hint("jump"), InputSetup.hint("move_right")]), screen, 38, 9, INK)
		State.OVER:
			_center("ENCORE!" if crowd > 0.0 else "BOOED OFF", screen, -30, 16, INK)
			_center("SCORE %d" % score, screen, -8, 12, INK)
			_center("BEST COMBO %d" % best_combo, screen, 8, 9, INK)
			_center("NEW BEST!" if new_best else "BEST %d" % best, screen, 22, 10, INK)
			if _state_t > 0.8:
				_center(InputSetup.press_word() + " TO RETURN", screen, 38, 9, INK)

func _text(t: String, at: Vector2, size: int, col: Color) -> void:
	draw_string(ThemeDB.fallback_font, at.round(), t, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFont.snap(size), col)

func _center(t: String, r: Rect2, dy: float, size: int, col: Color) -> void:
	var back := Rect2(r.position.x + 8, round(r.get_center().y + dy) - size, r.size.x - 16, size + 4)
	draw_rect(back, Color(BG, 0.85))
	draw_string(ThemeDB.fallback_font, Vector2(r.position.x, round(r.get_center().y + dy)), t,
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x, UiFont.snap(size), col)
