shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Pele: tom escolhido sobre a textura, luz atravessando de leve e rubor suave.
uniform sampler2D pele_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform bool tem_tex = false;
uniform vec3 tom : source_color = vec3(0.62, 0.4, 0.28);
uniform float mistura = 0.7;
uniform vec3 labio : source_color = vec3(0.62, 0.27, 0.24);
void fragment() {
	vec3 t = texture(pele_tex, UV).rgb; vec3 media = textureLod(pele_tex, vec2(0.5, 0.55), 6.0).rgb;
	vec3 c = tem_tex ? mix(t, tom * clamp(t / max(media, vec3(0.05)), 0.0, 1.9), mistura) : tom;
	ALBEDO = c; ROUGHNESS = 0.52; SPECULAR = 0.42; SSS_STRENGTH = 0.32; SSS_TRANSMITTANCE_COLOR = vec4(0.9, 0.35, 0.2, 1.0); SSS_TRANSMITTANCE_DEPTH = 0.08;
	RIM = 0.18; RIM_TINT = 0.7;
}
