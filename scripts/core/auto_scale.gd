class_name AutoScale
extends RefCounted
## Draws the 3D picture a little smaller while the game is too slow, and sharper again when there is room.
## When a smaller picture does not help, the slow part is somewhere else, so it goes back to the sharp one.
## Every change makes the browser build its picture buffers again, which costs a moment. So it goes to
## the right size at once instead of step by step, and it starts with the size that was right last time.

var rules: Dictionary = {}
var scale: float = 1.0
var known: float = 1.0  ## The scale that was right the last time.

var _full: float = 1.0
var _lowest: float = 1.0
var _started: int = 0  ## Microseconds
var _settled: bool = false
var _frames: int = 0
var _is_fresh: bool = true  ## The first look after a menu. It skips the first frames, which are always slow.
var _wait: float = 0.0  ## Seconds until it tries something new again.
var _rate_before: float = 0.0  ## Set after a step down, to see whether it helped.
var _steps_down: int = 0
var _patience: float = 1.0  ## Grows every time a sharper picture turned out to be too much.
var _was_raised: bool = false
var _rest: float = 0.0  ## Seconds of smooth play before it dares a sharper picture.


func start(full: float, lowest: float) -> void:
	_full = full
	_lowest = lowest
	reset()


func reset() -> void:
	scale = clampf(known, _lowest, _full)
	_wait = 0.0
	_rate_before = 0.0
	_steps_down = 0
	_patience = 1.0
	_was_raised = false
	pause()


## For a fair comparison every measurement has the same sharpness.
func show_full() -> void:
	reset()
	scale = _full


func pause() -> void:
	_frames = 0
	_is_fresh = true


## Counts a frame. Returns true when the scale has changed.
func watch(now: int, wanted: int) -> bool:
	if _lowest >= _full:
		return false
	if _frames == 0:
		_started = now
		_settled = not _is_fresh
	_frames += 1
	var seconds := (now - _started) / 1_000_000.0
	if not _settled:
		if seconds > float(rules["settle_time"]):
			_settled = true
			_started = now
			_frames = 1
		return false
	if seconds < float(rules["first_look" if _is_fresh else "look_time"]):
		return false
	var rate := (_frames - 1) / seconds
	_frames = 0
	_is_fresh = false
	_wait -= seconds
	if not _judge(rate, wanted):
		return false
	known = scale
	return true


func _judge(rate: float, wanted: int) -> bool:
	var before := scale
	if _rate_before > 0.0 and _steps_down >= 2:
		var helped := rate > _rate_before * (1.0 + float(rules["worth_it"]))
		_rate_before = 0.0
		_steps_down = 0
		if not helped:
			scale = _full
			_wait = float(rules["try_again"]) * 2.0
			return scale != before
	if _wait > 0.0:
		return false
	if rate < wanted * float(rules["too_slow"]) and scale > _lowest + 0.001:
		if _rate_before == 0.0:
			_rate_before = rate
		if _was_raised:
			_patience = minf(_patience * 2.0, 8.0)
		_was_raised = false
		_wait = 0.0
		scale = maxf(scale - _steps_needed(rate, wanted) * float(rules["step"]), _lowest)
		_steps_down += roundi((before - scale) / float(rules["step"]))
	elif rate > wanted * float(rules["smooth"]) and scale < _full - 0.001:
		if not _was_raised and _rest < float(rules["try_again"]) * _patience:
			_rest += float(rules["look_time"])
			return false
		_rest = 0.0
		_was_raised = true
		scale = minf(scale + float(rules["step"]), _full)
		_rate_before = 0.0
		_steps_down = 0
	return scale != before


## The work of the graphics card grows with the square of the scale.
func _steps_needed(rate: float, wanted: int) -> int:
	var goal := scale * sqrt(rate / (wanted * float(rules["smooth"])))
	return maxi(ceili((scale - goal) / float(rules["step"]) - 0.01), 1)
