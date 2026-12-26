shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// A soft wall of light around the core of Sky Strike, so the spot can be seen from far away.

uniform float part : hint_range(0.0, 1.0) = 0.0;
uniform float gone : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// UV.y runs from 0 at the top to 0.5 at the ground, the rest belongs to the caps.
	float up = 1.0 - UV.y * 2.0;
	float strength = pow(1.0 - up, 2.2) * 0.38;
	float streaks = 0.7 + 0.3 * sin(UV.x * TAU * 18.0 + sin(UV.x * TAU * 5.0) * 2.0);
	// Rings of light run down faster and faster.
	float runner = fract(up * 1.6 + part * (2.0 + part * 3.0));
	strength += smoothstep(0.86, 1.0, runner) * (1.0 - up) * 0.35;
	ALBEDO = mix(vec3(1.0, 0.42, 0.04), vec3(1.0, 0.16, 0.02), part) * strength * streaks * smoothstep(0.0, 0.12, part + gone) * (1.0 - gone);
}
