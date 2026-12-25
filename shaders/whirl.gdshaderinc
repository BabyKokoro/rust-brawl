// The way of one cartridge in the whirlwind. Shared by the cartridge and the trail behind it.
// seed: x = starting angle, y = starting height, z = distance, w = random number. All 0 to 1.

uniform float age = 0.0;
uniform float stopped_at = 1000.0;

const float TOP = 3.3;
const float FALL = 13.0;

float climb(vec4 seed, float time) {
	return fract(seed.y + time * (0.30 + 0.22 * seed.w));
}

float turning(vec4 seed) {
	return 8.2 + 2.6 * seed.w;
}

vec3 spin_place(vec4 seed, float time) {
	float height = 0.18 + climb(seed, time) * TOP;
	float far = 1.80 + height * 0.42 + (seed.z - 0.5) * 0.75;
	far *= mix(0.45, 1.0, smoothstep(0.0, 0.45, time));
	float angle = seed.x * 6.2832 - turning(seed) * time;
	return vec3(cos(angle) * far, height, sin(angle) * far);
}

// When the storm ends, everything flies on, falls and slides to a stop.
vec3 whirl_place(vec4 seed, float time) {
	if (time <= stopped_at) {
		return spin_place(seed, max(time, 0.0));
	}
	vec3 from = spin_place(seed, stopped_at);
	vec3 speed = (from - spin_place(seed, stopped_at - 0.02)) / 0.02;
	speed = clamp(speed, vec3(-22.0), vec3(22.0)) * 0.42;
	speed.y = 1.5 + 2.0 * seed.w;
	float passed = time - stopped_at;
	float landing = (speed.y + sqrt(speed.y * speed.y + 2.0 * FALL * from.y)) / FALL;
	float flying = min(passed, landing);
	float sliding = max(passed - landing, 0.0);
	vec3 place = from + vec3(speed.x, 0.0, speed.z) * (flying + (1.0 - exp(-4.0 * sliding)) * 0.12);
	place.y = max(from.y + speed.y * flying - 0.5 * FALL * flying * flying, 0.05);
	return place;
}

float whirl_size(vec4 seed, float time) {
	float up = climb(seed, min(time, stopped_at));
	float shown = smoothstep(0.0, 0.07, up) * (1.0 - smoothstep(0.93, 1.0, up)) * smoothstep(0.0, 0.25, time);
	return shown * (1.0 - smoothstep(1.3, 1.7, time - stopped_at));
}
