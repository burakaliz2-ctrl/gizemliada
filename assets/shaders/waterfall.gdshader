shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform vec4 water_color : source_color = vec4(0.66, 0.9, 0.94, 1.0);
uniform vec4 foam_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float opacity = 0.82;
uniform float flow_speed = 1.5;

void fragment() {
	vec2 uv = UV;
	float streak = 0.5 + 0.5 * sin(uv.x * 42.0 + sin(uv.y * 8.0 - TIME * 1.4) * 2.2);
	float band = 0.5 + 0.5 * sin(uv.y * 24.0 - TIME * flow_speed * 5.0 + uv.x * 3.5);
	float density = mix(0.32, 1.0, streak * band);
	float alpha = opacity * density;
	alpha *= smoothstep(0.0, 0.14, uv.x) * (1.0 - smoothstep(0.86, 1.0, uv.x));
	alpha *= smoothstep(0.0, 0.08, uv.y) * (1.0 - smoothstep(0.82, 1.0, uv.y));

	ALBEDO = mix(water_color.rgb, foam_color.rgb, streak * 0.45);
	ALPHA = alpha;
}
