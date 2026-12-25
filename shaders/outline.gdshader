shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Dark ink line around models. Smooth directions are baked into the vertex color
// by tools/blender/bake.py, in Blender axes.

uniform float thickness = 0.018;

void vertex() {
	vec3 b = COLOR.rgb * 2.0 - 1.0;
	vec3 direction = normalize(vec3(b.x, b.z, -b.y));
	float depth = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	VERTEX += direction * thickness * clamp(depth * 0.12, 0.7, 2.2);
}

void fragment() {
	ALBEDO = vec3(0.012, 0.006, 0.022);
}
