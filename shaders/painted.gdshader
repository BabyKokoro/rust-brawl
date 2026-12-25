shader_type spatial;
render_mode diffuse_lambert, specular_disabled, ambient_light_disabled;
// Baked paint with the RUST BRAWL light: pink from the left, blue from the right,
// warm sunset from behind the arena.

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool use_bumps = false;
// Other paint colors for the same model, and the look of a wreck.
uniform mat3 repaint = mat3(1.0);
uniform float burnt = 0.0;

const vec3 SKY = vec3(0.98, 0.84, 1.10);
const vec3 GROUND = vec3(0.56, 0.38, 0.62);
const vec3 PINK = vec3(0.62, 0.16, 0.36);
const vec3 BLUE = vec3(0.10, 0.34, 0.60);
const vec3 WARM = vec3(0.60, 0.42, 0.26);

varying vec3 world_normal;

void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 color = clamp(repaint * texture(paint, UV).rgb, 0.0, 1.0);
	color = mix(color, vec3(dot(color, vec3(0.3, 0.6, 0.1))) * vec3(0.20, 0.15, 0.19) + 0.008, burnt);
	vec3 n = normalize(world_normal);
	if (use_bumps) {
		vec3 tangent_normal = texture(bumps, UV).rgb;
		NORMAL_MAP = tangent_normal;
		n = normalize(n + (tangent_normal.x - 0.5) * vec3(n.z, 0.0, -n.x) * 1.6 + vec3(0.0, (tangent_normal.y - 0.5) * 1.2, 0.0));
	}
	vec3 fill = mix(GROUND, SKY, n.y * 0.5 + 0.5);
	fill += PINK * max(-n.x, 0.0) + BLUE * max(n.x, 0.0) + WARM * max(n.z, 0.0);
	ALBEDO = color;
	EMISSION = color * fill;
	ROUGHNESS = 1.0;
}
