shader_type spatial;
render_mode unshaded, shadows_disabled;
// Rolling water that mirrors the evening sky, with a sun road, bright crests and foam along the quays.

uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_enable;
/// Where the sun stands in the panorama.
uniform vec3 sun_direction = vec3(0.0, 0.082, -0.997);
/// Land as x min, z min, x max, z max. Foam gathers along the edges.
uniform vec4 land[4];
uniform int land_count = 0;
/// The net of light costs the most, so it is left out on LOW.
uniform bool fine = true;

const vec3 DEEP = vec3(0.010, 0.040, 0.130);
const vec3 SHALLOW = vec3(0.025, 0.165, 0.310);
const vec3 CREST = vec3(0.30, 0.52, 0.74);
const vec3 FOAM = vec3(0.80, 0.70, 0.93);
const vec3 SKY_TINT = vec3(0.72, 0.78, 1.05);
const vec3 SUN = vec3(1.0, 0.56, 0.24);
/// The panorama reaches from 5 degrees below to 40 degrees above the horizon.
const float SKY_LOW = -0.0873;
const float SKY_SPAN = 0.7854;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract(vec2(p.x + p.y, p.x * 2.17 + p.y) * vec2(p.y + 3.1, p.x + 5.7));
}

// Slope of a few crossing swells. X and Y are the slopes, Z is the height.
// Short waves fade with distance, because they would flicker there.
vec3 swell(vec2 p, float t, float far) {
	vec3 sum = vec3(0.0);
	vec4 dirs[4] = vec4[](vec4(0.80, 0.60, 0.55, 0.16), vec4(-0.45, 0.89, 0.95, 0.11), vec4(0.98, -0.20, 1.75, 0.07), vec4(-0.75, -0.66, 3.10, 0.040));
	for (int i = 0; i < 4; i++) {
		vec4 d = dirs[i];
		float phase = dot(p, d.xy) * d.z + t * sqrt(d.z) * 1.9 + sum.z * 2.0;
		sum.xy += d.xy * d.z * d.w * cos(phase) * exp(-far * d.z * 0.0045);
		sum.z += d.w * sin(phase);
	}
	return sum;
}

// Bright net of lines, as the light makes on water.
float net(vec2 p, float t) {
	vec2 cell = floor(p);
	vec2 inside = fract(p);
	float first = 8.0;
	float second = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 side = vec2(float(x), float(y));
			vec2 random = hash(cell + side);
			vec2 to = side + 0.5 + 0.38 * sin(t * (0.6 + random.x * 0.5) + random * 6.283) - inside;
			float d = dot(to, to);
			second = min(second, max(first, d));
			first = min(first, d);
		}
	}
	return sqrt(second) - sqrt(first);
}

float shore_distance(vec2 p) {
	float nearest = 1000.0;
	for (int i = 0; i < land_count; i++) {
		vec2 middle = (land[i].xy + land[i].zw) * 0.5;
		vec2 away = abs(p - middle) - (land[i].zw - land[i].xy) * 0.5;
		nearest = min(nearest, length(max(away, vec2(0.0))));
	}
	return nearest;
}

void fragment() {
	vec3 view = at - CAMERA_POSITION_WORLD;
	float far = length(view);
	view /= far;
	float calm = 1.0 / (1.0 + far * 0.010);
	vec3 wave = swell(at.xz, TIME, far);
	vec3 normal = normalize(vec3(-wave.x * calm * 1.5, 1.0, -wave.y * calm * 1.5));

	vec3 mirrored = reflect(view, normal);
	mirrored.y = abs(mirrored.y);
	float turn = atan(mirrored.x, -mirrored.z) / TAU + 0.5;
	float up = (asin(clamp(mirrored.y, 0.0, 1.0)) - SKY_LOW) / SKY_SPAN;
	vec3 sky = textureLod(panorama, vec2(turn, 1.0 - clamp(up, 0.02, 0.98)), 4.0).rgb;

	float facing = clamp(dot(-view, normal), 0.0, 1.0);
	float glance = 0.06 + 0.94 * pow(1.0 - facing, 4.0);
	vec3 water = mix(DEEP, SHALLOW, smoothstep(-0.20, 0.26, wave.z));
	vec3 color = mix(water, sky * SKY_TINT, glance * 0.72);

	// Crests: a fine net of light that thins out with distance.
	float near = clamp(1.0 - far / 110.0, 0.0, 1.0);
	if (fine && near > 0.0) {
		float lines = net(at.xz * 0.42 + wave.xy * 1.2, TIME * 0.9);
		float width = 0.13 * smoothstep(-0.10, 0.26, wave.z);
		color = mix(color, CREST, (1.0 - smoothstep(width * 0.6, width + 0.03 + far * 0.002, lines)) * smoothstep(-0.16, 0.10, wave.z) * near * 0.60);
	}

	// The sun lies on the water as a broken golden road.
	float sun = max(dot(mirrored, normalize(sun_direction)), 0.0);
	color += SUN * (smoothstep(0.955, 0.985, sun) * 0.30 + smoothstep(0.988, 0.994, sun) * 0.75);

	// Foam breathes along the quay walls.
	float shore = shore_distance(at.xz);
	if (shore < 4.0) {
		float ragged = sin(at.x * 1.7 + at.z * 1.3 + TIME * 0.8) * 0.16 + sin(at.x * 0.61 - at.z * 0.83 - TIME * 0.5) * 0.22;
		float reach = 0.75 + ragged + 0.25 * sin(TIME * 1.1);
		float line = abs(shore - reach - 1.1 - ragged);
		float foam = 1.0 - smoothstep(reach, reach + 0.10, shore);
		foam = max(foam, (1.0 - smoothstep(0.07, 0.15, line)) * 0.65);
		color = mix(color, FOAM, foam * 0.80);
	}
	ALBEDO = color;
}
