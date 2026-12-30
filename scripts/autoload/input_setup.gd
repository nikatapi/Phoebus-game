extends Node
## Defines input actions in code so the bindings live in version control
## in a readable form. Touch buttons trigger the same actions.
##
## Also tracks which kind of device the player last used ("touch", "keys",
## "pad") so on-screen hints can show the right key or button, and lets the
## player rebind each action's main key (saved to user://controls.cfg).
## Each action has one main key, which can be rebound, plus fixed spare keys
## (arrows, IJKL); a spare key that another action now uses as its main key
## is dropped, so one key never triggers two actions.

signal device_changed(device: String)
signal bindings_changed

const SAVE_PATH := "user://controls.cfg"

const KEYS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_down": [KEY_S, KEY_DOWN],
	"jump": [KEY_SPACE, KEY_Z, KEY_W, KEY_UP],
	"attack": [KEY_X, KEY_J],
	"lasso": [KEY_F, KEY_I],
	"power": [KEY_C, KEY_K],
	"swap_power": [KEY_V, KEY_L],
	"power_1": [KEY_1], # pick a power directly, in swap order
	"power_2": [KEY_2],
	"power_3": [KEY_3],
	"power_4": [KEY_4],
	"help": [KEY_H, KEY_F1],
	"pause": [KEY_ESCAPE, KEY_P],
}

const PAD_BUTTONS := {
	"jump": [JOY_BUTTON_A],
	"attack": [JOY_BUTTON_X],
	"power": [JOY_BUTTON_B],
	"lasso": [JOY_BUTTON_RIGHT_SHOULDER],
	"swap_power": [JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER],
	"help": [JOY_BUTTON_BACK],
	"pause": [JOY_BUTTON_START],
	"move_left": [JOY_BUTTON_DPAD_LEFT],
	"move_right": [JOY_BUTTON_DPAD_RIGHT],
	"move_down": [JOY_BUTTON_DPAD_DOWN],
}

## Rebindable actions in the order the Controls screen lists them, with
## the player-facing name. Escape stays fixed so menus can always be left.
const ACTIONS := [
	["move_left", "Move left"],
	["move_right", "Move right"],
	["move_down", "Down"],
	["jump", "Jump / flutter / glide"],
	["attack", "Drumstick / use"],
	["lasso", "Lasso"],
	["power", "Zodiac power"],
	["swap_power", "Swap power"],
	["help", "Show controls"],
]

const PAD_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_BACK: "Back", JOY_BUTTON_START: "Start",
	JOY_BUTTON_DPAD_LEFT: "D-pad", JOY_BUTTON_DPAD_RIGHT: "D-pad", JOY_BUTTON_DPAD_DOWN: "D-pad",
}

## "touch", "keys" or "pad": whatever the player used last.
var device := "keys"
var main_keys := {}   # action -> int (physical keycode)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("mobile") or (OS.has_feature("web_android") or OS.has_feature("web_ios")):
		device = "touch"
	for action in KEYS:
		_ensure(action)
	for action in PAD_BUTTONS:
		_ensure(action)
		for b in PAD_BUTTONS[action]:
			var ev := InputEventJoypadButton.new()
			ev.button_index = b
			InputMap.action_add_event(action, ev)
	_add_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)
	reset_defaults(false)
	_load()

func _ensure(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.3)

func _add_axis(action: String, axis: JoyAxis, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action, ev)

# --- Device tracking -----------------------------------------------------------

func _input(event: InputEvent) -> void:
	var d := ""
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		if event.device != InputEvent.DEVICE_ID_EMULATION: # not a mouse posing as a finger
			d = "touch"
	elif event is InputEventKey and event.is_pressed():
		d = "keys"
	elif event is InputEventJoypadButton and event.is_pressed():
		d = "pad"
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5:
		d = "pad"
	if d != "":
		set_device(d)

func set_device(d: String) -> void:
	if d != device:
		device = d
		device_changed.emit(device)

## Whether hints should show keys or pad buttons (false on touch).
func shows_hints() -> bool:
	return device != "touch"

# --- Bindings ------------------------------------------------------------------

## Makes `key` the main key of `action`. If another action had it as its
## main key, the two swap, so nothing is left without a key.
func rebind(action: String, key: int) -> void:
	if not main_keys.has(action):
		return
	var old: int = main_keys[action]
	for other in main_keys:
		if other != action and main_keys[other] == key:
			main_keys[other] = old
	main_keys[action] = key
	_apply()
	_save()

func reset_defaults(save := true) -> void:
	main_keys.clear()
	for action in KEYS:
		main_keys[action] = int(KEYS[action][0])
	_apply()
	if save:
		_save()

func is_default() -> bool:
	for action in KEYS:
		if int(main_keys[action]) != int(KEYS[action][0]):
			return false
	return true

func _apply() -> void:
	var taken := {}
	for action in main_keys:
		taken[int(main_keys[action])] = true
	for action in KEYS:
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				InputMap.action_erase_event(action, ev)
		var keys: Array = [int(main_keys[action])]
		for k in KEYS[action].slice(1):
			if not taken.has(int(k)) and not keys.has(int(k)):
				keys.append(int(k))
		for k in keys:
			var ev := InputEventKey.new()
			ev.physical_keycode = int(k) as Key
			InputMap.action_add_event(action, ev)
	bindings_changed.emit()

func _save() -> void:
	var cfg := ConfigFile.new()
	for action in main_keys:
		cfg.set_value("keys", action, int(main_keys[action]))
	cfg.save(SAVE_PATH)

func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for action in KEYS:
		if cfg.has_section_key("keys", action):
			main_keys[action] = int(cfg.get_value("keys", action))
	_apply()

# --- Labels --------------------------------------------------------------------

## The label printed on a key, following the player's keyboard layout.
func key_name(key: int) -> String:
	var physical: Key = key as Key
	var label: Key = DisplayServer.keyboard_get_label_from_physical(physical)
	if label == KEY_NONE:
		label = physical
	var s := OS.get_keycode_string(label)
	match s:
		"Escape": return "Esc"
	return s

func key_for(action: String) -> String:
	if not main_keys.has(action):
		return ""
	return key_name(int(main_keys[action]))

func pad_for(action: String) -> String:
	if action == "move_left" or action == "move_right":
		return "Stick"
	var b: Array = PAD_BUTTONS.get(action, [])
	if b.is_empty():
		return ""
	var n: String = PAD_NAMES.get(b[0], "?")
	return n

## The key or button to show for `action` on the device in use; "" on touch.
func hint(action: String) -> String:
	match device:
		"keys": return key_for(action)
		"pad": return pad_for(action)
	return ""

## "TAP" on touch, else "PRESS SPACE" (or the pad button): for "... TO START".
func press_word() -> String:
	if device == "touch":
		return "TAP"
	return "PRESS " + hint("jump").to_upper()

## How to steer in the microgames on the device in use.
func steer_hint() -> String:
	match device:
		"keys": return "%s / %s to steer" % [key_for("move_left"), key_for("move_right")]
		"pad": return "Stick or D-pad to steer"
	return "Hold a side panel to steer"
