#!/bin/sh
# Rebuilds every model and texture. Takes about an hour on two cores.
cd "$(dirname "$0")/../.." || exit 1
for job in "ember_wheel 512" "barrier 512" "tyre 512" "crate 512" "ramp 1024" "lamp 512" "pallet 256" "bollard 256" "crane 1024" "ground 2048" \
	"container0 1024" "container1 1024" "container2 1024" "container3 1024" "ember_gun 512" "ember_exhaust 512" "ironhorn_exhaust 512" "stinger_exhaust 512" "ironhorn_body 2048" "ironhorn_wheel 512" "ironhorn_gun 512" "stinger_body 2048" "stinger_wheel 512" "stinger_front_wheel 512" "stinger_gun 512" "stinger_tail 512" "talon_body 2048" "talon_wheel 512" "talon_front_wheel 512" "talon_gun 512" "talon_exhaust 512" "ember_body 2048" \
	"buoy 256" "fuel_drum 512" "quay 512" "guard 512" "ramp_big 1024" "ramp_jump 1024" "bridge 1024" "shed_wall 1024" "shed_gate 1024" "shed_roof 1024" "shed_truss 512" "pipes 512" "truck 1024" "tug 512" "ship 1024" "tank 2048" "deck 2048" "gantry 1024" \
	"item_pad 512" "item_homing_missile 512" "item_mine 512" "item_repair_kit 512" "item_turbo_cell 512" "item_heavy_rocket 512"; do
	set -- $job
	python3 -W ignore tools/blender/bake.py "$1" "$2" 2>&1 | grep -E "triangles|Error" || echo "$1 done"
done
python3 -W ignore tools/blender/skyline.py 4096 48 2>&1 | grep Error
echo "All assets are ready"
