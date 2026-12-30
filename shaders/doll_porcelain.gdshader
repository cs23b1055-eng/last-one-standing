shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Porcelain-like doll finish with glossy highlights, hairline wear and eerie
// phase-reactive rim glow. One texture sample, no post-processing.
uniform vec4 tint : source_color = vec4(0.98, 0.92, 0.88, 1.0);
uniform sampler2D detail_tex : hint_default_white, filter_linear_mipmap;
uniform float detail_amount = 0.22;
uniform float rim_strength = 0.32;
uniform vec3 rim_color : source_color = vec3(1.0, 0.28, 0.24);
uniform float roughness_base = 0.32;
uniform float metallic_base = 0.08;
uniform float glow = 0.0;
uniform vec3 glow_color : source_color = vec3(1.0, 0.12, 0.1);
uniform float uv_scale = 1.5;

void fragment() {
	vec3 detail = texture(detail_tex, UV * uv_scale).rgb;
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.6);
	ALBEDO = tint.rgb * mix(vec3(1.0), detail, detail_amount);
	METALLIC = metallic_base;
	ROUGHNESS = clamp(roughness_base - fresnel * 0.12, 0.14, 0.7);
	EMISSION = glow_color * glow * (0.35 + 0.65 * fresnel) + rim_color * fresnel * rim_strength;
}
