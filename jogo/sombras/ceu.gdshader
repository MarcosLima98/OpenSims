shader_type sky;
// Céu próprio: gradiente quente no horizonte, nuvens macias iluminadas pelo sol e estrelas à noite.
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 zenite : source_color = vec3(0.16, 0.38, 0.66);
uniform vec3 meio : source_color = vec3(0.5, 0.7, 0.84);
uniform vec3 horizonte : source_color = vec3(0.93, 0.87, 0.74);
uniform vec3 chao : source_color = vec3(0.42, 0.42, 0.3);
uniform float energia = 1.0;
uniform float noite = 0.0;
void sky() {
	vec3 d = EYEDIR; float y = max(d.y, 0.0);
	vec3 c = mix(horizonte, meio, smoothstep(0.0, 0.16, y)); c = mix(c, zenite, smoothstep(0.1, 0.75, y));
	float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
	c += LIGHT0_COLOR * (pow(s, 9.0) * 0.12 + pow(s, 90.0) * 0.25);
	if (!AT_CUBEMAP_PASS || true) {
		vec2 q = d.xz / (y + 0.16) * 0.055 + TIME * 0.0004;
		float n = texture(ruido, q).r * 0.62 + texture(ruido, q * 3.1 + 0.2).r * 0.26 + texture(ruido, q * 9.0).r * 0.12;
		float n2 = texture(ruido, q + LIGHT0_DIRECTION.xz * 0.012).r * 0.62 + texture(ruido, q * 3.1 + 0.2 + LIGHT0_DIRECTION.xz * 0.03).r * 0.38;
		float k = smoothstep(0.53, 0.72, n) * smoothstep(0.015, 0.14, y); float luz = clamp(0.72 + (n - n2) * 3.0, 0.5, 1.1);
		c = mix(c, mix(vec3(0.62, 0.68, 0.76), vec3(1.05, 1.0, 0.93), luz) * mix(1.0, 0.12, noite), k * 0.88);
	}
	c = mix(c, chao, smoothstep(0.0, -0.05, d.y));
	if (!AT_CUBEMAP_PASS) c += LIGHT0_COLOR * LIGHT0_ENERGY * smoothstep(0.9996, 0.99985, s) * 6.0;
	COLOR = c * energia;
}
