shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
//VIDRO
// Lataria: pintura com verniz. Recorta caixas de roda e janelas pela posição lateral.
uniform vec3 tinta : source_color = vec3(0.7, 0.2, 0.12);
uniform vec3 teto : source_color = vec3(0.93, 0.89, 0.8);
uniform vec4 rodas = vec4(1.2, -1.2, 0.33, 0.4);   // z da frente, z de trás, altura do eixo, raio da caixa
uniform float cintura = 0.9;
uniform float porta_a = 0.55;
uniform float porta_b = -0.45;
uniform vec4 vidro_z = vec4(0.62, 0.05, -0.1, -1.0); // cintura: frente e trás; topo: frente e trás
uniform float topo = 1.42;
uniform float estilo = 0.0;   // 0 fechado, 1 aberto, 2 caçamba
uniform float para_brisa = 0.6;
uniform float larg = 0.83;
varying vec3 l; varying vec3 ln;
void vertex() { l = VERTEX; ln = NORMAL; }
float vao(vec2 p, float z0, float z1, float z2, float z3, float y0, float y1) {  // trapézio de cantos moles
	float k = clamp((p.y - y0) / (y1 - y0), 0.0, 1.0); float a = mix(z0, z2, k), b = mix(z1, z3, k);
	vec2 c = vec2((a + b) * 0.5, (y0 + y1) * 0.5), m = vec2(abs(a - b) * 0.5, (y1 - y0) * 0.5); vec2 d = abs(p - c) - m + 0.05; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - 0.05;
}
void fragment() {
	vec2 p = vec2(l.z, l.y); float lado = smoothstep(0.3, 0.55, abs(ln.x));
	float r = min(length(p - rodas.xz), length(p - vec2(rodas.y, rodas.z))) - rodas.w;
	float jy1 = topo - 0.13, jy0 = cintura + 0.045;
	float jan = min(vao(p, vidro_z.x - 0.16, porta_b + 0.05, vidro_z.y - 0.1, porta_b + 0.05, jy0, jy1), vao(p, porta_b - 0.05, vidro_z.w + 0.22, porta_b - 0.05, vidro_z.z + 0.12, jy0, jy1));
	bool lateral = abs(ln.x) > 0.62;
	float fr = 9.0; if (!lateral && l.y > jy0 && l.y < jy1 + 0.02) { float w = 0.62 - 0.12 * (l.y - jy0) / (jy1 - jy0); fr = max(abs(l.x) - w, max(jy0 - l.y, l.y - jy1)); }
	float v = lateral && l.y > cintura ? jan : fr;
	if (estilo > 0.5 && estilo < 1.5) { v = 9.0; if (l.y > cintura + 0.02 && l.z < vidro_z.x + 0.03 && l.z > vidro_z.w - 0.05) { if (l.z < para_brisa) discard; float w = larg * 0.86; v = max(abs(l.x) - w * 0.88, max(cintura + 0.07 - l.y, l.y - topo + 0.1)); if (lateral && abs(l.x) > w * 0.9) v = 9.0; } }
	if (estilo > 1.5) { if (l.z < vidro_z.w - 0.02 && !lateral && ln.y > 0.5 && abs(l.x) < larg - 0.13 && l.z > -rodas.x * 2.0 + 0.0) { if (l.z > rodas.y - 0.52) discard; } }
#ifdef VIDRO
	if (v > 0.012) discard; ALBEDO = vec3(0.05, 0.075, 0.08); ALPHA = 0.42; ROUGHNESS = 0.03; SPECULAR = 0.9;
#else
		if (r < 0.0 && abs(l.x) > 0.45 && l.y < 0.95) discard;
		if (v < 0.0) discard;
		float vinco = 1.0;
		if (lateral && l.y > 0.3 && l.y < cintura + 0.02) { float s = min(min(abs(l.z - porta_a), abs(l.z - porta_b)), min(abs(l.z - (porta_b - 0.86)), 9.0)); if (r < 0.05) s = 9.0; vinco = smoothstep(0.004, 0.011, s); }
		if (!lateral && ln.y > 0.4 && l.y < cintura + 0.12) vinco = min(vinco, smoothstep(0.004, 0.011, abs(abs(l.x) - 0.6)));
		float borracha = 1.0 - smoothstep(0.012, 0.018, v); float cima = smoothstep(jy1 + 0.02, jy1 + 0.035, l.y);
		vec3 c = mix(tinta, teto, cima); float saia = 1.0 - smoothstep(0.29, 0.3, l.y);
		c = mix(c, vec3(0.025), max(borracha, saia)); c *= mix(0.12, 1.0, vinco);
		ALBEDO = c; ROUGHNESS = mix(0.32, 0.7, max(borracha, saia)); CLEARCOAT = (1.0 - max(borracha, saia)); CLEARCOAT_ROUGHNESS = 0.04; SPECULAR = 0.5;
		if (!FRONT_FACING) { ALBEDO = vec3(0.09, 0.08, 0.075); ROUGHNESS = 0.95; CLEARCOAT = 0.0; }
#endif
}
