extends Node
## Background music. Each scene names its track in _ready() with
## Music.play("nest"); changing track crossfades, asking for the track that
## is already playing does nothing, so walking between rooms that share a
## track never restarts it. Tracks are seamless OGG loops made by
## tools/music/compose.py. Plays on its own "Music" bus; sound effects use
## "SFX". Both volumes (0..1, set in the pause menu) are kept here and saved
## to user://settings.cfg.

const TRACKS := {
	"title": "res://assets/music/title.ogg",
	"nest": "res://assets/music/nest.ogg",
	"nave": "res://assets/music/nave.ogg",
	"crypt": "res://assets/music/crypt.ogg",
	"stage": "res://assets/music/stage.ogg",
	"catacombs": "res://assets/music/catacombs.ogg",
	"spires": "res://assets/music/spires.ogg",
}
const VOLUME_DB := -6.0
const FADE := 0.8
const SILENT_DB := -40.0

const SETTINGS := "user://settings.cfg"
const BUSES := ["Music", "SFX"]
const DEFAULT_VOLUME := 0.8

var current := ""
var _volume := {"Music": DEFAULT_VOLUME, "SFX": DEFAULT_VOLUME}
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # keeps playing while menus pause the game
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		for bus in BUSES:
			_volume[bus] = clampf(float(cfg.get_value("volume", bus, DEFAULT_VOLUME)), 0.0, 1.0)
	for bus in BUSES:
		_apply_volume(bus)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = SILENT_DB
		add_child(p)
		_players.append(p)

func play(track: String) -> void:
	if track == current or not TRACKS.has(track):
		return
	current = track
	# Cancel a fade still in progress: its pending stop() would otherwise
	# silence the player we are about to reuse (quick Nave -> Nest -> Crypt).
	if _tween and _tween.is_valid():
		_tween.kill()
	var stream: AudioStreamOggVorbis = load(TRACKS[track])
	stream.loop = true
	var old := _players[_active]
	_active = 1 - _active
	var new := _players[_active]
	new.stream = stream
	new.volume_db = SILENT_DB
	new.play()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(new, "volume_db", VOLUME_DB, FADE).set_trans(Tween.TRANS_SINE)
	if old.playing:
		_tween.tween_property(old, "volume_db", SILENT_DB, FADE).set_trans(Tween.TRANS_SINE)
		_tween.chain().tween_callback(old.stop)

## Fade out to silence (microgames have none yet).
func stop() -> void:
	if current == "":
		return
	current = ""
	if _tween and _tween.is_valid():
		_tween.kill()
	var p := _players[_active]
	_tween = create_tween()
	_tween.tween_property(p, "volume_db", SILENT_DB, FADE)
	_tween.tween_callback(p.stop)

## Volume of "Music" or "SFX", 0 (silent) to 1 (full).
func volume(bus: String) -> float:
	return float(_volume.get(bus, DEFAULT_VOLUME))

func set_volume(bus: String, v: float) -> void:
	if not _volume.has(bus):
		return
	_volume[bus] = clampf(v, 0.0, 1.0)
	_apply_volume(bus)
	var cfg := ConfigFile.new()
	for b in BUSES:
		cfg.set_value("volume", b, _volume[b])
	cfg.save(SETTINGS)

func _apply_volume(bus: String) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i == -1:
		return
	var v := volume(bus)
	AudioServer.set_bus_mute(i, v <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))
