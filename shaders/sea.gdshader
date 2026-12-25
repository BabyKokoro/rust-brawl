shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz * 0.16;
	float wave = sin(p.x * 1.3 + TIME * 0.7 + sin(p.y * 1.7)) * sin(p.y * 2.1 - TIME * 0.5 + sin(p.x * 0.9));
	vec3 deep = vec3(0.034, 0.018, 0.145);
	vec3 light = vec3(0.17, 0.058, 0.29);
	ALBEDO = mix(deep, light, step(0.42, wave) * 0.7 + 0.15);
}
