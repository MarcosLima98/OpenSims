shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Tecido: cor escolhida sobre a trama, com a penugem clara na borda.
uniform sampler2D pano : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D relevo_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 cor : source_color = vec3(1.0);
uniform float pinta = 0.0;
uniform float rug = 0.88;
uniform float relevo = 0.0;
uniform float ref = 0.0;   // claridade média do pano; 0 calcula pela textura
void fragment() {
	vec4 t = texture(pano, UV); float l = dot(t.rgb, vec3(0.3, 0.59, 0.11)), m = ref > 0.0 ? ref : max(dot(textureLod(pano, UV, 6.0).rgb, vec3(0.3, 0.59, 0.11)), 0.02);
	vec3 c = mix(t.rgb, cor * clamp(pow(l / m, 0.8) * 0.9, 0.2, 1.7), pinta); float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c * (1.0 + f * 0.35 * rug); ROUGHNESS = rug; SPECULAR = 0.28; NORMAL_MAP = texture(relevo_tex, UV).rgb; NORMAL_MAP_DEPTH = relevo;
	if (!FRONT_FACING) ALBEDO *= 0.55;
}
