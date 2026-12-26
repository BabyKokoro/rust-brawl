shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Every spark, flame, puff and ring of the game, drawn in one call and moved right here.
// The transform of an instance is not a transform. scripts/world/effects.gd packs it like this:
//   column 0: velocity   column 1: first size, last size, time of birth
//   column 2: life, drag, gravity   column 3: place of birth
// INSTANCE_CUSTOM: x = kind, z = random number, w = stretch. COLOR: tint, with the strength in alpha.

uniform float now = 0.0;
const float GRAVITY = 16.0;

varying flat vec4 info;
varying flat vec4 tint;
varying vec2 at;

void vertex() {
	vec3 velocity = MODEL_MATRIX[0].xyz;
	vec3 sizes = MODEL_MATRIX[1].xyz;
	vec3 rules = MODEL_MATRIX[2].xyz;
	float time = now - sizes.z;
	float part = rules.x > 0.0 ? time / rules.x : 2.0;
	info = vec4(INSTANCE_CUSTOM.x, clamp(part, 0.0, 1.0), INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.w);
	tint = COLOR;
	at = UV * 2.0 - 1.0;
	if (part >= 1.0 || part < 0.0) {
		POSITION = vec4(0.0, 0.0, -2.0, 1.0);
	} else {
		float slowed = exp(-rules.y * time);
		float travel = rules.y > 0.001 ? (1.0 - slowed) / rules.y : time;
		vec3 place = MODEL_MATRIX[3].xyz + velocity * travel;
		place.y -= 0.5 * GRAVITY * rules.z * time * time;
		// Things stop at the ground, except those that start below it, over the water.
		if (MODEL_MATRIX[3].y > -0.1) {
			place.y = max(place.y, 0.04);
		}
		float size = mix(sizes.x, sizes.y, 1.0 - (1.0 - part) * (1.0 - part));
		if (info.x < 3.5 || info.x > 6.5) {
			vec3 center = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
			vec2 up = vec2(sin(info.z * 6.283), cos(info.z * 6.283));
			if (info.x < 0.5) {
				vec3 moving = velocity * slowed - vec3(0.0, GRAVITY * rules.z * time, 0.0);
				vec2 along = (VIEW_MATRIX * vec4(normalize(moving + vec3(0.0, 0.0001, 0.0)), 0.0)).xy;
				// Things that fly towards the camera look shorter.
				info.w *= clamp(length(along), 0.15, 1.0);
				up = length(along) > 0.0001 ? normalize(along) : vec2(0.0, 1.0);
			}
			float thin = 1.0;
			if (info.x > 6.5) {
				// A chip tumbles through the air.
				float turn = info.z * 6.283 + time * (9.0 + info.z * 12.0);
				up = vec2(sin(turn), cos(turn));
				thin = 0.35 + 0.65 * abs(cos(time * 17.0 + info.z * 9.0));
			}
			vec2 right = vec2(up.y, -up.x) * thin;
			center.xy += (right * at.x + up * at.y * info.w) * size;
			POSITION = PROJECTION_MATRIX * vec4(center, 1.0);
		} else {
			vec3 side = vec3(1.0, 0.0, 0.0);
			vec3 other = vec3(0.0, 0.0, 1.0);
			if (info.x > 5.5) {
				// A hoop stands across its direction of travel.
				vec3 ahead = normalize(velocity + vec3(0.0, 0.0, 0.0001));
				side = normalize(cross(ahead, vec3(0.0, 1.0, 0.001)));
				other = cross(side, ahead);
			}
			POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place + (side * at.x + other * at.y) * size, 1.0);
		}
	}
}

float bumps(float angle, float seed) {
	return sin(angle * 5.0 + seed * 40.0) * 0.07 + sin(angle * 9.0 - seed * 70.0) * 0.045 + sin(angle * 3.0 + seed * 17.0) * 0.06;
}

void fragment() {
	float r = length(at);
	float angle = atan(at.y, at.x);
	float age = info.y;
	vec3 color = tint.rgb;
	float cover = 0.0;
	float glow = 0.0;
	if (info.x > 6.5) {
		// A solid piece with a dark edge and one lit side.
		float shape = max(max(at.x + at.y * 0.35 * info.z, -at.x * 0.9 + at.y * 0.4), max(-at.y, at.y * 0.8 + at.x * (info.z - 0.5)));
		cover = step(shape, 0.92) * (1.0 - smoothstep(0.85, 1.0, age));
		color = shape > 0.62 ? color * 0.12 : color * (at.x + at.y > 0.0 ? 1.15 : 0.62);
	} else if (info.x < 0.5) {
		// Spark or tracer: a thin line with a white core.
		float side = abs(at.x);
		float ends = 1.0 - smoothstep(0.7, 1.0, abs(at.y));
		cover = (1.0 - smoothstep(0.35, 1.0, side)) * ends;
		color = mix(color, vec3(1.0, 0.97, 0.85), 1.0 - smoothstep(0.0, 0.5, side));
		glow = 1.0;
	} else if (info.x < 1.5) {
		// Fire: flat bands with a dark edge that burns out from the middle.
		float edge = 0.86 + bumps(angle, info.z);
		float inside = r / edge;
		float hole = smoothstep(0.45, 1.0, age) * 1.05;
		cover = step(inside, 1.0) * step(hole, inside + bumps(angle * 2.0, info.z + 0.3) * 1.5);
		vec3 hot = mix(vec3(1.0, 0.93, 0.55), vec3(1.0, 0.55, 0.12), smoothstep(0.0, 0.5, age));
		vec3 warm = mix(vec3(1.0, 0.50, 0.08), vec3(0.62, 0.10, 0.16), smoothstep(0.1, 0.8, age));
		vec3 rim = mix(vec3(0.85, 0.16, 0.08), vec3(0.17, 0.07, 0.22), smoothstep(0.1, 0.7, age));
		float core = mix(0.66, 0.15, smoothstep(0.0, 0.7, age));
		color = inside < core ? hot : (inside < 0.84 ? warm : rim);
	} else if (info.x < 2.5) {
		// Smoke puff with a lighter top.
		float edge = 0.86 + bumps(angle, info.z);
		float inside = r / edge;
		cover = step(inside, 1.0) * (1.0 - smoothstep(0.35, 1.0, age));
		color *= inside > 0.86 ? 0.45 : (inside > 0.5 ? 0.8 : 1.0);
	} else if (info.x < 3.5) {
		// Star flash.
		float spikes = 0.34 + 0.56 * pow(abs(cos(angle * 4.0)), 18.0) * (0.75 + 0.25 * sin(angle * 3.0 + info.z * 30.0));
		cover = 1.0 - smoothstep(spikes * 0.75, spikes, r);
		color = mix(vec3(1.0, 0.98, 0.86), color, smoothstep(0.0, 0.6, r / spikes));
		cover *= 1.0 - smoothstep(0.5, 1.0, age);
		glow = 0.7;
	} else if (info.x < 4.5 || info.x > 5.5) {
		// Shock ring on the ground, or a hoop in the air.
		float width = mix(0.30, 0.05, age);
		cover = smoothstep(1.0 - width, 1.0 - width * 0.6, r) * (1.0 - smoothstep(0.96, 1.0, r)) * (1.0 - age);
		glow = 0.6;
	} else {
		// Scorch mark on the ground.
		cover = (1.0 - smoothstep(0.35, 0.95 + bumps(angle, info.z), r)) * (1.0 - smoothstep(0.75, 1.0, age));
	}
	cover *= tint.a;
	if (cover < 0.01) {
		discard;
	}
	// Premultiplied by hand: glowing things add light, the rest covers what is behind.
	ALBEDO = color * cover;
	ALPHA = cover * (1.0 - glow);
}
