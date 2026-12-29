shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 fundo : source_color = vec3(0.16, 0.4, 0.42);
varying vec3 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(vec2 q) { return texture(ruido, q * 0.13 + TIME * 0.008).r + texture(ruido, q * 0.31 - TIME * 0.013).r * 0.5; }
void fragment() {
	float e = 0.08, a = h(p.xz), b = h(p.xz + vec2(e, 0.0)), c = h(p.xz + vec2(0.0, e));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3((a - b) * 0.9, 1.0, (a - c) * 0.9)), 0.0)).xyz);
	ALBEDO = fundo * (0.7 + 0.5 * a); ROUGHNESS = 0.06; SPECULAR = 0.7; METALLIC = 0.1;
}
