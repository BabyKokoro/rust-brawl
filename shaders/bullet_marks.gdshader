shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Marks that bullets leave on walls and floors, all in one draw call.
// INSTANCE_CUSTOM: x = kind (0 hole in metal, 1 crater in concrete, 2 burn), y = random number,
// z = time of birth, w = life. COLOR: glow of a fresh mark.

uniform float now = 0.0;

varying flat vec4 info;
varying flat vec3 heat;
varying vec2 at;

void vertex() {
	info = INSTANCE_CUSTOM;
	heat = COLOR.rgb;
	at = UV * 2.0 - 1.0;
	// A tiny step towards the camera, so the mark never flickers with the wall.
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z += 0.0004 * POSITION.w;
}

float ragged(float angle, float seed, float depth) {
	return 1.0 + (sin(angle * 5.0 + seed * 40.0) * 0.5 + sin(angle * 8.0 - seed * 70.0) * 0.3 + sin(angle * 13.0 + seed * 23.0) * 0.2) * depth;
}

void fragment() {
	float age = now - info.z;
	float r = length(at);
	float angle = atan(at.y, at.x);
	float fade = 1.0 - smoothstep(info.w * 0.8, info.w, age);
	float fresh = exp(-age * 2.6);
	vec3 color = vec3(0.0);
	float cover = 0.0;
	if (info.x < 0.5) {
		// A dark hole, a bright bent lip with ink around it, and scratches in the paint.
		float hole = r / (0.30 * ragged(angle, info.y, 0.12));
		float lip = r / (0.46 * ragged(angle, info.y + 0.3, 0.22));
		float chip = r / (0.74 * ragged(angle, info.y + 0.6, 0.42));
		float light = 0.55 + 0.45 * clamp(-at.y * 1.4 + at.x * 0.6, -1.0, 1.0);
		if (hole < 1.0) {
			color = vec3(0.012, 0.006, 0.03) + heat * fresh * 1.6 * (1.0 - hole * 0.6);
			cover = 1.0;
		} else if (lip < 1.0) {
			color = mix(vec3(0.10, 0.09, 0.20), vec3(0.62, 0.64, 0.86), light) + heat * fresh * 0.5;
			cover = 1.0;
		} else if (chip < 1.0) {
			color = chip > 0.86 ? vec3(0.03, 0.015, 0.06) : vec3(0.17, 0.15, 0.27);
			cover = 0.9;
		}
	} else if (info.x < 1.5) {
		// Broken concrete: a pale crater, a shaded rim and short cracks.
		float pit = r / (0.34 * ragged(angle, info.y, 0.35));
		float edge = r / (0.60 * ragged(angle, info.y + 0.4, 0.40));
		float crack = abs(sin(angle * 2.5 + info.y * 30.0 + sin(r * 9.0) * 0.35));
		if (pit < 1.0) {
			color = mix(vec3(0.04, 0.02, 0.08), vec3(0.16, 0.11, 0.24), pit);
			cover = 1.0;
		} else if (edge < 1.0) {
			color = mix(vec3(0.70, 0.62, 0.80), vec3(0.40, 0.32, 0.52), clamp(at.y * 1.6 + 0.4, 0.0, 1.0));
			cover = 1.0;
		} else if (crack < 0.10 * (1.0 - r)) {
			color = vec3(0.04, 0.02, 0.08);
			cover = 0.9;
		}
	} else {
		// A burn: soot with a glowing heart that cools down.
		float soot = r / ragged(angle, info.y, 0.20);
		cover = (1.0 - smoothstep(0.25, 0.95, soot)) * 0.85;
		color = vec3(0.02, 0.01, 0.05);
		float core = 1.0 - smoothstep(0.10, 0.42, soot);
		color = mix(color, heat + 0.25, core * fresh);
		cover = max(cover, core * fresh);
	}
	cover *= fade;
	if (cover < 0.02) {
		discard;
	}
	ALBEDO = color;
	ALPHA = cover;
}
