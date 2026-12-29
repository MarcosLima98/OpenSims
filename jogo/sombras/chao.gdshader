shader_type spatial;
render_mode diffuse_burley;
// Gramado: mistura de tons em várias escalas para não repetir.
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 claro : source_color = vec3(0.38, 0.46, 0.2);
uniform vec3 escuro : source_color = vec3(0.2, 0.3, 0.11);
uniform vec3 seco : source_color = vec3(0.58, 0.53, 0.3);
varying vec3 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float a = texture(ruido, p.xz * 0.013).r, b = texture(ruido, p.xz * 0.11 + 0.3).r, c = texture(ruido, p.xz * 0.9).r, d = texture(ruido, p.xz * 3.7).r;
	vec3 k = mix(escuro, claro, clamp(a * 0.5 + b * 0.5 + (c - 0.5) * 0.7 + (d - 0.5) * 0.6, 0.0, 1.0));
	ALBEDO = mix(k, seco, smoothstep(0.62, 0.85, b) * 0.35); ROUGHNESS = 0.95; SPECULAR = 0.2;
}
