class_name Boats
extends Node3D
## Ships and tugs that sail around the map at a distance. They are only scenery: no car can reach them.

const ROLL := 0.014
const BOB := 0.16

var _boats: Array[Dictionary] = []
var _time: float = 0.0


## Every boat is [model, metres from the middle, degrees where it starts, km/h]. A minus turns the way around.
func _init(boats: Array, sea_level: float) -> void:
	position.y = sea_level
	for boat: Array in boats:
		var kind: String = boat[0]
		var node := ModelTools.build(load("res://assets/models/%s.glb" % kind), load("res://assets/textures/%s.png" % kind), null, false)
		add_child(node)
		_boats.append({"node": node, "radius": float(boat[1]), "angle": deg_to_rad(boat[2]), "speed": float(boat[3]) / 3.6})
	_process(0.0)


func _process(delta: float) -> void:
	_time += delta
	for i in _boats.size():
		var boat := _boats[i]
		var radius: float = boat["radius"]
		var speed: float = boat["speed"]
		var angle: float = boat["angle"] + _time * speed / radius
		var node: Node3D = boat["node"]
		node.position = Vector3(cos(angle), 0.0, sin(angle)) * radius + Vector3.UP * BOB * sin(_time * 0.8 + i * 1.7)
		# The bow of the models looks along +X.
		node.basis = Basis(Vector3.UP, -angle - PI * 0.5 * signf(speed)) * Basis(Vector3.RIGHT, ROLL * sin(_time * 0.6 + i * 2.0))
