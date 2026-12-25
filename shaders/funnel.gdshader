shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// The dusty air of the whirlwind: streaks that race around an open funnel.

uniform float age = 0.0;
uniform float stopped_at = 1000.0;
uniform vec3 dust : source_color = vec3(0.86, 0.62, 0.60);

varying float facing;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float noise(vec2 p, float around) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(vec2(mod(cell.x, around), cell.y));
	float b = hash(vec2(mod(cell.x + 1.0, around), cell.y));
	float c = hash(vec2(mod(cell.x, around), cell.y + 1.0));
	float d = hash(vec2(mod(cell.x + 1.0, around), cell.y + 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	float grow = mix(0.45, 1.0, smoothstep(0.0, 0.45, age)) * (1.0 + 0.5 * smoothstep(0.0, 0.6, age - stopped_at));
	VERTEX.xz *= grow * (1.0 + 0.05 * sin(age * 9.0 + VERTEX.y * 2.5));
}

void fragment() {
	facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float up = UV.y;
	vec2 at = vec2(UV.x + up * 0.45 + age * 1.35, up);
	float streaks = noise(at * vec2(10.0, 9.0), 10.0) * 0.55 + noise(at * vec2(22.0, 26.0) + vec2(age * 6.0, 0.0), 22.0) * 0.45;
	float cover = smoothstep(0.40, 0.80, streaks);
	cover *= smoothstep(0.0, 0.10, up) * (1.0 - smoothstep(0.45, 1.0, up));
	cover *= mix(1.0, 0.45, facing);
	cover *= smoothstep(0.0, 0.3, age) * (1.0 - smoothstep(0.0, 0.5, age - stopped_at));
	ALBEDO = mix(dust * 0.72, dust * 1.12, streaks);
	ALPHA = cover * 0.72;
}
