shader_type spatial;
// Olho com íris viva, brilho de córnea e um ponto de luz que segue a câmera, para o olhar não apagar na sombra.
uniform sampler2D olho_tex : source_color, filter_linear_mipmap;
uniform vec3 iris : source_color = vec3(0.42, 0.23, 0.1);
void fragment() {
	vec2 c = UV.x > UV.y ? vec2(0.7044, 0.2972) : vec2(0.2884, 0.7093); vec2 d = UV - c; float dist = length(d);
	vec4 t = texture(olho_tex, c + d * mix(1.0 / 1.38, 1.0, smoothstep(0.12, 0.28, dist)));      // íris maior: menos branco em volta, olhar mais doce
	t.a = texture(olho_tex, UV).a; float s = max(t.r, max(t.g, t.b)) - min(t.r, min(t.g, t.b)); float l = dot(t.rgb, vec3(0.3, 0.59, 0.11)); float k = smoothstep(0.05, 0.16, s) * step(l, 0.45);
	vec3 branco = mix(vec3(dot(t.rgb, vec3(0.333))), t.rgb, 0.45) * mix(1.0, 0.72, smoothstep(0.14, 0.26, dist));      // o canto do olho fica na sombra
	ALBEDO = mix(branco, iris * (0.35 + l * 7.0), k); EMISSION = ALBEDO * 0.1;
	vec3 r = reflect(-VIEW, NORMAL); EMISSION += vec3(smoothstep(0.985, 0.995, dot(r, normalize(vec3(-0.35, 0.5, 0.8))))) * 0.9;
	ROUGHNESS = 0.06; SPECULAR = 0.7; CLEARCOAT = 1.0; CLEARCOAT_ROUGHNESS = 0.02; ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.3;
}
