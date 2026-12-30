class_name KeyLegend
extends Control
## A strip of key caps along the bottom of the screen telling keyboard and
## gamepad players what each control does ("Space Jump  X Drumstick ...").
## Shown for a few seconds when a level starts, and toggled with the help
## key (H / F1, pad Back). Never shown on touch, where the on-screen
## buttons carry their own labels. Centred on its position.

const SHOW_FOR := 8.0
const FADE := 1.0
const FONT_SIZE := 10

var _t := SHOW_FOR
var _pinned := false

func _ready() -> void:
	add_to_group("key_legend")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	InputSetup.device_changed.connect(func(_d: String) -> void:
		_t = SHOW_FOR
		queue_redraw())
	InputSetup.bindings_changed.connect(queue_redraw)
	GameState.loadout_changed.connect(queue_redraw)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("help"):
		_pinned = not (_pinned or _t > 0.0)
		_t = 0.0
		queue_redraw()

func _process(delta: float) -> void:
	if _t > 0.0:
		_t -= delta
		queue_redraw()

func is_showing() -> bool:
	return InputSetup.shows_hints() and (_pinned or _t > 0.0)

## [hint text, label] pairs for the controls that matter right now.
func entries() -> Array:
	var move := "%s %s" % [InputSetup.hint("move_left"), InputSetup.hint("move_right")]
	if InputSetup.device == "pad":
		move = "Stick"
	var out: Array = [[move, "Move"], [InputSetup.hint("jump"), "Jump"],
		[InputSetup.hint("attack"), "Drumstick"], [InputSetup.hint("lasso"), "Lasso"]]
	if GameState.active_sign() != "":
		out.append([InputSetup.hint("power"), "Power"])
	var n := GameState.powers().size()
	if n >= 2:
		out.append([InputSetup.hint("swap_power"), "Swap"])
		if InputSetup.device == "keys":
			out.append(["1-%d" % mini(n, 4), "Pick"])
	out.append([InputSetup.hint("pause"), "Pause"])
	out.append([InputSetup.hint("help"), "Hide" if _pinned else "Controls"])
	return out

func _draw() -> void:
	if not InputSetup.shows_hints():
		return
	var font := ThemeDB.fallback_font
	if not is_showing():
		# A small reminder in the corner of where the legend is.
		var help := InputSetup.hint("help")
		var w := font.get_string_size("Controls", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		var x := -roundf((w + 16.0) / 2.0)
		modulate.a = 0.55
		x += KeyCap.draw(self, Vector2(x, 0), help, FONT_SIZE) + 4.0
		draw_string(font, Vector2(x, 3), "Controls", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, KeyCap.INK)
		return
	modulate.a = 1.0 if _pinned else clampf(_t / FADE, 0.0, 1.0)
	var items := entries()
	var widths: Array[float] = []
	var total := 0.0
	for e in items:
		var kw := maxf(float(FONT_SIZE) + 4.0, roundf(font.get_string_size(String(e[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x) + 6.0)
		var lw := font.get_string_size(String(e[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		widths.append(kw + 4.0 + lw)
		total += kw + 4.0 + lw + 12.0
	total -= 12.0
	var x := -roundf(total / 2.0)
	var back := Rect2(x - 8.0, -10.0, total + 16.0, 20.0)
	draw_rect(back, Color(0.06, 0.04, 0.05, 0.72))
	draw_rect(Rect2(back.position, Vector2(back.size.x, 1)), Color(KeyCap.LIGHT, 0.6))
	for i in items.size():
		var e: Array = items[i]
		var kx := x + KeyCap.draw(self, Vector2(x, 0), String(e[0]), FONT_SIZE) + 4.0
		draw_string(font, Vector2(kx, 3), String(e[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, KeyCap.INK)
		x += widths[i] + 12.0
