extends Node
## Plays the menu song and fades it out while driving. It keeps playing while a map loads.

const MENU_SONG := "res://assets/audio/music_menu.ogg"
const VOLUME := -10.0
const SILENT := -60.0
const FADE_IN := 1.2  ## Seconds
const FADE_OUT := 0.7

var _player := AudioStreamPlayer.new()
var _wanted: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var song: AudioStreamOggVorbis = load(MENU_SONG)
	song.loop = true
	_player.stream = song
	_player.volume_db = SILENT
	add_child(_player)


func play() -> void:
	_wanted = true
	if not _player.playing:
		_player.play()


func fade_out() -> void:
	_wanted = false


func is_audible() -> bool:
	return _player.playing and _player.volume_db > SILENT + 1.0


func _process(delta: float) -> void:
	# Volume moves evenly for the ear, not in decibels.
	var full := db_to_linear(VOLUME)
	var now := db_to_linear(_player.volume_db)
	now = move_toward(now, full if _wanted else 0.0, full * delta / (FADE_IN if _wanted else FADE_OUT))
	_player.volume_db = maxf(linear_to_db(now), SILENT)
	if not _wanted and now <= 0.0 and _player.playing:
		_player.stop()
