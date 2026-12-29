class_name DriverInput
extends RefCounted
## The commands a driver gives to a car. Players and bots both produce this,
## so a car never knows who is driving it.

var throttle: float = 0.0  ## -1 is full reverse or brake, 1 is full gas.
var steer: float = 0.0  ## -1 is left, 1 is right.
var drift: bool = false  ## The handbrake. It always wins over the gas.
var brake: bool = false  ## Stop and stay, without going into reverse.
var turbo: bool = false
var unstick: bool = false  ## Held to free a stuck car.
var fire: bool = false
var ability: bool = false
var fire_slot: bool = false  ## The chosen item.
var next_item: bool = false  ## Changes to the other item. True for one step only.
var aim_point := Vector3.ZERO  ## Where the driver wants to shoot, in the world.
var skill_point := Vector3.ZERO  ## Where an aimed special move should land.
var skill_car: Car = null  ## The car under the crosshair, if there is one.
var has_skill_point: bool = false
var is_aiming_skill: bool = false  ## The button is held, so the driver sees where the move would land.
var aiming: bool = false  ## Without this the gun points straight ahead.


func clear() -> void:
	throttle = 0.0
	steer = 0.0
	drift = false
	brake = false
	turbo = false
	unstick = false
	fire = false
	ability = false
	fire_slot = false
	next_item = false
	aiming = false
	has_skill_point = false
	is_aiming_skill = false
	skill_car = null
