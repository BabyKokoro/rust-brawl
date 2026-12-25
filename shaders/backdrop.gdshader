shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D panorama : source_color, filter_linear_mipmap, repeat_enable;

void fragment() {
	ALBEDO = textureLod(panorama, UV, 0.0).rgb;
}
