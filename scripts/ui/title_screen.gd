extends Node2D
## Launch screen: Feebus posing with a cartridge held high, a giant broken
## glass leaking water behind him, Plague Motes drifting about, and an
## abandoned drum kit off to the side, over the moonlit Crypt backdrop.
## Art: tools/sprites/title.py and feebus.py. Fonts: Jersey 15 (logo) and Jersey 10 (OFL), see UiFont.
##
## CONTINUE (when a save has progress) goes to the Nest. NEW GAME asks
## before erasing a save. With no save there is a single START button.

const NEST := "res://scenes/levels/nest.tscn"
const LOGO := preload("res://assets/title/logo.png")
const SUBTITLE := "A tale of broken glasses and tons of retro games"
const GLASS := preload("res://assets/title/glass.png")
const DRUMS := preload("res://assets/title/drums.png")
const POSE := preload("res://assets/sprites/feebus_pose.png")
const MOTE := preload("res://assets/sprites/mote.png")
const EARTH := preload("res://assets/tiles/crypt/earth.png")
const COBBLE := preload("res://assets/tiles/crypt/cobble_top.png")

const ART_SCALE := 3.0        # glass, drums, Feebus; viruses use 2 or 3 for depth
const GROUND_H := 48.0
const CRACK_AT := Vector2(73, 47)    # leak start, glass.png pixels
const PUDDLE_Y := 71.0               # leak end, glass.png pixels
const GOLD := Color("c9a227")
const INK := Color("efe3c6")
const PANEL := Color("1a1214")

var _font: FontFile
var _ground: Node2D
var _glass: Sprite2D
var _drums: Sprite2D
var _feebus: AnimatedSprite2D
var _logo: Sprite2D
var _subtitle: Label
var _motes: Array = []   # [sprite, base: Vector2, phase, speed, amp, drift]
var _drops: Array = []   # [y, speed] along the leak, in glass pixels
var _drop_t := 0.0
var _ui: CanvasLayer
var _buttons: Array[Button] = []
var _confirm: Control
var _controls: ControlsMenu
var _fade: ColorRect
var _t := 0.0
var _leaving := false

func _ready() -> void:
	Music.play("title")
	RenderingServer.set_default_clear_color(Color("0a1440"))
	_font = UiFont.body()

	var bd := GothicBackdrop.new()
	bd.folder = "res://assets/backdrop/crypt/"
	bd.sky_top = Color("0a1440")
	bd.auto_scroll = 14.0
	add_child(bd)

	_ground = Node2D.new()
	add_child(_ground)
	for i in 5: # motes behind the glass: smaller and dimmer
		_add_mote(2.0, Color(0.5, 0.55, 0.62), i, 0.36, 0.7)
	_glass = _sprite(GLASS)
	_drums = _sprite(DRUMS)
	_feebus = Sheets.sprite(POSE, Vector2i(40, 48), [["pose", 2, 1.4, true]], true)
	_feebus.scale = Vector2(ART_SCALE, ART_SCALE)
	add_child(_feebus)
	for i in 3: # motes in front, kept below the logo so the title stays readable
		_add_mote(3.0, Color.WHITE, i + 7, 0.42, 0.68)
	_logo = _sprite(LOGO, 1.0)
	# live text, so it stays even at fractional window scales (the logo is art)
	_subtitle = Label.new()
	_subtitle.text = SUBTITLE
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_theme_font_override("font", UiFont.body())
	_subtitle.add_theme_font_size_override("font_size", 20)
	_subtitle.add_theme_color_override("font_color", Color("efe3c6"))
	_subtitle.add_theme_color_override("font_outline_color", Color("1a1012"))
	_subtitle.add_theme_constant_override("outline_size", 3)
	add_child(_subtitle)

	_ui = CanvasLayer.new()
	_ui.layer = 5
	add_child(_ui)
	_build_menu()
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)

	_layout()
	get_viewport().size_changed.connect(_layout)

func _sprite(tex: Texture2D, s := ART_SCALE) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.scale = Vector2(s, s)
	add_child(sp)
	return sp

func _add_mote(s: float, tint: Color, i: int, y_from: float, y_to: float) -> void:
	var m := Sheets.sprite(MOTE, Vector2i(20, 20), [["float", 4, 6, true]], false)
	m.scale = Vector2(s, s)
	m.modulate = tint
	m.speed_scale = 0.7 + 0.1 * (i % 4)
	add_child(m)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + i * 31
	_motes.append([m, Vector2(rng.randf(), rng.randf_range(y_from, y_to)), rng.randf() * TAU,
		rng.randf_range(0.5, 1.1), rng.randf_range(10, 26), rng.randf_range(6, 16) * (1 if i % 2 else -1)])

# --- Layout: everything anchors to the screen edges and the ground line ----------

func _layout() -> void:
	var vis := Screen.visible_size(get_viewport())
	var safe := Screen.safe_rect(get_viewport())
	var ground_top := vis.y - GROUND_H
	for c in _ground.get_children():
		c.queue_free()
	var earth := _tiled(EARTH, Vector2(0, ground_top), Vector2(vis.x, GROUND_H))
	_ground.add_child(earth)
	_ground.add_child(_tiled(COBBLE, Vector2(0, ground_top - 1), Vector2(vis.x, COBBLE.get_height())))
	var gs := Vector2(GLASS.get_size()) * ART_SCALE
	_glass.position = Vector2(round(vis.x / 2.0 - gs.x / 2.0), ground_top + 6 - gs.y)
	var ds := Vector2(DRUMS.get_size()) * ART_SCALE
	_drums.position = Vector2(safe.end.x - ds.x - 6, ground_top + 4 - ds.y)
	_feebus.position = Vector2(safe.position.x + 96, ground_top + 4)
	_logo.position = Vector2(round(vis.x / 2.0 - LOGO.get_width() / 2.0), safe.position.y + 6)
	_subtitle.position = Vector2(0, _logo.position.y + LOGO.get_height() - 6)
	_subtitle.size = Vector2(vis.x, 22)
	_fade.size = vis
	_layout_menu(vis)

func _tiled(tex: Texture2D, pos: Vector2, size: Vector2) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.position = pos
	sp.region_enabled = true
	sp.region_rect = Rect2(Vector2.ZERO, size)
	sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	return sp

# --- Menu ---------------------------------------------------------------------

func _build_menu() -> void:
	if GameState.has_progress():
		_buttons.append(_button("Continue", continue_game))
		_buttons.append(_button("New Game", _ask_new_game))
	else:
		_buttons.append(_button("Start", start_new))
	if not OS.has_feature("mobile"): # phones use the on-screen buttons
		_buttons.append(_button("Controls", open_controls))
	_buttons[0].grab_focus.call_deferred()

func _layout_menu(vis: Vector2) -> void:
	var w := 132.0
	var gap := 16.0
	var total := w * _buttons.size() + gap * (_buttons.size() - 1)
	var x := roundf(vis.x / 2.0 - total / 2.0)
	for b in _buttons:
		b.size = Vector2(w, 30)
		b.position = Vector2(x, Screen.safe_rect(get_viewport()).end.y - 39)
		x += w + gap
	if _confirm:
		_confirm.position = ((vis - _confirm.size) / 2.0).round()
	if _controls:
		_controls.position = ((vis - _controls.size) / 2.0).round()

func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", INK)
	for c in ["font_focus_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color("ffe08a"))
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(PANEL, 0.88) if state != "pressed" else Color("2a1a1c")
		sb.border_color = GOLD if state != "normal" else Color("8a6a18")
		sb.set_border_width_all(2)
		sb.content_margin_bottom = 4
		if state == "focus":
			sb.draw_center = false
		b.add_theme_stylebox_override(state, sb)
	b.pressed.connect(action)
	_ui.add_child(b)
	return b

func _unhandled_input(event: InputEvent) -> void:
	if _leaving or _controls:
		return
	if event.is_action_pressed("jump") or event.is_action_pressed("attack"):
		var f := get_viewport().gui_get_focus_owner()
		if f is Button:
			(f as Button).pressed.emit()
			get_viewport().set_input_as_handled()

func continue_game() -> void:
	_leave()

func start_new() -> void:
	GameState.reset_progress()
	_leave()

func open_controls() -> ControlsMenu:
	if _controls == null and _confirm == null:
		_controls = ControlsMenu.new()
		_controls.title_font = _font
		_ui.add_child(_controls)
		for b in _buttons:
			b.visible = false
		_controls.closed.connect(_close_controls)
		_layout()
	return _controls

func _close_controls() -> void:
	_controls = null
	for b in _buttons:
		b.visible = true
	_buttons[_buttons.size() - 1].grab_focus()

func _ask_new_game() -> void:
	if _confirm:
		return
	_confirm = Control.new()
	_confirm.size = Vector2(300, 112)
	var panel := _Panel.new()
	panel.size = _confirm.size
	panel.font = _font
	_confirm.add_child(panel)
	_ui.add_child(_confirm)
	var keep := _button("Keep", _close_confirm)
	var erase := _button("Erase", start_new)
	for b in [erase, keep]:
		b.reparent(_confirm)
		b.size = Vector2(110, 30)
	erase.position = Vector2(30, 70)
	keep.position = Vector2(160, 70)
	keep.grab_focus()
	_layout()

func _close_confirm() -> void:
	_confirm.queue_free()
	_confirm = null
	_buttons[0].grab_focus()

func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.35)
	tw.tween_callback(GameState.go_to.bind(NEST, ""))

# --- Animation ----------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	var vis := Screen.visible_size(get_viewport())
	for m in _motes:
		var sp: AnimatedSprite2D = m[0]
		var base: Vector2 = m[1]
		var x := fposmod(base.x * vis.x + _t * float(m[5]), vis.x + 80.0) - 40.0
		var y := base.y * vis.y + sin(_t * float(m[3]) + float(m[2])) * float(m[4])
		x += cos(_t * float(m[3]) * 0.7 + float(m[2])) * float(m[4]) * 0.6
		sp.position = Vector2(x, y).round()
	# Leak: a drop every so often runs from the crack down to the puddle.
	_drop_t -= delta
	if _drop_t <= 0.0:
		_drop_t = randf_range(0.25, 0.6)
		_drops.append([CRACK_AT.y, 0.0])
	for d in _drops:
		d[1] += 60.0 * delta
		d[0] += d[1] * delta
	_drops = _drops.filter(func(d): return d[0] < PUDDLE_Y)
	queue_redraw()

## The leak from the crack: a trickle on the glass wall and falling drops,
## in glass pixels scaled like the glass. Drawn under the children, which
## is fine: nothing covers the outside of the glass's right wall.
func _draw() -> void:
	var s := _glass.scale.x
	var o := _glass.position
	draw_rect(Rect2(o + CRACK_AT * s, Vector2(s, s * 3)), Color("86c8ee"))
	for d in _drops:
		var p := o + Vector2(CRACK_AT.x + 1.0, roundf(float(d[0]))) * s
		draw_rect(Rect2(p, Vector2(s, s * 2)), Color("86c8ee"))
		draw_rect(Rect2(p + Vector2(0, s * 2), Vector2(s, s)), Color("3f86c0"))

class _Panel extends Control:
	var font: Font

	func _draw() -> void:
		Hud.gilded_frame(self, Rect2(Vector2.ZERO, size))
		draw_string(font, Vector2(0, 30), "Start a new game?", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color("ffe08a"))
		draw_string(font, Vector2(0, 54), "Your collection will be lost.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color("efe3c6"))
