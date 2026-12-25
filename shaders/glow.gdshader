shader_type spatial;
render_mode unshaded;
// Lamps and neon parts. The color is stored in the mesh.

uniform float strength = 1.25;

void fragment() {
	ALBEDO = COLOR.rgb * strength;
}
