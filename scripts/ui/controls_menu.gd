class_name ControlsMenu
extends Control
## The Controls screen (title screen): every action with its keyboard key
## and gamepad button. Choose a key to rebind it, then press the new key
## (Esc cancels). Taking a key another action uses swaps the two. Pad
## buttons are listed but fixed. Bindings save at once (InputSetup).

signal closed

const SIZE := Vector2(340, 300)
const ROW_H := 21.0
const INK := Color("efe3c6")
const DIM := Color("a89a80")
const GOLD := Color("c9a227")
const PANEL := Color("1a1214")

var title_font: Font
var _rows := {}           # action -> Button
var _waiting := ""        # action waiting for a new key
var _reset: Button
var _back: Button

func _ready() -> void:
	size = SIZE
	var y := 46.0
	for a in InputSetup.ACTIONS:
		var b := _button("", Vector2(196, y), Vector2(70, ROW_H - 3))
		b.pressed.connect(_start_rebind.bind(String(a[0])))
		_rows[String(a[0])] = b
		y += ROW_H
	_reset = _button("Reset keys", Vector2(40, SIZE.y - 40), Vector2(120, 26))
	_reset.pressed.connect(func() -> void:
		InputSetup.reset_defaults()
		_refresh())
	_back = _button("Back", Vector2(SIZE.x - 160, SIZE.y - 40), Vector2(120, 26))
	_back.pressed.connect(close)
	_refresh()
	(_rows[String(InputSetup.ACTIONS[0][0])] as Button).grab_focus.call_deferred()

func _button(text: String, pos: Vector2, sz: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = sz
	b.add_theme_font_size_override("font_size", 10)
	b.add_theme_color_override("font_color", INK)
	for c in ["font_focus_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color("ffe08a"))
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("2a2024") if state != "pressed" else Color("3a2a2c")
		sb.border_color = GOLD if state in ["focus", "hover"] else Color("6e5410")
		sb.set_border_width_all(1)
		if state == "focus":
			sb.draw_center = false
			sb.set_border_width_all(2)
		b.add_theme_stylebox_override(state, sb)
	add_child(b)
	return b

func _refresh() -> void:
	for a in InputSetup.ACTIONS:
		var id := String(a[0])
		(_rows[id] as Button).text = "Press a key" if id == _waiting else InputSetup.key_for(id)
	_reset.disabled = InputSetup.is_default()
	queue_redraw()

func _start_rebind(action: String) -> void:
	_waiting = action
	_refresh()

func is_waiting() -> bool:
	return _waiting != ""

## Rebinds the action waiting for a key (also used by the self-test).
func take_key(key: int) -> void:
	if _waiting == "":
		return
	var action := _waiting
	_waiting = ""
	if key != KEY_ESCAPE:
		InputSetup.rebind(action, key)
	_refresh()
	(_rows[action] as Button).grab_focus()

func close() -> void:
	closed.emit()
	queue_free()

func _input(event: InputEvent) -> void:
	if _waiting != "":
		if event is InputEventKey and event.is_pressed() and not event.is_echo():
			var k := (event as InputEventKey).physical_keycode
			if k == KEY_NONE:
				k = (event as InputEventKey).keycode
			take_key(int(k))
			get_viewport().set_input_as_handled()
		elif event is InputEventJoypadButton or event is InputEventMouseButton or event is InputEventScreenTouch:
			if event.is_pressed():
				take_key(KEY_ESCAPE) # anything but a key cancels
				get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()

func _draw() -> void:
	Hud.gilded_frame(self, Rect2(Vector2.ZERO, size))
	var font := ThemeDB.fallback_font
	if title_font:
		draw_string(title_font, Vector2(0, 30), "Controls", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color("ffe08a"))
	draw_string(font, Vector2(196, 42), "KEY", HORIZONTAL_ALIGNMENT_CENTER, 70, 10, DIM)
	draw_string(font, Vector2(276, 42), "PAD", HORIZONTAL_ALIGNMENT_CENTER, 50, 10, DIM)
	var y := 46.0
	for a in InputSetup.ACTIONS:
		var id := String(a[0])
		draw_string(UiFont.head(), Vector2(24, y + 14), String(a[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)
		var pad := InputSetup.pad_for(id)
		if pad != "":
			var font_w := font.get_string_size(pad, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			KeyCap.draw(self, Vector2(301 - roundf((font_w + 6.0) / 2.0), y + 9), pad, 10)
		y += ROW_H
	var note := "Esc cancels. Taking a key another action uses swaps them." if _waiting != "" else "Arrow keys always move and jump too."
	draw_string(font, Vector2(0, y + 10), note, HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, DIM)
