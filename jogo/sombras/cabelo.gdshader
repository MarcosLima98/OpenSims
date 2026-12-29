shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_prepass_alpha;
// Cabelo: cor livre sobre a textura, raiz mais escura, fios claros e escuros, e brilho macio.
uniform sampler2D fio : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 cor : source_color = vec3(0.16, 0.09, 0.06);
uniform float recolorir = 1.0;
void fragment() {
	vec4 t = texture(fio, UV); float l = dot(t.rgb, vec3(0.3, 0.59, 0.11)); float m = max(dot(textureLod(fio, UV, 5.0).rgb, vec3(0.3, 0.59, 0.11)), 0.03);
	float v = l / m; v = 0.46 + 0.7 * v / (v + 1.0);                      // comprime: sem placas pretas nem manchas claras
	v *= mix(0.75, 1.25, smoothstep(0.35, 1.6, l / m)); float claro = dot(cor, vec3(0.3, 0.59, 0.11));
	vec3 c = max(cor, vec3(0.018, 0.013, 0.011)) * mix(1.0, 0.78, smoothstep(0.4, 0.8, claro));
	ALBEDO = mix(t.rgb, c * v, recolorir); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.35; ALPHA_ANTIALIASING_EDGE = 0.25; ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(fio, 0));
	ROUGHNESS = 0.62; SPECULAR = 0.3; RIM = 0.35; RIM_TINT = 0.6; BACKLIGHT = c * 0.35;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
