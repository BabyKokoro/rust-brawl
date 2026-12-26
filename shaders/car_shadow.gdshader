shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
// The soft shadow below a car: a wide patch for the body and a firm one below every tyre.

/// Half of the drawn plane, in metres.
uniform vec2 reach = vec2(2.2, 3.2);
/// Half of the body on the ground.
uniform vec2 body = vec2(1.1, 2.0);
/// Side and length position of the front and the rear tyres.
uniform vec2 front = vec2(0.98, -1.28);
uniform vec2 rear = vec2(0.98, 1.28);
/// 1 while the tyres touch the ground, 0 in the air.
uniform float contact = 1.0;

const vec3 COLOR_DARK = vec3(0.012, 0.0, 0.040);

float patch_at(vec2 p, vec2 half_size, float softness) {
	vec2 away = max(abs(p) - half_size, vec2(0.0));
	return 1.0 - smoothstep(0.0, softness, length(away));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * reach;
	vec2 sided = vec2(abs(p.x), p.y);
	float shade = patch_at(p, body - 0.45, 1.05) * 0.62;
	float tyres = max(patch_at(sided - front, vec2(0.13, 0.10), 0.34), patch_at(sided - rear, vec2(0.15, 0.12), 0.38));
	ALBEDO = COLOR_DARK;
	// Colours blend in linear light, where a dark patch looks much paler than its strength says.
	ALPHA = 1.0 - pow(1.0 - max(shade, tyres * 0.90 * contact), 2.2);
}
