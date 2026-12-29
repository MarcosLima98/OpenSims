shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled, shadows_disabled;
// Camadas finas por cima do cabelo: quebram a borda lisa em fios soltos ou em cachinhos.
uniform sampler2D fio : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 cor : source_color = vec3(0.16, 0.09, 0.06);
uniform float altura = 0.004;
uniform float camada = 0.5;      // 0 na raiz, 1 na ponta
uniform float cacho = 0.0;       // 0 fios lisos, 1 cachinhos
uniform vec2 malha = vec2(260.0, 40.0);
float acaso(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(acaso(i), acaso(i + vec2(1, 0)), f.x), mix(acaso(i + vec2(0, 1)), acaso(i + vec2(1, 1)), f.x), f.y); }
void vertex() { VERTEX += NORMAL * altura; }
void fragment() {
	if (texture(fio, UV).a < 0.4) discard;
	float n = mix(ruido(UV * malha), ruido(UV * malha.x * 0.55) * 0.65 + ruido(UV * malha.x * 1.2) * 0.35, cacho);
	if (n < mix(0.5, mix(0.66, 0.78, cacho), camada)) discard;
	vec3 c = max(cor, vec3(0.018, 0.013, 0.011)); ALBEDO = c * mix(0.6, 1.0, camada) * (0.8 + 0.4 * n); ROUGHNESS = 0.85; RIM = 0.4; RIM_TINT = 0.6; BACKLIGHT = c * 0.4;
}
