shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The eagle of light. Its wings fold and open right here.
// UV.x: 0 at the edge of a feather, 1 in its middle. UV.y: from the root to the tip.
// UV2.x: how bright the tip is. UV2.y: 1 for the round body, which gets its edge from the view.

/// 0 is folded for the dive, 1 is wide open.
uniform float spread : hint_range(0.0, 1.0) = 0.0;
/// 0 is solid, 1 is gone.
uniform float gone : hint_range(0.0, 1.0) = 0.0;
const vec3 EDGE = vec3(0.30, 0.045, 0.012);
const vec3 TIP = vec3(1.0, 0.72, 0.16);
const float ROOT = 0.55;

varying vec3 place;

void vertex() {
	place = VERTEX;
	if (UV2.y < 0.5) {
		float out_by = max(abs(VERTEX.x) - ROOT, 0.0);
		float fold = (1.0 - spread) * 1.15;
		// Folded wings lie back along the body, open wings bend a little at the ends.
		VERTEX.x = sign(VERTEX.x) * (min(abs(VERTEX.x), ROOT) + out_by * cos(fold));
		VERTEX.z += out_by * sin(fold);
		VERTEX.y += spread * out_by * out_by * 0.035;
	}
}

float hash(vec3 p) {
	p = fract(p * 0.3183 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void fragment() {
	if (gone > 0.0 && hash(floor(place * 7.0)) < gone * 1.05) {
		discard;
	}
	vec3 color = mix(COLOR.rgb, mix(TIP, vec3(1.0, 0.93, 0.66), UV2.x), step(0.70, UV.y));
	if (UV2.y > 0.5) {
		// The round body: light from above in two steps, and rows of small feathers on the orange part.
		float light = dot(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), normalize(vec3(-0.35, 0.8, 0.45)));
		if (COLOR.g < 0.4) {
			vec2 rows = vec2(atan(place.x, place.y) / TAU * 10.0, place.z * 2.6);
			rows.x += 0.5 * mod(floor(rows.y), 2.0);
			vec2 cell = fract(rows) - vec2(0.5, 0.0);
			float feather = cell.y + 2.4 * cell.x * cell.x;
			color = mix(color, TIP, smoothstep(0.62, 0.70, feather) * step(feather, 0.9));
			color = mix(color, EDGE * 1.6, smoothstep(0.88, 0.94, feather));
		}
		color *= light > 0.1 ? 1.0 : (light > -0.45 ? 0.72 : 0.5);
	}
	float edge = UV2.y > 0.5 ? smoothstep(0.20, 0.32, abs(dot(NORMAL, VIEW))) : smoothstep(0.10, 0.16, UV.x);
	color = mix(color * 1.12, vec3(1.0, 0.95, 0.75), smoothstep(0.82, 0.98, UV.x) * (1.0 - UV2.y) * 0.5);
	ALBEDO = mix(EDGE, color, edge) * (1.15 + gone * 1.4);
}
