shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never;

// Single-draw-call atmospheric sky gradient with faint drifting haze bands.
uniform vec3 zenith_color : source_color = vec3(0.04, 0.06, 0.12);
uniform vec3 horizon_color : source_color = vec3(0.18, 0.14, 0.2);
uniform vec3 warning_color : source_color = vec3(0.3, 0.04, 0.05);
uniform float warning_amount = 0.0;

varying float v_height;

void vertex() {
	v_height = normalize(VERTEX).y;
}

void fragment() {
	float k = clamp(v_height * 0.5 + 0.5, 0.0, 1.0);
	vec3 col = mix(horizon_color, zenith_color, smoothstep(0.35, 0.85, k));
	col = mix(col, warning_color, warning_amount * (1.0 - smoothstep(0.4, 0.9, k)) * 0.65);
	float band = 0.015 * sin(v_height * 40.0 + TIME * 0.1);
	ALBEDO = col + band;
}
