class_name CartridgeMenu
extends CanvasLayer
## Cartridge picker opened at the Nest console. Pauses the game.
## Touch: tap a cartridge. Keys/pad: up/down, then jump/attack/enter.
## Owned cartridges are playable; the rest show "???" and where to look.

const GOLD := Color("c9a227")
const INK := Color("efe3c6")
const DIM := Color("8a7a6a")
const ROW_H := 30
const PANEL_W := 300

var _rows: Array[Button] = []

func _enter_tree() -> void:
	add_to_group("cartridge_menu")

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true

	var vis := Screen.visible_size(get_viewport())
	var root := Control.new()
	root.size = vis
	add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.02, 0.03, 0.78)
	shade.size = vis
	root.add_child(shade)

	var panel := _Panel.new()
	var h := 52 + Cartridges.LIST.size() * (ROW_H + 4) + 34
	panel.size = Vector2(PANEL_W, h)
	panel.position = ((vis - panel.size) / 2.0).round()
	root.add_child(panel)

	var y := 40
	for c in Cartridges.LIST:
		var owned := GameState.has_item("cartridge", c["id"])
		var playable := owned and String(c["scene"]) != ""
		var b := _button(panel, Rect2(14, y, PANEL_W - 28, ROW_H))
		if playable:
			var best := int(GameState.microgame_best.get(c["id"], 0))
			b.text = "%s\n%s" % [String(c["title"]).to_upper(), c["blurb"] if best == 0 else "Best: %d" % best]
			b.pressed.connect(launch.bind(String(c["id"])))
		elif owned:
			b.text = "%s\nComing soon" % String(c["title"]).to_upper()
			b.disabled = true
		else:
			b.text = "???\nHidden in %s" % c["where"]
			b.disabled = true
		_rows.append(b)
		y += ROW_H + 4
	var back := _button(panel, Rect2(PANEL_W / 2.0 - 50, y + 2, 100, 22))
	back.text = "BACK"
	back.pressed.connect(close)
	_rows.append(back)
	for b in _rows: # first playable row gets focus for keys and pads
		if not b.disabled:
			b.grab_focus()
			break

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("jump") or event.is_action_pressed("attack"):
		var f := get_viewport().gui_get_focus_owner()
		if f is Button and not (f as Button).disabled:
			(f as Button).pressed.emit()
			get_viewport().set_input_as_handled()

func launch(cart_id: String) -> void:
	var info := Cartridges.get_info(cart_id)
	if info.is_empty() or String(info["scene"]) == "":
		return
	GameState.go_to(info["scene"], "")

func close() -> void:
	get_tree().paused = false
	queue_free()

func _button(parent: Control, r: Rect2) -> Button:
	var b := Button.new()
	b.position = r.position
	b.size = r.size
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 10)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_focus_color", GOLD)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_disabled_color", DIM)
	b.add_theme_constant_override("line_spacing", -2)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("2a1a1c") if state != "disabled" else Color("1e1416")
		if state in ["hover", "pressed"]:
			sb.bg_color = Color("3a2426")
		sb.border_color = GOLD if state in ["focus", "hover", "pressed"] else Color("4a3a2a")
		sb.set_border_width_all(1)
		sb.content_margin_left = 10
		if state == "focus":
			sb.draw_center = false
		b.add_theme_stylebox_override(state, sb)
	parent.add_child(b)
	return b

class _Panel extends Control:
	func _draw() -> void:
		Hud.gilded_frame(self, Rect2(Vector2.ZERO, size))
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(0, 24), "CARTRIDGE CONSOLE", HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, CartridgeMenu.GOLD)
