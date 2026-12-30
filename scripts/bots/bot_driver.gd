class_name BotDriver
extends Driver
## A bot with its own character. It gives the same commands as a player and has the same limits.
## Senses -> memory -> brain -> moves, marks, aim, tricks and skills. The driving itself is done by Pilot.

signal spoke(text: String, kind: String)

const STYLES := {"ram": "Ramming", "backstab": "Sneaking up on", "snipe": "Sniping at", "circle": "Fighting"}

var id: String
var info: Dictionary
var level: Dictionary
var field: ItemField  ## Where the pads are. What lies on them it has to see.
var senses: BotSenses
var memory: BotMemory
var brain: BotBrain
var aim: BotAim
var marks: BotMarks
var moves: BotMoves
var tricks: BotTricks
var skills: BotSkills
var dodge: BotDodge
var pilot: Pilot

var _car: Car
var _think_wait: float
var _quiet: float = 0.0  ## Seconds until it may speak again.
var _cried: bool = false


func _init(bot_id: String, difficulty: String, items: ItemField, routes: RouteMap) -> void:
	id = bot_id
	info = Bots.info(id)
	level = Bots.levels()[difficulty]
	pilot = Pilot.new(level.get("driving", {}))
	_think_wait = randf() * Bots.rule("think_interval")
	field = items
	pilot.routes = routes


func drive(car: Car, input: DriverInput, delta: float) -> void:
	if car != _car:
		_take_seat(car)
	_quiet -= delta
	memory.update(delta)
	if senses.update(delta, field):
		pilot.eyes.dangers = senses.mines
	_think_wait -= delta
	if _think_wait <= 0.0:
		_think_wait += Bots.rule("think_interval")
		brain.think(field)
		dodge.look_around()
		_greet()
	moves.drive(input, delta)
	if not moves.is_jumping():
		dodge.update(input, delta)
		pilot.keep_off_dangers(car, input)
	# It drives after one car, but the gun takes whoever is in front of it.
	var mark := marks.pick(delta)
	if mark == null and brain.action != BotBrain.Action.FLEE:
		mark = brain.target
	aim.update(input, mark, delta)
	var seen := mark if mark != null and mark.age < 0.4 and aim.is_ready() else null
	tricks.update(input, seen, delta)
	skills.update(input, seen, delta)


func say(kind: String, chance := 1.0) -> void:
	if _quiet > 0.0 or randf() > chance:
		return
	if not info["lines"].has(kind):
		return
	_quiet = Bots.rule("line_gap")
	spoke.emit((info["lines"][kind] as Array).pick_random(), kind)


## The match is decided, so nothing else matters.
func say_now(kind: String) -> void:
	_quiet = 0.0
	say(kind)


## What it is up to, for people who watch.
func intent() -> String:
	if brain == null:
		return "Getting ready"
	var name := brain.target.car.title if brain.target and is_instance_valid(brain.target.car) else ""
	match brain.action:
		BotBrain.Action.FIGHT:
			if brain.target and brain.target.age >= BotFight.LOST:
				return "%s %s" % ["Waiting for" if info["style"] == "snipe" else "Hunting", name]
			return "%s %s" % [STYLES[info["style"]], name]
		BotBrain.Action.ITEM: return "Stealing an item" if brain.is_stealing else "Going for an item"
		BotBrain.Action.REPAIR: return "Looking for repairs"
		BotBrain.Action.FLEE: return "Running from %s" % name
		BotBrain.Action.TRAP: return "Setting a trap"
	return "Searching the map"


## The car came back after it was destroyed.
func start_over() -> void:
	senses.forget_everything()
	moves.reset()
	tricks.reset()
	skills.reset()
	brain.reset()
	_cried = false


func _take_seat(car: Car) -> void:
	_car = car
	senses = BotSenses.new(car, float(level["mine_memory"]) * float(info["mine_care"]))
	memory = BotMemory.new(info)
	brain = BotBrain.new(car, info, level, senses, memory, pilot.routes)
	aim = BotAim.new(car, info, level)
	marks = BotMarks.new(car, senses, aim.reach, info["threat_range"])
	moves = BotMoves.new(car, info, level, brain, pilot, senses, field)
	tricks = BotTricks.new(car, brain, aim, senses, field)
	skills = BotSkills.new(car, level, pilot, senses, memory)
	dodge = BotDodge.new(car, level, senses, pilot, aim.reaction)
	memory.angered.connect(func(_at: Car) -> void: say("grudge"))
	car.health.damaged.connect(_on_damaged)
	if field:
		field.taken.connect(_on_taken)


func _on_damaged(amount: float, attacker: Car) -> void:
	if attacker == null or attacker == _car:
		return
	memory.on_hurt(attacker, amount)
	senses.feel(attacker)
	if not _cried and _car.health.ratio() < 0.35 and _car.health.alive:
		_cried = true
		say("low_hp")


## Someone else took the item this bot was driving to, and it saw that.
func _on_taken(place: ItemField.Place, thief: Car, _kind: String) -> void:
	if thief == _car and place == brain.place and brain.is_stealing:
		say("steal", 0.7)
	if thief == _car or brain.action != BotBrain.Action.ITEM or place != brain.place or not is_instance_valid(_car):
		return
	if senses.known.has(thief) and (senses.known[thief] as BotSenses.Sighting).age < 1.0:
		memory.on_robbed(thief)


func on_kill(victim: Car) -> void:
	memory.settle(victim)
	say("kill")


## A short remark when a rival shows up.
func _greet() -> void:
	var target := brain.target
	if target and target.age < 0.3 and target.seen_for > 0.0 and target.seen_for < 0.5 and _car.global_position.distance_to(target.place) < 45.0:
		say("grudge" if memory.grudge_against(target.car) else "rival", 0.35)
