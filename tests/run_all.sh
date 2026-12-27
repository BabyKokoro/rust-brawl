#!/bin/sh
# Runs every automated test. It also fails when a script breaks while the tests go on.
# Usage: tests/run_all.sh [path to godot]
cd "$(dirname "$0")/.." || exit 1
godot=${1:-godot}
log=$(mktemp)
result=0
for scene in run_tests run_docks_tests run_match_tests; do
	"$godot" --headless --path . --fixed-fps 60 "res://tests/$scene.tscn" > "$log" 2>&1 || result=1
	cat "$log"
	if grep -q "SCRIPT ERROR" "$log"; then
		echo "A script broke during $scene, see SCRIPT ERROR above."
		result=1
	fi
done
exit $result
