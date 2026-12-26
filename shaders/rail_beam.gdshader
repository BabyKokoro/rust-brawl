shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// The shot of the Railgun: a white line that fades, with two threads that wind around it.

uniform vec3 from;
uniform vec3 to;
/// From 0 to 1 during its short life.
uniform float age = 0.0;
uniform vec3 tint = vec3(1.0, 0.15, 0.55);
uniform float width = 0.42;

varying float along;

void vertex() {
	vec3 path = to - from;
	vec3 at = from + path * UV.y;
	vec3 side = normalize(cross(path, at - CAMERA_POSITION_WORLD));
	along = length(path) * UV.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at + side * (UV.x - 0.5) * 2.0 * width, 1.0);
}

void fragment() {
	float x = (UV.x - 0.5) * 2.0;
	float fade = 1.0 - age;
	float thin = mix(0.15, 0.03, sqrt(age));
	float line = 1.0 - smoothstep(thin * 0.5, thin, abs(x));
	float halo = pow(max(1.0 - abs(x), 0.0), 3.0) * 0.55 * fade;
	float swing = mix(0.18, 0.82, sqrt(age));
	float turn = along * 1.5 - age * 5.0;
	float first = 1.0 - smoothstep(0.05, 0.13, abs(x - sin(turn) * swing));
	float second = 1.0 - smoothstep(0.05, 0.13, abs(x + sin(turn) * swing));
	float threads = (first * (0.65 + 0.35 * cos(turn)) + second * (0.65 - 0.35 * cos(turn))) * fade;
	ALBEDO = vec3(1.0, 0.85, 0.95) * line * fade * fade * 1.6 + tint * (halo + threads * 0.9);
}
