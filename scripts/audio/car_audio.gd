class_name CarAudio
extends Node
## Engine, tyre, turbo and impact sounds of the followed car.

const ENGINE := preload("res://assets/audio/engine_loop.wav")
const SKID := preload("res://assets/audio/skid_loop.wav")
const TURBO := preload("res://assets/audio/turbo_loop.wav")
const IMPACT := preload("res://assets/audio/impact.wav")
const SILENT := -60.0

var car: Car
var _engine: AudioStreamPlayer
var _skid: AudioStreamPlayer
var _turbo: AudioStreamPlayer
var _impact: AudioStreamPlayer
var _revs: float = 0.0


func _init(owner_car: Car) -> void:
	car = owner_car


func _ready() -> void:
	_engine = _add(ENGINE, true, -13.0)
	_skid = _add(SKID, true, SILENT)
	_turbo = _add(TURBO, true, SILENT)
	_impact = _add(IMPACT, false, -4.0)
	car.hit.connect(_on_hit)


func _process(delta: float) -> void:
	var speed := absf(car.speed_kmh())
	# Five gears: the revs climb inside each gear, then drop.
	var gear_size := car.data.top_speed / 5.0
	var gear := floorf(speed / gear_size)
	var wanted := 0.35 + 0.65 * (speed - gear * gear_size) / gear_size
	if speed < 3.0:
		wanted = 0.18 + 0.5 * absf(car.input.throttle)
	_revs = lerpf(_revs, wanted + gear * 0.07, 1.0 - exp(-9.0 * delta))
	_engine.pitch_scale = 0.65 + _revs * 1.15
	_engine.volume_db = lerpf(-17.0, -10.0, absf(car.input.throttle))
	_fade(_skid, -14.0 if car.drifting else SILENT, delta)
	_fade(_turbo, -12.0 if car.turbo.active else SILENT, delta)


func _fade(player: AudioStreamPlayer, wanted: float, delta: float) -> void:
	player.volume_db = lerpf(player.volume_db, wanted, 1.0 - exp(-10.0 * delta))


func _on_hit(strength: float) -> void:
	if strength < 4.0 or _impact.playing:
		return
	_impact.volume_db = lerpf(-16.0, -2.0, clampf(strength / 22.0, 0.0, 1.0))
	_impact.pitch_scale = randf_range(0.88, 1.12)
	_impact.play()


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
