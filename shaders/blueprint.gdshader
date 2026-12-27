shader_type spatial;
render_mode unshaded, fog_disabled;
// The drawing paper behind the car in the garage.

uniform vec2 size = vec2(60.0, 28.0);
const vec3 DEEP = vec3(0.035, 0.026, 0.12);
const vec3 LIT = vec3(0.13, 0.13, 0.52);

float grid(vec2 at, float step_size) {
	vec2 cell = abs(fract(at / step_size - 0.5) - 0.5) * step_size;
	vec2 width = fwidth(at) * 0.8;
	vec2 line = smoothstep(width, vec2(0.0), cell);
	return max(line.x, line.y);
}

void fragment() {
	vec2 at = (UV - 0.5) * size;
	float away = length((UV - vec2(0.60, 0.46)) * vec2(size.x / size.y, 1.0));
	vec3 paper = mix(LIT, DEEP, smoothstep(0.0, 0.85, away));
	ALBEDO = paper + vec3(0.16, 0.24, 0.48) * (grid(at, 1.4) * 0.22 + grid(at, 7.0) * 0.34);
}
