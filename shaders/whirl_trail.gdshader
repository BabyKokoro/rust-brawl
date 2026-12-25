shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// A streak that follows a cartridge along its curve, or a long faint line of wind.
// UV.x runs from the head to the tail, UV.y across. COLOR: tint with the strength in alpha.

#include "whirl.gdshaderinc"

uniform float seconds = 0.055;
uniform float width = 0.05;

varying vec4 tint;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float time = max(age - UV.x * seconds, 0.0);
	vec3 here = whirl_place(seed, time);
	vec3 ahead = normalize(whirl_place(seed, time + 0.008) - here + vec3(0.0001));
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 side = normalize(cross(ahead, eye - here));
	float jump = step(climb(seed, time), climb(seed, age) + 0.0001);
	VERTEX = here + side * (UV.y - 0.5) * width * (1.0 - UV.x * 0.8) * whirl_size(seed, age) * jump;
	tint = COLOR;
	tint.a *= age > stopped_at ? 0.0 : 1.0;
}

void fragment() {
	float across = 1.0 - abs(UV.y - 0.5) * 2.0;
	ALBEDO = tint.rgb;
	ALPHA = tint.a * smoothstep(0.0, 0.9, across) * pow(1.0 - UV.x, 1.4);
}
