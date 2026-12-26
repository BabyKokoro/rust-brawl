extends TestBase
## Everything that does not need Sunset Docks, on the map Training.
## Usage: godot --headless --path . --fixed-fps 60 res://tests/run_tests.tscn

const SUITES := [
	preload("res://tests/suites/data_tests.gd"),
	preload("res://tests/suites/driving_tests.gd"),
	preload("res://tests/suites/combat_tests.gd"),
	preload("res://tests/suites/ability_tests.gd"),
	preload("res://tests/suites/talon_tests.gd"),
	preload("res://tests/suites/bot_tests.gd"),
	preload("res://tests/suites/game_tests.gd"),
]


func _ready() -> void:
	run_suites.call_deferred("res://data/maps/test_arena.json", SUITES, 20261225)
