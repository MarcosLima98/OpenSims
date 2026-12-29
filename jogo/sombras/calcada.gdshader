shader_type spatial;
// Calçada de pedrinhas com desenho próprio: ramos de folhas que se encontram.
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform bool de_pe = false;
varying vec3 p;
vec2 sorte(vec2 q) { q = vec2(dot(q, vec2(127.1, 311.7)), dot(q, vec2(269.5, 183.3))); return fract(sin(q) * 43758.5453); }
float folha(vec2 q, float ang, vec2 t) { float c = cos(ang), s = sin(ang); q = mat2(vec2(c, -s), vec2(s, c)) * q; return length(vec2(q.x / t.x, q.y / (t.y * (1.0 - 0.55 * q.x / t.x)))) - 1.0; }
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 P = de_pe ? p.zx : p.xz; vec2 q = P * 24.0, i = floor(q), f = fract(q); float d1 = 9.0, d2 = 9.0; vec2 id = i;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); vec2 o = 0.5 + 0.32 * (sorte(i + g) - 0.5); vec2 r = abs(g + o - f); float d = max(r.x, r.y); if (d < d1) { d2 = d1; d1 = d; id = i + g; } else if (d < d2) d2 = d; }
	float junta = smoothstep(0.02, 0.11, d2 - d1), longe = clamp(-VERTEX.z / 26.0, 0.0, 1.0); junta = mix(junta, 0.9, longe);
	vec2 m = (id + 0.5) / 24.0; m = vec2(m.x, m.y - (de_pe ? NODE_POSITION_WORLD.x : NODE_POSITION_WORLD.z)) * 2.4; float px = mod(m.x, 2.4) - 1.2, pz = m.y;
	float linha = abs(pz - 0.24 * sin(m.x * TAU / 2.4)) - 0.035;
	float a = min(folha(vec2(px + 0.35, pz - 0.42), 0.7, vec2(0.34, 0.16)), folha(vec2(px - 0.35, pz + 0.42), 0.7, vec2(0.34, 0.16)));
	a = min(a, min(folha(vec2(px - 0.72, pz - 0.28), -0.8, vec2(0.26, 0.12)), folha(vec2(px + 0.72, pz + 0.28), -0.8, vec2(0.26, 0.12))));
	float escura = max(1.0 - step(0.0, linha), 1.0 - step(0.0, a));
	vec2 z = sorte(id + 7.0); vec3 c = mix(vec3(0.72, 0.68, 0.6), vec3(0.23, 0.22, 0.215), escura) * (0.82 + 0.3 * z.x) * (0.86 + 0.28 * texture(ruido, p.xz * 0.07).r);
	ALBEDO = mix(vec3(0.3, 0.27, 0.23), c, junta); ROUGHNESS = mix(0.95, 0.62, junta); AO = mix(0.55, 1.0, junta);
	vec2 inc = (z - 0.5) * 0.16 * (1.0 - longe); NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(inc.x, 1.0, inc.y)), 0.0)).xyz);
}
