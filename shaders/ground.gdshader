shader_type spatial;
render_mode diffuse_lambert, specular_disabled, ambient_light_disabled;
// Concrete slabs from a baked 28.8 m tile, mirrored so the tile has no seams.
// Puddles reflect a simple version of the sunset sky.

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D wetness : filter_linear_mipmap, repeat_disable;
uniform float tile_size = 28.8;
uniform sampler2D shadow : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform float half_size = 60.0;
uniform float shade = 0.0;
uniform float marked = 0.0;  // The picture also holds road markings.

const vec3 FILL = vec3(0.95, 0.74, 1.02);

varying vec3 world_position;

vec3 sky(float height) {
	vec3 color = mix(vec3(1.0, 0.44, 0.11), vec3(0.95, 0.19, 0.10), smoothstep(0.0, 0.07, height));
	color = mix(color, vec3(0.64, 0.05, 0.24), smoothstep(0.07, 0.20, height));
	return mix(color, vec3(0.10, 0.02, 0.29), smoothstep(0.20, 0.42, height));
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = world_position.xz / tile_size;
	vec2 uv = 1.0 - abs(mod(cell, 2.0) - 1.0);
	vec3 color = texture(paint, uv).rgb;
	float wet = 1.0 - smoothstep(0.10, 0.45, texture(wetness, uv).r);
	vec3 view = normalize(world_position - CAMERA_POSITION_WORLD);
	float fresnel = pow(1.0 - clamp(-view.y, 0.0, 1.0), 3.0);
	vec3 painted = texture(shadow, world_position.xz / (half_size * 2.0) + 0.5).rgb;
	float dark = painted.r * shade;
	// The picture is coarse, so the edges of the markings are sharpened here. Rough concrete wears them off.
	vec2 mark = smoothstep(vec2(0.42), vec2(0.58), painted.gb) * marked * smoothstep(0.02, 0.10, color.r + color.g * 0.5);
	vec3 mark_color = mix(vec3(0.95, 0.42, 0.05), vec3(0.80, 0.72, 0.86), mark.y * (1.0 - mark.x));
	mark_color = mix(mark_color, vec3(0.80, 0.03, 0.09), mark.x * mark.y);
	color = mix(color, mark_color * (0.45 + color.r * 1.2), max(mark.x, mark.y) * 0.82);
	ALBEDO = color * (1.0 - wet * 0.6) * (1.0 - dark);
	EMISSION = color * FILL * mix(vec3(1.0), vec3(0.66, 0.66, 0.80), dark) + sky(abs(view.y)) * wet * (0.10 + 0.55 * fresnel);
	ROUGHNESS = 1.0;
}
