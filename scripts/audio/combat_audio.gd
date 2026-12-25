class_name CombatAudio
extends Node
## Shots, bullet hits and explosions of every car. Far away sounds are quieter.

const LISTS_FILE := "res://data/combat_sounds.json"
const VOICES := 14

var _voices: Array[AudioStreamPlayer] = []
var _next: int = 0
var _clips: Dictionary = {}
var _rules: Dictionary = {}
var _last_time: Dictionary = {}


func _ready() -> void:
	var lists: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LISTS_FILE))
	for name: String in lists:
		var clips: Array[AudioStream] = []
		for file: String in lists[name]["files"]:
			var clip: AudioStream = load("res://assets/audio/" + file)
			# Prepare the sound now, so the first shot or explosion does not stutter in the browser.
			if clip.can_be_sampled() and not AudioServer.is_stream_registered_as_sample(clip):
				AudioServer.register_stream_as_sample(clip)
			clips.append(clip)
		_clips[name] = clips
		_rules[name] = lists[name]
		_last_time[name] = 0
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)


## Many cars can fire at once, so the same sound never starts twice within its gap.
func play(name: String, at := Vector3.INF) -> void:
	var rules: Dictionary = _rules[name]
	var now := Time.get_ticks_msec()
	if now - _last_time[name] < rules["gap"] * 1000.0:
		return
	var volume: float = rules["volume"]
	var camera := get_viewport().get_camera_3d()
	if at != Vector3.INF and camera:
		var distance := camera.global_position.distance_to(at)
		if distance > rules["range"]:
			return
		volume -= 26.0 * pow(distance / rules["range"], 0.8)
	_last_time[name] = now
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = (_clips[name] as Array).pick_random()
	voice.volume_db = volume
	voice.pitch_scale = randf_range(0.94, 1.07)
	voice.play()
