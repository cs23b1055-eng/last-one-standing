shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, shading_unshaded;

// Cheap emissive trim for finish line, start line, beacons and countdown accents.
uniform vec3 glow_color : source_color = vec3(0.25, 1.0, 0.45);
uniform float intensity = 1.2;
uniform float pulse_speed = 3.0;
uniform float pulse_amount = 0.25;
uniform sampler2D detail_tex : hint_default_white, filter_linear_mipmap;
uniform float use_detail = 0.0;

void fragment() {
	float pulse = 1.0 + pulse_amount * sin(TIME * pulse_speed);
	vec3 detail = mix(vec3(1.0), texture(detail_tex, UV).rgb, use_detail);
	ALBEDO = glow_color * detail * 0.15;
	EMISSION = glow_color * detail * intensity * pulse;
}
