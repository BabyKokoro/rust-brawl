shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// The see-through shape of a special move that is still being aimed.

uniform vec3 tint : source_color = vec3(0.15, 0.9, 1.0);
uniform float strength : hint_range(0.0, 3.0) = 0.6;
/// 1 for the eagle: its wings bend up at the ends, like in the real dive.
uniform float wings : hint_range(0.0, 1.0) = 0.0;

varying float height;

void vertex() {
	if (UV2.y < 0.5) {
		float out_by = max(abs(VERTEX.x) - 0.55, 0.0) * wings;
		VERTEX.y += out_by * out_by * 0.035;
	}
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float edge = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float lines = 0.7 + 0.3 * step(0.5, fract(height * 5.0 - TIME * 0.8));
	ALBEDO = tint * (0.55 + 0.9 * edge);
	ALPHA = clamp((0.14 + 0.62 * edge) * lines * strength, 0.0, 0.85);
}
