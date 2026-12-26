shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// The warning on the ground before Sky Strike lands. All sizes are in metres.

uniform float reach = 10.6;
uniform float core = 3.0;
uniform float radius = 6.0;
uniform float wind = 10.0;
/// From 0 to 1, when the eagle lands.
uniform float part : hint_range(0.0, 1.0) = 0.0;
uniform float gone : hint_range(0.0, 1.0) = 0.0;
const vec3 GOLD = vec3(1.0, 0.53, 0.05);
const vec3 HOT = vec3(1.0, 0.16, 0.03);

float ring(float r, float at, float width) {
	return 1.0 - smoothstep(width * 0.6, width, abs(r - at));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * reach;
	float r = length(p);
	float angle = atan(p.y, p.x);
	float strength = (1.0 - smoothstep(radius - 0.05, radius, r)) * (0.16 + 0.22 * part);
	strength = max(strength, (1.0 - smoothstep(core - 0.05, core, r)) * (0.30 + 0.45 * part));
	strength = max(strength, ring(r, radius, 0.16));
	strength = max(strength, ring(r, core, 0.12) * 0.9);
	// The edge of the wind is a turning, broken line.
	float dashes = step(0.45, fract(angle / TAU * 24.0 + part * 1.5));
	strength = max(strength, ring(r, wind, 0.10) * dashes * 0.7);
	// A ring closes in on the middle and shows how much time is left.
	strength = max(strength, ring(r, mix(wind, core * 0.35, part), 0.26));
	// Four arrows point to the middle.
	float quarter = mod(angle + part * 0.8, TAU / 4.0) - TAU / 8.0;
	vec2 arrow = vec2(r * cos(quarter), abs(r * sin(quarter)));
	float along = arrow.x - core - 0.7;
	strength = max(strength, step(0.0, along) * step(along, 1.5) * step(arrow.y, along * 0.42) * step(along * 0.42 - 0.26, arrow.y));
	ALBEDO = mix(GOLD, HOT, (1.0 - smoothstep(core - 0.1, core + 0.1, r)) * part) * 1.3;
	ALPHA = strength * (1.0 - gone) * smoothstep(0.0, 0.08, part + gone);
}
