extends Node
## Background music. Each scene names its track in _ready() with
## Music.play("nest"); changing track crossfades, asking for the track that
## is already playing does nothing, so walking between rooms that share a
## track never restarts it. Tracks are seamless OGG loops made by
## tools/music/compose.py. Plays on its own "Music" bus so a future settings
## screen can set its volume separately from sound effects.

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

var current := ""
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # keeps playing while menus pause the game
	if AudioServer.get_bus_index("Music") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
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
