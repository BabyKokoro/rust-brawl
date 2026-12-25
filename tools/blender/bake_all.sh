#!/bin/sh
# Rebuilds every model and texture. Takes about half an hour on two cores.
cd "$(dirname "$0")/../.." || exit 1
for job in "ember_wheel 512" "barrier 512" "barrel 512" "tyre 512" "crate 512" "ramp 1024" "lamp 512" "pallet 256" "bollard 256" "crane 1024" "ground 2048" \
	"container0 1024" "container1 1024" "container2 1024" "container3 1024" "ember_gun 256" "ember_exhaust 512" "ironhorn_exhaust 512" "stinger_exhaust 512" "ironhorn_body 2048" "ironhorn_wheel 512" "ironhorn_gun 256" "stinger_body 2048" "stinger_wheel 512" "stinger_front_wheel 512" "stinger_gun 256" "stinger_tail 512" "ember_body 2048"; do
	set -- $job
	python3 -W ignore tools/blender/bake.py "$1" "$2" 2>&1 | grep -E "triangles|Error" || echo "$1 done"
done
python3 -W ignore tools/blender/skyline.py 4096 48 2>&1 | grep Error
echo "All assets are ready"
