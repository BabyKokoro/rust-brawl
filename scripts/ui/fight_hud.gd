class_name FightHud
extends Node
## Everything on the screen during a fight: the HUD of the own car, the one of the match, and the eyes of
## somebody who only watches.

signal turned_to(car: Car)  ## The person who watches chose another car.

var own: Hud  ## Null while watching.
var shared: MatchHud
var spectator: Spectator  ## Null while driving.

var _session: Session
var _camera: ChaseCamera
var _arena: Arena


func _init(session: Session, camera: ChaseCamera, arena: Arena) -> void:
	_session = session
	_camera = camera
	_arena = arena


func begin() -> void:
	shared = MatchHud.new(_session, _arena)
	add_child(shared)


func drive(car: Car, crosshair: Crosshair) -> void:
	own = Hud.new(car, _session, crosshair)
	add_child(own)


## The bot drives, or the only life is over. From here on the person looks around.
func watch(car: Car) -> void:
	if own:
		own.queue_free()
		own = null
	spectator = Spectator.new(_session, _camera, _arena.half_size)
	spectator.turned_to.connect(func(next: Car) -> void:
		turned_to.emit(next)
		shared.car = next)
	add_child(spectator)
	spectator.watch(car)
	shared.watch_with(spectator)


func is_watching() -> bool:
	return spectator != null


func show_all(on: bool) -> void:
	for hud: CanvasLayer in [own, shared]:
		if hud:
			hud.visible = on


func clear() -> void:
	for node: Node in [own, shared, spectator]:
		if node:
			node.process_mode = Node.PROCESS_MODE_DISABLED  # It must not look at the next match in its last frame.
			node.queue_free()
	if spectator:
		_camera.flight = null
	own = null
	shared = null
	spectator = null
