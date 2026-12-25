class_name CarAudio
extends Node
## Engine, tyre, turbo and impact sounds of the followed car.

const ENGINE := preload("res://assets/audio/engine_loop.wav")
const SKID := preload("res://assets/audio/skid_loop.wav")
const TURBO := preload("res://assets/audio/turbo_loop.wav")
const IMPACTS_FILE := "res://data/impact_sounds.json"
const SILENT := -60.0
const DEBRIS_SURFACES := ["metal", "car", "concrete"]

var car: Car
var _engine: AudioStreamPlayer
var _skid: AudioStreamPlayer
var _turbo: AudioStreamPlayer
var _impact: AudioStreamPlayer
var _debris: AudioStreamPlayer
var _impacts: Dictionary = {}
var _last_clip: AudioStream
var _revs: float = 0.0


func _init(owner_car: Car) -> void:
	car = owner_car


func _ready() -> void:
	_engine = _add(ENGINE, true, -13.0)
	_skid = _add(SKID, true, SILENT)
	_turbo = _add(TURBO, true, SILENT)
	_impact = _add(null, false, -4.0)
	_debris = _add(null, false, -9.0)
	_load_impacts()
	car.hit.connect(_on_hit)
	car.bumped.connect(func(speed: float, surface: String) -> void: _on_hit(minf(speed * 0.7, 16.0), surface))


func _process(delta: float) -> void:
	var speed := absf(car.speed_kmh())
	# Five gears: the revs climb inside each gear, then drop.
	var gear_size := car.data.top_speed / 5.0
	var gear := floorf(speed / gear_size)
	var wanted := 0.35 + 0.65 * (speed - gear * gear_size) / gear_size
	if speed < 3.0:
		wanted = 0.18 + 0.5 * absf(car.input.throttle)
	_revs = lerpf(_revs, wanted + gear * 0.07, 1.0 - exp(-9.0 * delta))
	_engine.pitch_scale = 0.5 + _revs * 1.1
	_engine.volume_db = lerpf(-17.0, -10.0, absf(car.input.throttle))
	_fade(_skid, -14.0 if car.drifting else SILENT, delta)
	_fade(_turbo, -12.0 if car.turbo.active else SILENT, delta)


func _fade(player: AudioStreamPlayer, wanted: float, delta: float) -> void:
	player.volume_db = lerpf(player.volume_db, wanted, 1.0 - exp(-10.0 * delta))


## Each surface has its own list of clips, so recordings can be added without code.
func _load_impacts() -> void:
	var lists: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(IMPACTS_FILE))
	for surface: String in lists:
		var clips: Array[AudioStream] = []
		for file: String in lists[surface]:
			clips.append(load("res://assets/audio/" + file))
		_impacts[surface] = clips


func _on_hit(strength: float, surface: String) -> void:
	if strength < 4.0 or (_impact.playing and _impact.get_playback_position() < 0.12):
		return
	var power := clampf(strength / 24.0, 0.0, 1.0)
	_play_clip(_impact, surface, lerpf(-15.0, -1.0, power), lerpf(1.12, 0.9, power))
	if power > 0.55 and surface in DEBRIS_SURFACES:
		_play_clip(_debris, "debris", lerpf(-26.0, -15.0, power), 1.0)


func _play_clip(player: AudioStreamPlayer, surface: String, volume: float, pitch: float) -> void:
	var clips: Array[AudioStream] = _impacts[surface]
	var clip: AudioStream = clips.pick_random()
	if clip == _last_clip and clips.size() > 1:
		clip = clips[(clips.find(clip) + 1) % clips.size()]
	_last_clip = clip
	player.stream = clip
	player.volume_db = volume
	player.pitch_scale = pitch * randf_range(0.94, 1.06)
	player.play()


func _add(stream: AudioStreamWAV, looping: bool, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	if looping:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	player.stream = stream
	player.volume_db = volume
	add_child(player)
	if looping:
		player.play()
	return player
