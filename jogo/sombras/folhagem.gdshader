shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Folhas de grama e copas: luz atravessa a folha e o vento balança de leve.
uniform sampler2D folha : source_color, filter_linear_mipmap;
uniform bool tem_folha = false;
uniform vec3 base : source_color = vec3(0.18, 0.28, 0.1);
uniform vec3 ponta : source_color = vec3(0.5, 0.6, 0.24);
uniform float vento = 0.06;
uniform float altura = 1.0;
varying float h; varying vec3 tom;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	h = tem_folha ? 0.5 : clamp(VERTEX.y / altura, 0.0, 1.0); tom = COLOR.rgb;
	float f = sin(TIME * 1.4 + w.x * 0.5 + w.z * 0.35) + 0.5 * sin(TIME * 3.1 + w.x * 1.7 + w.z);
	VERTEX.x += f * vento * (tem_folha ? 0.5 : h * h); VERTEX.z += f * vento * 0.6 * (tem_folha ? 0.5 : h * h);
}
void fragment() {
	vec3 c = mix(base, ponta, h) * tom;
	if (tem_folha) { vec4 t = texture(folha, UV); c = t.rgb * tom; ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.42; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(folha, 0)); }
	ALBEDO = c; ROUGHNESS = 0.7; SPECULAR = 0.25; BACKLIGHT = c * 0.55;
	if (!FRONT_FACING && tem_folha) NORMAL = -NORMAL;
}
