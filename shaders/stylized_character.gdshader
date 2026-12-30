shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Lightweight stylized contestant material: fabric/skin detail, soft rim light,
// subtle cloth sheen and controlled specular. Cheap enough for GL Compatibility Web.
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D detail_tex : hint_default_white, filter_linear_mipmap;
uniform float detail_amount = 0.28;
uniform float rim_strength = 0.28;
uniform vec3 rim_color : source_color = vec3(0.55, 0.9, 0.72);
uniform float sheen = 0.25;
uniform float roughness_base = 0.68;
uniform float metallic_base = 0.04;
uniform float emission_boost = 0.0;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float uv_scale = 2.0;

void fragment() {
	vec3 detail = texture(detail_tex, UV * uv_scale).rgb;
	vec3 base = tint.rgb * mix(vec3(1.0), detail, detail_amount);
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = base;
	METALLIC = metallic_base;
	ROUGHNESS = clamp(roughness_base - sheen * fresnel * 0.4, 0.22, 0.96);
	EMISSION = emission_color * emission_boost + rim_color * fresnel * rim_strength;
}
