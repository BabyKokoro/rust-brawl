extends TestBase
## Sunset Docks and the items.
## Usage: godot --headless --path . --fixed-fps 60 res://tests/run_docks_tests.tscn

const SUITES := [
	preload("res://tests/suites/docks_tests.gd"),
	preload("res://tests/suites/impact_tests.gd"),
	preload("res://tests/suites/item_tests.gd"),
	preload("res://tests/suites/fighter_tests.gd"),
	preload("res://tests/suites/bot_choice_tests.gd"),
	preload("res://tests/suites/bot_item_tests.gd"),
	preload("res://tests/suites/bot_fight_tests.gd"),
	preload("res://tests/suites/docks_game_tests.gd"),
]


func _ready() -> void:
	run_suites.call_deferred("res://data/maps/sunset_docks.json", SUITES, 20261226, true)
