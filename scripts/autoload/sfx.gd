extends Node
## Sound effects. Sfx.play("jump") from anywhere. A small pool of players
## lets sounds overlap (a pickup during a jump). Frequent sounds get a little
## random pitch so they never sound machine-gunned. Plays on its own "SFX"
## bus, separate from Music, for a future volume setting.
## Sounds are made by tools/music/sfx.py.

const DIR := "res://assets/sfx/"
const NAMES := ["jump", "flutter", "stick", "stick_hit", "thunk", "lasso",
	"plane_whistle", "plane_crash", "drum_solo", "cheer", "drum_kick", "drum_snare", "drum_cymbal",
	"pickup_cd", "pickup_cartridge", "pickup_controller", "pickup_zodiac", "door_locked",
	"skull_bonk", "root_rumble", "bone_crack", "crow_caw", "bell_clang", "bell_ding", "wind_gust", "level_clear",
	"pound_dive", "pound_land", "frost_pour", "ice_form", "ice_break", "shell_up", "shell_block"]
const VARY := {"jump": 0.06, "flutter": 0.08, "stick": 0.08, "stick_hit": 0.06, "thunk": 0.06, "lasso": 0.05, "pickup_cd": 0.03, "plane_whistle": 0.08, "plane_crash": 0.06}
const VOLUME_DB := -4.0
const VOICES := 8

var last := "" # most recent sound, for the self-test
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index("SFX") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "SFX")
	for n in NAMES:
		_streams[n] = load(DIR + n + ".wav")
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.volume_db = VOLUME_DB
		add_child(p)
		_players.append(p)

func play(sound: String) -> void:
	if not _streams.has(sound):
		push_warning("Unknown sound " + sound)
		return
	last = sound
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = _streams[sound]
	var v: float = VARY.get(sound, 0.0)
	p.pitch_scale = 1.0 + randf_range(-v, v)
	p.play()
