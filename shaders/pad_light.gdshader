shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The soft column of light above an item pad. The colour comes from the item.

void fragment() {
	float up = 1.0 - UV.y;
	float edge = 0.55 + 0.45 * pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	ALBEDO = COLOR.rgb * COLOR.a * pow(1.0 - up, 1.6) * edge * 0.85;
}
