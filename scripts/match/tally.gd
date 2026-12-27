class_name Tally
extends RefCounted
## The numbers of one match. Counts kills, deaths, assists and damage, and knows the order of the cars. It works for every mode.

class Line:
	var car: Car
	var kills: int = 0
	var deaths: int = 0
	var assists: int = 0
	var damage: float = 0.0
	var time: float = 0.0  ## The match time of its last wreck.
	var is_out: bool = false
	var hurt_by: Dictionary = {}  ## Car to the damage it dealt to this one.
	var last_hits: Dictionary = {}  ## Car to the match time of its last hit.

var time: float = 0.0
var respawns: bool = true

var _lines: Dictionary = {}  ## Car to Line.
var _assist_time: float = MatchSetup.rule("assist_time")


func add(car: Car) -> void:
	var line := Line.new()
	line.car = car
	_lines[car] = line


func has(car: Car) -> bool:
	return _lines.has(car)


func of(car: Car) -> Line:
	return _lines[car]


func lines() -> Array:
	return _lines.values()


func hurt(victim: Car, amount: float, attacker: Car) -> void:
	if attacker == null or attacker == victim or not has(attacker) or not has(victim):
		return
	of(attacker).damage += amount
	var line := of(victim)
	line.hurt_by[attacker] = line.hurt_by.get(attacker, 0.0) + amount
	line.last_hits[attacker] = time


func wreck(victim: Car, attacker: Car) -> void:
	var line := of(victim)
	line.deaths += 1
	line.time = time
	if not respawns:
		line.is_out = true
	var killer := attacker if attacker and attacker != victim and has(attacker) else null
	if killer:
		of(killer).kills += 1
	for helper: Car in line.last_hits:
		if helper != killer and has(helper) and time - float(line.last_hits[helper]) <= _assist_time:
			of(helper).assists += 1
	line.last_hits.clear()


func alive() -> Array:
	return lines().filter(func(line: Line) -> bool: return not line.is_out)


## The best car first.
func ranking() -> Array:
	var order := lines()
	order.sort_custom(func(a: Line, b: Line) -> bool: return _compare(a, b) > 0)
	return order


## The place of a car, starting at 1. Equal cars share a place.
func place_of(car: Car) -> int:
	var better := 0
	for line: Line in lines():
		better += int(_compare(line, of(car)) > 0)
	return better + 1


## The first car, or null when it is a draw.
func winner() -> Car:
	var order := ranking()
	if order.size() > 1 and _compare(order[0], order[1]) == 0:
		return null
	return (order[0] as Line).car


## The car that hurt this one the most, or null.
func rival_of(car: Car) -> Car:
	var worst: Car = null
	for attacker: Car in of(car).hurt_by:
		if worst == null or of(car).hurt_by[attacker] > of(car).hurt_by[worst]:
			worst = attacker
	return worst


## Above 0 when the first one is better, and 0 when they are equal.
func _compare(a: Line, b: Line) -> int:
	if respawns:
		return signi(a.kills - b.kills) if a.kills != b.kills else signi(b.deaths - a.deaths)
	if a.is_out != b.is_out:
		return -1 if a.is_out else 1
	if a.is_out:
		return 0 if is_equal_approx(a.time, b.time) else (1 if a.time > b.time else -1)
	var gap := a.car.health.ratio() - b.car.health.ratio()
	return 0 if absf(gap) < 0.005 else (1 if gap > 0.0 else -1)
