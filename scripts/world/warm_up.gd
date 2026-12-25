class_name WarmUp
extends Node3D
## Draws every effect once behind the loading screen. The browser prepares a shader when it is
## first seen, and that must not happen in the middle of a fight.

signal finished

const FRAMES := 9
const HIGH_FROM := 4  ## High graphics need their own shaders, so they are shown once too.

var _effects: Effects
var _frame: int = 0
var _swirl := BrassSwirl.new()
var _flame := TurboFlame.new(Vector3.ZERO, Vector3.BACK, 0.1)
var _level := Graphics.level


func _init(effects: Effects) -> void:
	_effects = effects
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_effects.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_swirl)
	add_child(_flame)
	_flame.burning = true


func _process(_delta: float) -> void:
	_frame += 1
	var camera := get_viewport().get_camera_3d()
	var spot := camera.global_position - camera.global_transform.basis.z * 6.0
	_swirl.global_position = spot + Vector3.DOWN * 2.0
	_flame.global_position = spot
	if _frame == HIGH_FROM:
		Graphics.apply("high")
	if _frame == 1:
		for kind: int in Effects.Kind.values():
			_effects.add(kind, spot, Vector3.UP * 0.1, 0.05, Vector2(0.2, 0.2), Color.WHITE)
	if _frame > FRAMES:
		Graphics.apply(_level)
		_effects.process_mode = Node.PROCESS_MODE_INHERIT
		_swirl.queue_free()
		queue_free()
		finished.emit()
