shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Material geral: textura em metros, tinta, sujeira leve e corte por altura para ver dentro da casa.
uniform sampler2D cor_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tinta : source_color = vec3(1.0);
uniform float so_luz = 0.0;          // 1 usa só o claro-escuro da textura, para pintar de qualquer cor
uniform float escala = 1.0;
uniform float aspereza = 1.0;
uniform float metal = 0.0;
uniform float relevo = 1.0;
uniform vec3 capa : source_color = vec3(0.93, 0.89, 0.82);
instance uniform float corte = 100.0;
varying vec3 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (mundo.y > corte) discard;
	vec2 uv = UV / escala;
	vec3 c = texture(cor_tex, uv).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 media = textureLod(cor_tex, uv, 9.0).rgb;
	c = mix(c, vec3(clamp(pow(l / max(dot(media, vec3(0.3, 0.59, 0.11)), 0.02), 0.7), 0.35, 1.35)), so_luz) * tinta;
	vec3 arm = texture(arm_tex, uv).rgb;
	ALBEDO = c; AO = arm.r; ROUGHNESS = clamp(arm.g * aspereza, 0.04, 1.0); METALLIC = metal;
	NORMAL_MAP = texture(normal_tex, uv).rgb; NORMAL_MAP_DEPTH = relevo;
	if (!FRONT_FACING) {
		if (corte < 50.0) { ALBEDO = capa; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); NORMAL_MAP = vec3(0.5, 0.5, 1.0); ROUGHNESS = 0.9; }
	}
}
