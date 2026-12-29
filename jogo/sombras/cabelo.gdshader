shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_prepass_alpha;
// Cabelo: brilho alongado nos fios e cor livre sobre a textura.
uniform sampler2D fio : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 cor : source_color = vec3(0.16, 0.09, 0.06);
uniform float recolorir = 1.0;
void fragment() {
	vec4 t = texture(fio, UV); float l = dot(t.rgb, vec3(0.3, 0.59, 0.11)); float m = max(dot(textureLod(fio, UV, 7.0).rgb, vec3(0.3, 0.59, 0.11)), 0.03);
	ALBEDO = mix(t.rgb, cor * clamp(pow(l / m, 1.25), 0.3, 2.6), recolorir); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.35; ALPHA_ANTIALIASING_EDGE = 0.25; ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(fio, 0));
	ROUGHNESS = 0.58; SPECULAR = 0.35; BACKLIGHT = cor * 0.25;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
