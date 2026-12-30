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
var _toast: _Toast
var _keys: KeyLegend
var _strip: _PowerStrip

func _ready() -> void:
	layer = 5
	_top_left = _TopLeft.new()
	if ResourceLoader.exists(PORTRAIT_PATH):
		_top_left.portrait = load(PORTRAIT_PATH)
	add_child(_top_left)
	_counter = _Counter.new()
	add_child(_counter)
	_toast = _Toast.new()
	add_child(_toast)
	_keys = KeyLegend.new()
	add_child(_keys)
	_strip = _PowerStrip.new()
	add_child(_strip)
	add_child(PauseMenu.new())
	_layout()
	get_viewport().size_changed.connect(_layout)

	GameState.collected.connect(_on_collected)
	GameState.loadout_changed.connect(_refresh)
	GameState.loadout_changed.connect(func() -> void: _strip.flash())
	_player = get_tree().get_first_node_in_group("player") as Player
	if _player:
		_player.health_changed.connect(func(h, m): _top_left.set_health(h, m))
		_top_left.set_health(_player.hearts, _player.max_hearts())
	_refresh()

## Anchor to the safe area: portrait block top-left, counter top-right.
func _layout() -> void:
	var safe := Screen.safe_rect(get_viewport())
	_top_left.position = safe.position
	_counter.position = Vector2(safe.end.x - 160, safe.position.y + 8)
	_toast.position = Vector2(round(safe.get_center().x), safe.position.y + 58)
	_strip.position = safe.position + Vector2(6, 54)
	_keys.position = Vector2(round(safe.get_center().x), safe.end.y - 14)

func toast(title: String, line: String) -> void:
	_toast.show_message(title, line)

## Rare finds get a short message saying what they are and what they do.
func _on_collected(kind: String, id: String) -> void:
	_refresh()
	match kind:
		"cartridge":
			_toast.show_message("CARTRIDGE: " + id.trim_prefix("cart_").replace("_", " ").to_upper(),
				"Added to your collection")
		"controller":
			var n := GameState.controllers.size()
			var per := Player.CONTROLLERS_PER_FEATHER
			if n % per == 0:
				_toast.show_message("NEW FEATHER!", "+1 hit point for collecting %d controllers" % per)
			else:
				_toast.show_message("CONTROLLER  %d/%d" % [n % per, per], "Collect %d for a new feather" % per)
		"zodiac":
			var d: Dictionary = Zodiac.SIGNS.get(id, {})
			_toast.show_message("%s: %s" % [String(d.get("name", id)).to_upper(), String(d.get("power", "")).to_upper()],
				String(d.get("desc", "")) + (" Press %s." % InputSetup.hint("power") if InputSetup.shows_hints() else " Use the power button."))
func _process(_delta: float) -> void:
	if _player:
		_top_left.set_power(_player.power_ready_ratio())

func _refresh() -> void:
	var list := GameState.powers()
	var active := GameState.active_sign()
	_top_left.sign_text = "" if active == "" else (Zodiac.display_name(active)
		+ ("  %d/%d" % [list.find(active) + 1, list.size()] if list.size() > 1 else ""))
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
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("e8dcc0"))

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
	var _shown := [-1, -1, -1]
	var _pop := [0.0, 0.0, 0.0]   # 1 when a count just went up, decays to 0

	func _process(delta: float) -> void:
		var busy := false
		for i in 3:
			if _shown[i] >= 0 and int(counts[i]) > int(_shown[i]):
				_pop[i] = 1.0
			_shown[i] = counts[i]
			if _pop[i] > 0.0:
				_pop[i] = maxf(float(_pop[i]) - delta * 3.0, 0.0)
				busy = true
		if busy:
			queue_redraw()

	func popping(i: int) -> bool:
		return float(_pop[i]) > 0.0

	func _draw() -> void:
		var r := Rect2(0, 0, 150, 22)
		Hud.gilded_frame(self, r)
		var font := ThemeDB.fallback_font
		var ink := Color("e8dcc0")
		var x := 4.0
		for i in ICONS.size():
			var tex: Texture2D = ICONS[i][0]
			var cell: Vector2 = ICONS[i][1]
			var p: float = _pop[i]
			var hop := sin(p * PI) * 4.0 # icon and number hop when the count goes up
			var dest := Rect2(Vector2(x, 11 - cell.y * 0.375 - hop), cell * 0.75)
			draw_texture_rect_region(tex, dest, Rect2(Vector2.ZERO, cell))
			draw_string(font, Vector2(x + cell.x * 0.75 + 2, 16 - hop), str(counts[i]),
				HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ink.lerp(Color("ffe08a"), p))
			x += cell.x * 0.75 + 20
		draw_string(font, Vector2(118, 15), season.substr(0, 3).to_upper(),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, GOLD)

class _Toast extends Control:
	const HOLD := 2.6
	const FADE := 0.5
	var title := ""
	var line := ""
	var _t := 0.0

	func show_message(t: String, l: String) -> void:
		title = t
		line = l
		_t = HOLD + FADE
		queue_redraw()

	func _process(delta: float) -> void:
		if _t > 0.0:
			_t -= delta
			queue_redraw()

	func _draw() -> void:
		if _t <= 0.0:
			return
		var a := clampf(_t / FADE, 0.0, 1.0)
		modulate.a = a
		var font := ThemeDB.fallback_font
		var big := UiFont.head()
		var w := maxf(big.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x,
			font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x) + 20.0
		var r := Rect2(Vector2(-w / 2.0, 0), Vector2(w, 32)).abs()
		r.position = r.position.round()
		Hud.gilded_frame(self, r)
		draw_string(big, Vector2(r.position.x, 15), title, HORIZONTAL_ALIGNMENT_CENTER, w, 15, GOLD)
		draw_string(font, Vector2(r.position.x, 27), line, HORIZONTAL_ALIGNMENT_CENTER, w, 10, Color("e8dcc0"))

## Shown for a moment whenever the power changes: every unlocked sign's
## glyph in swap order, the active one in a gold frame, its power named below.
class _PowerStrip extends Node2D:
	const SHOW := 1.6
	const CELL := 19
	var _t := 0.0
	var _icons := {}

	func flash() -> void:
		if GameState.powers().size() == 0:
			return
		_t = SHOW
		queue_redraw()

	func is_showing() -> bool:
		return _t > 0.0

	func _process(delta: float) -> void:
		if _t > 0.0:
			_t -= delta
			modulate.a = clampf(_t / 0.3, 0.0, 1.0)
			queue_redraw()

	func _icon(id: String) -> Texture2D:
		if not _icons.has(id):
			var path := "res://assets/ui/icon_%s.png" % id
			_icons[id] = load(path) if ResourceLoader.exists(path) else load("res://assets/ui/icon_star.png")
		return _icons[id]

	func _draw() -> void:
		if _t <= 0.0:
			return
		var list := GameState.powers()
		var active := GameState.active_sign()
		var font := ThemeDB.fallback_font
		var label := String(Zodiac.SIGNS[active]["power"]).to_upper() if active != "" else ""
		var w := maxf(list.size() * CELL + 2, font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 6)
		Hud.gilded_frame(self, Rect2(0, 0, w, CELL + 12))
		for i in list.size():
			var cell := Rect2(2 + i * CELL, 2, CELL - 2, CELL - 2)
			var on := list[i] == active
			if on:
				draw_rect(cell, Color("3a2a10"))
				draw_rect(cell, GOLD, false, 1.0)
			var tex := _icon(list[i])
			draw_texture(tex, (cell.get_center() - tex.get_size() / 2.0).round(),
				Color.WHITE if on else Color(1, 1, 1, 0.35))
		draw_string(font, Vector2(3, CELL + 9), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("ffe08a"))
