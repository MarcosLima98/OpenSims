shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Pele: tom escolhido sobre a textura, com lábio, bochecha e nariz corados, luz atravessando de leve.
uniform sampler2D pele_tex : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform bool tem_tex = false;
uniform vec3 tom : source_color = vec3(0.62, 0.4, 0.28);
uniform float mistura = 0.7;
uniform float corado = 1.0;
// Onde cada parte fica na textura do MakeHuman: o rosto aparece deitado, com o queixo para a direita.
float mancha(vec2 uv, vec2 c, vec2 r) { vec2 d = (uv - c) / r; return exp(-dot(d, d)); }
void fragment() {
	vec3 t = texture(pele_tex, UV).rgb; vec3 media = textureLod(pele_tex, vec2(0.5, 0.55), 6.0).rgb;
	vec3 det = clamp(t / max(media, vec3(0.05)), 0.0, 1.9); float claro = dot(tom, vec3(0.3, 0.59, 0.11));
	det = mix(det, min(det, vec3(1.12)), smoothstep(0.15, 0.6, claro));          // pele clara não vira branco
	vec3 base = tom * mix(1.0, 0.86, smoothstep(0.3, 0.7, claro)); base = mix(vec3(dot(base, vec3(0.3, 0.59, 0.11))), base, 1.0 + 0.22 * smoothstep(0.2, 0.7, claro));
	vec3 c = tem_tex ? mix(t * mix(1.0, 0.85, claro), base * det, max(mistura, 0.88)) : base;
	float verm = clamp((t.r / max(t.g, 0.02)) / (media.r / max(media.g, 0.02)) - 1.0, 0.0, 1.0);
	float labio = smoothstep(0.12, 0.5, verm) * step(0.885, UV.x) * step(UV.x, 0.94) * step(0.47, UV.y) * step(UV.y, 0.56);
	float bochecha = mancha(UV, vec2(0.885, 0.462), vec2(0.022, 0.024)) + mancha(UV, vec2(0.885, 0.568), vec2(0.022, 0.024)) + 0.6 * mancha(UV, vec2(0.878, 0.515), vec2(0.012, 0.012));
	vec3 rubor = c * vec3(1.18, 0.74, 0.72);
	c = mix(c, rubor, clamp(bochecha, 0.0, 1.0) * 0.6 * corado); c = mix(c, base * vec3(0.98, 0.52, 0.52), labio * 0.7);
	ALBEDO = c; ROUGHNESS = mix(0.5, 0.36, labio); SPECULAR = 0.4; SSS_STRENGTH = 0.32; SSS_TRANSMITTANCE_COLOR = vec4(0.9, 0.35, 0.2, 1.0); SSS_TRANSMITTANCE_DEPTH = 0.08;
	RIM = 0.18; RIM_TINT = 0.7;
}
