class_name CombatAudio
extends Node
## Shots, bullet hits and explosions of every car. Far away sounds are quieter.

const LISTS_FILE := "res://data/combat_sounds.json"
const VOICES := 14
const SILENT_AT := 90.0

var _voices: Array[AudioStreamPlayer] = []
var _next: int = 0
var _clips: Dictionary = {}
var _volume: Dictionary = {}


func _ready() -> void:
	var lists: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LISTS_FILE))
	for name: String in lists:
		var clips: Array[AudioStream] = []
		for file: String in lists[name]["files"]:
			clips.append(load("res://assets/audio/" + file))
		_clips[name] = clips
		_volume[name] = lists[name]["volume"]
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)


func play(name: String, at := Vector3.INF) -> void:
	var volume: float = _volume[name]
	var camera := get_viewport().get_camera_3d()
	if at != Vector3.INF and camera:
		var distance := camera.global_position.distance_to(at)
		if distance > SILENT_AT:
			return
		volume -= 28.0 * pow(distance / SILENT_AT, 0.7)
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = (_clips[name] as Array).pick_random()
	voice.volume_db = volume
	voice.pitch_scale = randf_range(0.94, 1.07)
	voice.play()
