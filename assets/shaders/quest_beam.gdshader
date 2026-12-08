shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform vec4 beam_color : source_color = vec4(1.0, 0.82, 0.36, 0.75);
uniform float pulse_speed = 1.8;

void fragment() {
	float edge = smoothstep(0.0, 0.24, UV.x) * (1.0 - smoothstep(0.76, 1.0, UV.x));
	float top_fade = 1.0 - smoothstep(0.45, 1.0, UV.y);
	float pulse = 0.8 + 0.2 * sin(TIME * pulse_speed);
	ALBEDO = beam_color.rgb;
	ALPHA = edge * top_fade * beam_color.a * pulse;
}
