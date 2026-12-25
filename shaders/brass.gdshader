shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Polished cartridges that tumble around a car. The sunset is mirrored in the metal.
// Vertex color: r = 1 for the copper bullet, g = 1 for dark steel, b = shade in the grooves.

#include "whirl.gdshaderinc"

varying vec3 normal_world;
varying vec3 place_world;
varying vec3 part;

mat3 turn(vec3 axis, float angle) {
	float s = sin(angle);
	float c = cos(angle);
	vec3 t = axis * (1.0 - c);
	return mat3(
		vec3(t.x * axis.x + c, t.x * axis.y + axis.z * s, t.x * axis.z - axis.y * s),
		vec3(t.y * axis.x - axis.z * s, t.y * axis.y + c, t.y * axis.z + axis.x * s),
		vec3(t.z * axis.x + axis.y * s, t.z * axis.y - axis.x * s, t.z * axis.z + c));
}

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	vec3 place = whirl_place(seed, age);
	float tumbling = min(age, stopped_at + 0.8);
	vec3 axis = normalize(vec3(seed.w - 0.5, seed.x - 0.5, seed.z - 0.5) + 0.01);
	mat3 pose = turn(axis, seed.y * 40.0 + tumbling * (9.0 + 13.0 * seed.z));
	VERTEX = pose * (VERTEX * whirl_size(seed, age) * 1.25) + place;
	normal_world = normalize(mat3(MODEL_MATRIX) * (pose * NORMAL));
	place_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	part = COLOR.rgb;
}

vec3 mirrored(vec3 direction) {
	float up = direction.y;
	vec3 sky = mix(vec3(1.0, 0.52, 0.20), vec3(0.78, 0.16, 0.34), smoothstep(0.02, 0.30, up));
	sky = mix(sky, vec3(0.16, 0.07, 0.36), smoothstep(0.28, 0.80, up));
	vec3 ground = mix(vec3(0.20, 0.10, 0.27), vec3(0.06, 0.03, 0.12), smoothstep(0.0, -0.7, up));
	vec3 color = up > 0.0 ? sky : ground;
	// The bright strip of the setting sun and one lamp above.
	float sun = max(dot(direction, normalize(vec3(0.12, 0.16, -1.0))), 0.0);
	color += vec3(1.0, 0.86, 0.60) * (pow(sun, 40.0) * 2.6 + pow(sun, 6.0) * 0.55);
	color += vec3(1.0, 0.90, 0.75) * pow(max(dot(direction, normalize(vec3(0.35, 0.86, 0.36))), 0.0), 26.0) * 1.7;
	return color;
}

void fragment() {
	vec3 view = normalize(place_world - CAMERA_POSITION_WORLD);
	vec3 normal = normalize(normal_world);
	float edge = pow(1.0 - max(dot(-view, normal), 0.0), 4.0);
	vec3 metal = mix(vec3(1.0, 0.68, 0.17), vec3(0.98, 0.42, 0.20), part.r);
	metal = mix(metal, vec3(0.34, 0.30, 0.33), part.g);
	vec3 light = mirrored(reflect(view, normal));
	// Gold keeps its own color, so the pink sky is only partly mirrored.
	light = mix(vec3(dot(light, vec3(0.45, 0.45, 0.10))), light, 0.45) * 1.25 + vec3(0.30, 0.27, 0.22) * (0.6 + 0.4 * normal.y);
	ALBEDO = mix(metal, vec3(1.0, 0.88, 0.62), edge * 0.6) * light * part.b * 1.42;
}
