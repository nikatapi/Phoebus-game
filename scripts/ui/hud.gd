class_name Hud
extends CanvasLayer
## Gothic HUD after the concept mockup:
## top-left gilded portrait, feathers for hit points, a red health bar and
## a blue zodiac-power bar; top-right gilded counter for cartridges, CDs and controllers.
## Portrait art loads from res://assets/ui/portrait.png when it exists.

const PORTRAIT_PATH := "res://assets/ui/portrait.png"
const GOLD := Color("c9a227")
const GOLD_DARK := Color("6e5410")
const PANEL := Color("1a1214")
const BLOOD := Color("b3202a")
const MANA := Color("3f8fd6")

var _player: Player
var _top_left: _TopLeft
var _counter: _Counter

func _ready() -> void:
	layer = 5
	_top_left = _TopLeft.new()
	if ResourceLoader.exists(PORTRAIT_PATH):
		_top_left.portrait = load(PORTRAIT_PATH)
	add_child(_top_left)
	_counter = _Counter.new()
	add_child(_counter)
	_layout()
	get_viewport().size_changed.connect(_layout)

	GameState.collected.connect(func(_k, _i): _refresh())
	GameState.loadout_changed.connect(_refresh)
	_player = get_tree().get_first_node_in_group("player") as Player
	if _player:
		_player.health_changed.connect(func(h, m): _top_left.set_health(h, m))
		_top_left.set_health(_player.hearts, Player.MAX_HEARTS)
	_refresh()

## Anchor to the safe area: portrait block top-left, counter top-right.
func _layout() -> void:
	var safe := Screen.safe_rect(get_viewport())
	_top_left.position = safe.position
	_counter.position = Vector2(safe.end.x - 160, safe.position.y + 8)

func _process(_delta: float) -> void:
	if _player:
		_top_left.set_power(_player.power_ready_ratio())

func _refresh() -> void:
	var slots := PackedStringArray()
	for i in GameState.LOADOUT_SLOTS:
		var n := Zodiac.display_name(GameState.equipped[i])
		slots.append("[%s]" % n if i == GameState.active_slot else n)
	_top_left.sign_text = "  ".join(slots)
	_top_left.queue_redraw()
	_counter.counts = [GameState.cartridges.size(), GameState.cds.size(), GameState.controllers.size()]
	_counter.season = Zodiac.display_name(Zodiac.current_season())
	_counter.queue_redraw()

static func gilded_frame(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(r.grow(2), GOLD_DARK)
	ci.draw_rect(r.grow(1), GOLD)
	ci.draw_rect(r, PANEL)
	for c in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -3), c + Vector2(3, 0),
			c + Vector2(0, 3), c + Vector2(-3, 0)]), GOLD)

class _TopLeft extends Control:
	var portrait: Texture2D
	var hearts := 3
	var max_hearts := 3
	var power := 0.0
	var sign_text := ""

	func set_health(h: int, m: int) -> void:
		hearts = h
		max_hearts = m
		queue_redraw()

	func set_power(p: float) -> void:
		if absf(p - power) > 0.01:
			power = p
			queue_redraw()

	func _draw() -> void:
		var frame := Rect2(10, 8, 36, 36)
		# portrait
		Hud.gilded_frame(self, frame)
		if portrait:
			draw_texture_rect(portrait, frame, false)
		else:
			draw_circle(frame.get_center() + Vector2(0, 4), 11.0, Color("3a2d28"))
			draw_circle(frame.get_center() + Vector2(0, -4), 7.0, Color("5a4a40"))
		# health bar (red) and power bar (blue)
		var hb := Rect2(52, 12, 110, 6)
		_bar(hb, float(hearts) / float(maxi(max_hearts, 1)), BLOOD)
		_bar(Rect2(52, 24, 80, 4), power, MANA)
		# feathers = hit points
		for i in max_hearts:
			var o := Vector2(56 + i * 11, 34)
			var c := Color("ece4d4") if i < hearts else Color(1, 1, 1, 0.15)
			draw_colored_polygon(PackedVector2Array([o, o + Vector2(4, -8), o + Vector2(7, -12),
				o + Vector2(5, -5)]), c)
			draw_line(o, o + Vector2(6, -11), c.darkened(0.4), 1.0)
		draw_string(ThemeDB.fallback_font, Vector2(92, 36), sign_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("e8dcc0"))

	func _bar(r: Rect2, ratio: float, col: Color) -> void:
		draw_rect(r.grow(1), GOLD_DARK)
		draw_rect(r, Color(0, 0, 0, 0.6))
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(ratio, 0, 1), r.size.y)), col)
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(ratio, 0, 1), 1)), col.lightened(0.35))
		draw_rect(Rect2(r.end.x, r.position.y - 2, 3, r.size.y + 4), GOLD) # end cap

class _Counter extends Control:
	const ICONS := [
		[preload("res://assets/sprites/cartridge.png"), Vector2(20, 16)],
		[preload("res://assets/sprites/cd.png"), Vector2(16, 16)],
		[preload("res://assets/sprites/controller.png"), Vector2(20, 16)],
	]
	var counts := [0, 0, 0]
	var season := ""

	func _draw() -> void:
		var r := Rect2(0, 0, 150, 22)
		Hud.gilded_frame(self, r)
		var font := ThemeDB.fallback_font
		var ink := Color("e8dcc0")
		var x := 4.0
		for i in ICONS.size():
			var tex: Texture2D = ICONS[i][0]
			var cell: Vector2 = ICONS[i][1]
			var dest := Rect2(Vector2(x, 11 - cell.y * 0.375), cell * 0.75)
			draw_texture_rect_region(tex, dest, Rect2(Vector2.ZERO, cell))
			draw_string(font, Vector2(x + cell.x * 0.75 + 2, 16), str(counts[i]),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)
			x += cell.x * 0.75 + 20
		draw_string(font, Vector2(118, 15), season.substr(0, 3).to_upper(),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 9, GOLD)
