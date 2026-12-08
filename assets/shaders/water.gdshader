shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;

uniform vec4 shallow_color : source_color = vec4(0.39, 0.78, 0.76, 1.0);
uniform vec4 deep_color : source_color = vec4(0.09, 0.35, 0.46, 1.0);
uniform float opacity = 0.86;
uniform vec2 shore_center = vec2(0.0, 0.0);
uniform float shore_radius = 52.0;
uniform float wave_strength = 0.12;
uniform float wave_speed = 1.0;
uniform float fresnel_strength = 0.45;
uniform float depth_mode = 0.0;

varying vec3 world_pos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(wp.x * 0.28 + TIME * 0.85 * wave_speed) * 0.06
		+ sin(wp.z * 0.43 - TIME * 1.1 * wave_speed) * 0.045
		+ sin((wp.x + wp.z) * 0.7 + TIME * 1.6 * wave_speed) * 0.02;
	VERTEX.y += wave * wave_strength;
	world_pos = wp;
}

void fragment() {
	float d = distance(world_pos.xz, shore_center);
	float deep_t = smoothstep(shore_radius * 0.45, shore_radius * 1.3, d);
	if (depth_mode > 0.5) {
		deep_t = 1.0 - deep_t;
	}
	vec3 col = mix(shallow_color.rgb, deep_color.rgb, deep_t);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);

	ALBEDO = col;
	ROUGHNESS = 0.08;
	SPECULAR = 0.65;
	ALPHA = opacity;
	EMISSION = vec3(0.05, 0.12, 0.13) * fresnel * fresnel_strength;
}
