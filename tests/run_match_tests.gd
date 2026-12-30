extends TestBase
## Whole matches: the setup, the rules of every mode, watching, and the result.
## Usage: godot --headless --path . --fixed-fps 60 res://tests/run_match_tests.tscn

const SUITES := [
	preload("res://tests/suites/match_rule_tests.gd"),
	preload("res://tests/suites/match_tests.gd"),
]


func _ready() -> void:
	run_suites.call_deferred("res://data/maps/test_arena.json", SUITES, 20261227, true)
