extends CanvasLayer
## On-screen buttons, visible only while the player is using touch. Each button fires a
## regular input action, so gameplay code never knows about touch.
##
## Gilded pixel-art medallions (tools/sprites/ui.py) with an icon for what
## the button does and a small label underneath. The power button shows the
## equipped zodiac glyph, its power name and a cooldown ring; the swap button
## only appears once two signs are unlocked.

const UI := "res://assets/ui/"
const LABEL_INK := Color("efe3c6")
const LABEL_OUTLINE := Color("1a1012")

# action, icon, anchor corner, offset from that corner of the safe area,
# radius, label, icon scale. Anchoring keeps thumbs on the same spots on
# any aspect ratio.
# The movement pair is the largest (the thumb rests there all game) and
# their touch areas are tall rectangles that meet in the middle, so a thumb
# that drifts between, above or below the medallions still steers.
const MOVE_AREA := Vector2(92, 140)
const LAYOUT := [
	["move_left", "left", "bottom_left", Vector2(58, -62), 38, "", 3],
	["move_right", "right", "bottom_left", Vector2(150, -62), 38, "", 3],
	["jump", "jump", "bottom_right", Vector2(-54, -62), 32, "JUMP", 2],
	["attack", "attack", "bottom_right", Vector2(-132, -44), 26, "DRUMSTICK", 2],
	["power", "star", "bottom_right", Vector2(-110, -118), 26, "POWER", 2],
	["lasso", "lasso", "bottom_right", Vector2(-196, -88), 26, "LASSO", 2],
	["swap_power", "swap", "bottom_right", Vector2(-40, -170), 17, "SWAP", 1],
	["pause", "pause", "top_right", Vector2(-24, 52), 17, "", 1],
]

var _buttons := {} # action -> {btn, icon, label, art}
var _player: Node

func _ready() -> void:
	add_to_group("touch_controls")
	layer = 10
	for b in LAYOUT:
		_make_button(b[0], b[1], b[4], b[5], b[6])
	_layout()
	get_viewport().size_changed.connect(_layout)
	GameState.loadout_changed.connect(_refresh_power)
	_refresh_power()
	# Shown while the player uses touch; keyboard and pad players get the
	# key legend instead. Any touch brings the buttons back.
	visible = InputSetup.device == "touch"
	InputSetup.device_changed.connect(func(d: String) -> void: visible = d == "touch")

func _layout() -> void:
	var safe := Screen.safe_rect(get_viewport())
	for b in LAYOUT:
		var corner := safe.end
		match b[2]:
			"bottom_left": corner = Vector2(safe.position.x, safe.end.y)
			"top_right": corner = Vector2(safe.end.x, safe.position.y)
		var btn: TouchScreenButton = _buttons[b[0]]["btn"]
		btn.position = (corner + b[3] - btn.texture_normal.get_size() / 2.0).round()

func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player and _player.has_signal("interactable_changed"):
			_player.connect("interactable_changed", _on_interactable_changed)
	if _player and _player.has_method("power_ready_ratio"):
		var art: _ButtonArt = _buttons["power"]["art"]
		art.set_cooldown(_player.call("power_ready_ratio"))

func _make_button(action: String, icon_name: String, radius: int, text: String, icon_scale: int) -> void:
	var frame: Texture2D = load(UI + "btn_%d.png" % radius)
	var frame_pressed: Texture2D = load(UI + "btn_%d_pressed.png" % radius)
	var btn := TouchScreenButton.new()
	btn.texture_normal = frame
	btn.texture_pressed = frame_pressed
	btn.action = action
	btn.passby_press = action.begins_with("move_") # slide thumb between left/right
	btn.visibility_mode = TouchScreenButton.VISIBILITY_TOUCHSCREEN_ONLY
	if action.begins_with("move_"):
		var rect := RectangleShape2D.new()
		rect.size = MOVE_AREA
		btn.shape = rect
	else:
		var circle := CircleShape2D.new()
		circle.radius = radius * 1.25 # hit area larger than the drawn button
		btn.shape = circle
	btn.shape_centered = true

	var art := _ButtonArt.new()
	art.position = frame.get_size() / 2.0
	art.radius = radius
	art.text = text
	art.icon = load(UI + "icon_%s.png" % icon_name)
	art.icon_scale = icon_scale
	btn.add_child(art)
	btn.pressed.connect(art.set_pressed.bind(true))
	btn.released.connect(art.set_pressed.bind(false))
	add_child(btn)
	_buttons[action] = {"btn": btn, "art": art}

## While Feebus stands at a door or the console, the drumstick button
## becomes a context button showing what it will do.
func _on_interactable_changed(obj: Node) -> void:
	var art: _ButtonArt = _buttons["attack"]["art"]
	if obj:
		art.icon = load(UI + "icon_%s.png" % String(obj.get("icon")))
		art.text = String(obj.get("verb"))
		art.highlight = true
	else:
		art.icon = load(UI + "icon_attack.png")
		art.text = "DRUMSTICK"
		art.highlight = false
	art.queue_redraw()

func _refresh_power() -> void:
	var sign_id := GameState.active_sign()
	var art: _ButtonArt = _buttons["power"]["art"]
	if sign_id == "":
		art.icon = load(UI + "icon_star.png")
		art.text = "NO POWER"
		art.dim = true
	else:
		var glyph := UI + "icon_%s.png" % sign_id
		art.icon = load(glyph) if ResourceLoader.exists(glyph) else load(UI + "icon_star.png")
		art.text = String(Zodiac.SIGNS[sign_id]["power"]).to_upper()
		art.dim = false
	art.queue_redraw()
	(_buttons["swap_power"]["btn"] as TouchScreenButton).visible = GameState.unlocked_signs.size() >= 2

class _ButtonArt extends Node2D:
	var radius := 26
	var text := ""
	var icon: Texture2D
	var icon_scale := 2
	var dim := false
	var highlight := false
	var _pressed := false
	var _cooldown := 1.0

	func set_pressed(v: bool) -> void:
		_pressed = v
		queue_redraw()

	func set_cooldown(v: float) -> void:
		if absf(v - _cooldown) > 0.02:
			_cooldown = v
			queue_redraw()

	func _draw() -> void:
		if icon:
			var sz := icon.get_size() * icon_scale
			var pos := (-sz / 2.0).round() + Vector2(0, 1 if _pressed else 0)
			var tint := Color(1, 1, 1, 0.35) if dim else Color.WHITE
			draw_texture_rect(icon, Rect2(pos, sz), false, tint)
		if highlight: # pulsing ring: "press me"
			var a := 0.55 + 0.35 * sin(Time.get_ticks_msec() / 160.0)
			draw_arc(Vector2.ZERO, radius + 2.0, 0, TAU, 32, Color(1.0, 0.85, 0.35, a), 2.0)
			queue_redraw()
		if not dim and _cooldown < 1.0: # recharge ring over the gold rim
			draw_arc(Vector2.ZERO, radius - 2.5, -PI / 2, -PI / 2 + TAU * _cooldown, 32,
				Color(0.25, 0.56, 0.84, 0.95), 2.0)
		if text != "":
			var font := ThemeDB.fallback_font
			var size := 10
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			var at := Vector2(-w / 2.0, radius + 9).round()
			draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, LABEL_OUTLINE)
			draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, LABEL_INK)
