shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
// A jet flame made of three round shells, so it also looks full from right behind the car.
// VERTEX.z runs from 0 at the pipe to 1 at the tip. COLOR.r: 0 = outside, 0.5 = middle, 1 = core.

uniform float power = 0.0;  // 0 is out, 1 is full
uniform float length_m = 1.4;
uniform float radius = 0.1;
uniform float seed = 0.0;

varying float along;
varying float shell;

void vertex() {
	along = VERTEX.z;
	shell = COLOR.r;
	float time = TIME * 26.0 + seed * 40.0;
	float flicker = 0.86 + 0.10 * sin(time) + 0.07 * sin(time * 2.7 + 1.3);
	float reach = length_m * power * flicker * mix(1.0, 0.52, shell);
	// The flame bulges just behind the pipe and wobbles towards its tip.
	float swell = 1.0 + 0.55 * sin(min(along * 3.4, 3.14)) * (1.0 - shell * 0.4);
	float wave = 1.0 + 0.16 * sin(along * 15.0 - time * 1.4 + VERTEX.x * 9.0) * along;
	VERTEX.xy *= radius * swell * wave * mix(1.0, 0.56, shell) * min(power * 1.6, 1.0);
	VERTEX.xy += vec2(sin(time * 0.61), cos(time * 0.47)) * radius * 0.35 * along * along;
	VERTEX.z = along * reach;
}

void fragment() {
	vec3 outside = mix(vec3(0.10, 0.42, 1.0), vec3(0.52, 0.16, 0.95), smoothstep(0.25, 0.95, along));
	vec3 middle = mix(vec3(0.42, 0.95, 1.0), vec3(0.14, 0.62, 1.0), along);
	vec3 core = vec3(0.95, 1.0, 1.0);
	vec3 color = shell < 0.25 ? outside : (shell < 0.75 ? middle : core);
	float cover = shell < 0.25 ? 0.62 * (1.0 - smoothstep(0.55, 1.0, along)) : (shell < 0.75 ? 0.80 * (1.0 - smoothstep(0.7, 1.0, along)) : 0.95);
	ALBEDO = color;
	ALPHA = cover;
}
