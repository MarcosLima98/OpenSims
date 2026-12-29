shader_type spatial;
render_mode diffuse_burley;
// Gramado: mistura de tons em várias escalas para não repetir.
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 claro : source_color = vec3(0.38, 0.46, 0.2);
uniform vec3 escuro : source_color = vec3(0.2, 0.3, 0.11);
uniform vec3 seco : source_color = vec3(0.58, 0.53, 0.3);
uniform vec4 buracos[8];              // retângulos x0, z0, x1, z1 onde o chão se abre para o porão
uniform sampler2D mascara : filter_nearest, repeat_disable, hint_default_black;   // quadrados com relevo, que têm malha própria
uniform vec2 tamanho = vec2(160.0, 100.0);
varying vec3 p;
varying float ladeira;
void vertex() { ladeira = smoothstep(0.01, 0.12, 1.0 - NORMAL.y); p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	for (int i = 0; i < 8; i++) if (p.x > buracos[i].x && p.z > buracos[i].y && p.x < buracos[i].z && p.z < buracos[i].w) discard;
	if (texture(mascara, p.xz / tamanho).r > 0.5) discard;
	float a = texture(ruido, p.xz * 0.013).r, b = texture(ruido, p.xz * 0.11 + 0.3).r, c = texture(ruido, p.xz * 0.9).r, d = texture(ruido, p.xz * 3.7).r;
	vec3 k = mix(escuro, claro, clamp(a * 0.5 + b * 0.5 + (c - 0.5) * 0.7 + (d - 0.5) * 0.6, 0.0, 1.0));
	k = mix(k, vec3(0.23, 0.16, 0.08), ladeira * (0.35 + 0.4 * d));      // na encosta aparece um pouco de terra
	ALBEDO = mix(k, seco, smoothstep(0.62, 0.85, b) * 0.35); ROUGHNESS = 0.95; SPECULAR = 0.2;
}
