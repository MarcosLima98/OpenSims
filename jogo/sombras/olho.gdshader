shader_type spatial;
// Olho com brilho de córnea e cor de íris ajustável.
uniform sampler2D olho_tex : source_color, filter_linear_mipmap;
uniform vec3 iris : source_color = vec3(0.36, 0.2, 0.1);
void fragment() { vec4 t = texture(olho_tex, UV); float s = max(t.r, max(t.g, t.b)) - min(t.r, min(t.g, t.b)); float l = dot(t.rgb, vec3(0.3, 0.59, 0.11)); ALBEDO = mix(t.rgb * 0.92, iris * (0.25 + l * 5.0), smoothstep(0.05, 0.16, s) * step(l, 0.45)); ROUGHNESS = 0.06; SPECULAR = 0.7; CLEARCOAT = 1.0; CLEARCOAT_ROUGHNESS = 0.02; ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.3; }
