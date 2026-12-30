shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Procedural arena ground with mottled dirt/grass texture, phase tint and
// subtle warning pulse. Uses a single texture sample.
uniform sampler2D ground_tex : hint_default_white, filter_linear_mipmap;
uniform vec3 dirt_color : source_color = vec3(0.42, 0.31, 0.23);
uniform vec3 grass_color : source_color = vec3(0.13, 0.29, 0.15);
uniform vec3 phase_tint : source_color = vec3(0.0, 0.0, 0.0);
uniform float phase_amount = 0.0;
uniform float uv_scale = 16.0;
uniform float flash = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = texture(ground_tex, UV * uv_scale).r;
	// grass encroaches near the edges of the running track
	float edge = smoothstep(6.5, 10.5, abs(world_pos.x));
	vec3 base = mix(dirt_color, grass_color, edge * 0.8 + (1.0 - n) * 0.14);
	base *= 0.78 + 0.38 * n;
	// worn central footpath
	float wear = 1.0 - smoothstep(0.0, 4.5, abs(world_pos.x));
	base = mix(base, dirt_color * 1.12, wear * 0.25);
	ALBEDO = mix(base, phase_tint, phase_amount * 0.22) + vec3(0.35, 0.02, 0.02) * flash * 0.4;
	METALLIC = 0.0;
	ROUGHNESS = 0.92;
}
