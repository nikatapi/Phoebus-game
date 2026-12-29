class_name PauseMenu
extends CanvasLayer
## Pause menu for the Nest and the levels (added by the HUD). Opened with
## Esc / P, the pad's Start or the on-screen pause button; pauses the game.
## Music and Sound volume sliders (saved by Music), then
## Resume, Controls (keyboard rebinding, not on phones), Return to the Nest
## (in a level: back at that world's door) and Title screen. Progress is
## saved as it is collected, so leaving loses only the checkpoint.

const FONT_PATH := "res://assets/fonts/Jacquard12-Regular.ttf"
const TITLE := "res://scenes/title.tscn"
const NEST := "res://scenes/levels/nest.tscn"
const GOLD := Color("c9a227")
const INK := Color("efe3c6")
const PANEL := Color("1a1214")
const W := 220.0

var _root: Control
var _panel: Control
var _buttons: Array[Button] = []
var _sliders := {}  # bus -> HSlider
var _values := {}   # bus -> Label showing the percentage
var _controls: ControlsMenu
var _font: Font

func _ready() -> void:
	add_to_group("pause_menu")
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = load(FONT_PATH)
	_root = Control.new()
	_root.visible = false
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.02, 0.03, 0.72)
	shade.name = "Shade"
	_root.add_child(shade)
	_panel = _Panel.new()
	_panel.set("font", _font)
	_root.add_child(_panel)
	for row in [["Music", "Music"], ["SFX", "Sound"]]:
		_volume_row(String(row[0]), String(row[1]))
	_layout()
	get_viewport().size_changed.connect(_layout)

func is_open() -> bool:
	return _root.visible

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		if is_open() and _controls == null and event.is_action_pressed("ui_cancel"):
			resume()
			get_viewport().set_input_as_handled()
		elif is_open() and _controls == null and (event.is_action_pressed("jump") or event.is_action_pressed("attack")):
			var f := get_viewport().gui_get_focus_owner()
			if f is Button:
				(f as Button).pressed.emit()
				get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if is_open():
		if _controls == null:
			resume()
	elif can_open():
		open()

## Not over another menu (the cartridge console), nor during a cutscene.
func can_open() -> bool:
	if get_tree().paused:
		return false
	var p := get_tree().get_first_node_in_group("player")
	return p == null or not bool(p.get("cutscene"))

func open() -> void:
	if is_open():
		return
	get_tree().paused = true
	for b in _buttons:
		b.queue_free()
	_buttons.clear()
	_add("Resume", resume)
	if not OS.has_feature("mobile"):
		_add("Controls", _open_controls)
	if not _in_nest():
		_add("Return to the Nest", _to_nest)
	_add("Title screen", _to_title)
	for bus in _sliders:
		(_sliders[bus] as HSlider).set_value_no_signal(roundf(Music.volume(bus) * 10.0))
		_show_value(bus)
	_root.visible = true
	_layout()
	_buttons[0].grab_focus()

func resume() -> void:
	if _controls:
		return
	_root.visible = false
	get_tree().paused = false

func _in_nest() -> bool:
	var s := get_tree().current_scene
	return s != null and s.scene_file_path == NEST

func _to_nest() -> void:
	var s := get_tree().current_scene
	var lid := String(s.get("level_id")) if s and s.get("level_id") != null else ""
	GameState.go_to(NEST, lid + "_door" if lid != "" else "")

func _to_title() -> void:
	GameState.go_to(TITLE, "")

func _open_controls() -> void:
	_panel.visible = false
	_controls = ControlsMenu.new()
	_controls.title_font = _font
	_root.add_child(_controls)
	_controls.closed.connect(func() -> void:
		_controls = null
		_panel.visible = true
		for b in _buttons:
			if b.text == "Controls":
				b.grab_focus())
	_layout()

func _add(text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", INK)
	for c in ["font_focus_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color("ffe08a"))
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("2a1a1c") if state != "pressed" else Color("3a2426")
		sb.border_color = GOLD if state != "normal" else Color("8a6a18")
		sb.set_border_width_all(2)
		sb.content_margin_bottom = 4
		if state == "focus":
			sb.draw_center = false
		b.add_theme_stylebox_override(state, sb)
	b.pressed.connect(action)
	_panel.add_child(b)
	_buttons.append(b)

## A "Music" / "Sound" row: label, a 0..10 slider (left/right on keys and
## pads, drag on touch) and the percentage.
func _volume_row(bus: String, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", INK)
	_panel.add_child(label)
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 10
	s.step = 1
	s.focus_mode = Control.FOCUS_ALL
	var track := StyleBoxFlat.new()
	track.bg_color = Color("2a1a1c")
	track.border_color = Color("6e5410")
	track.set_border_width_all(1)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	s.add_theme_stylebox_override("slider", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = GOLD
	s.add_theme_stylebox_override("grabber_area", fill)
	var fill_hi := StyleBoxFlat.new()
	fill_hi.bg_color = Color("ffe08a")
	s.add_theme_stylebox_override("grabber_area_highlight", fill_hi)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color("ffe08a")
	focus.set_border_width_all(1)
	focus.expand_margin_left = 3
	focus.expand_margin_right = 3
	focus.expand_margin_top = 3
	focus.expand_margin_bottom = 3
	s.add_theme_stylebox_override("focus", focus)
	var knob := Image.create(6, 12, false, Image.FORMAT_RGBA8)
	knob.fill(Color("efe3c6"))
	knob.fill_rect(Rect2i(1, 1, 4, 10), GOLD)
	var tex := ImageTexture.create_from_image(knob)
	for icon in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(icon, tex)
	s.value_changed.connect(func(v: float) -> void:
		Music.set_volume(bus, v / 10.0)
		_show_value(bus)
		if bus == "SFX":
			Sfx.play("pickup_cd"))
	_panel.add_child(s)
	var val := Label.new()
	val.add_theme_font_size_override("font_size", 11)
	val.add_theme_color_override("font_color", INK)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_panel.add_child(val)
	_sliders[bus] = s
	_values[bus] = val
	label.set_meta("row", bus)
	_show_value(bus)

func _show_value(bus: String) -> void:
	var v := int(roundf(Music.volume(bus) * 100.0))
	(_values[bus] as Label).text = "Off" if v == 0 else "%d%%" % v

## The volume slider for "Music" or "SFX" (for the self-test).
func slider(bus: String) -> HSlider:
	return _sliders.get(bus)

func _layout() -> void:
	var vis := Screen.visible_size(get_viewport())
	_root.size = vis
	(_root.get_node("Shade") as ColorRect).size = vis
	_panel.size = Vector2(W, 52.0 + _sliders.size() * 24.0 + 6.0 + _buttons.size() * 38.0 + 8.0)
	_panel.position = ((vis - _panel.size) / 2.0).round()
	var y := 50.0
	for c in _panel.get_children():
		if c is Label and c.has_meta("row"):
			var bus := String(c.get_meta("row"))
			(c as Label).position = Vector2(20, y)
			(c as Label).size = Vector2(50, 18)
			(_sliders[bus] as HSlider).position = Vector2(72, y + 2)
			(_sliders[bus] as HSlider).size = Vector2(W - 72 - 56, 14)
			(_values[bus] as Label).position = Vector2(W - 54, y)
			(_values[bus] as Label).size = Vector2(34, 18)
			y += 24.0
	y += 6.0
	for b in _buttons:
		b.position = Vector2(20, y)
		b.size = Vector2(W - 40.0, 30)
		y += 38.0
	if _controls:
		_controls.position = ((vis - _controls.size) / 2.0).round()

class _Panel extends Control:
	var font: Font

	func _draw() -> void:
		Hud.gilded_frame(self, Rect2(Vector2.ZERO, size))
		if font:
			draw_string(font, Vector2(0, 34), "Paused", HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, Color("ffe08a"))
