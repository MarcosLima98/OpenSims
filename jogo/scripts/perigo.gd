class_name Perigo
## Desenho do que acontece com a casa: sujeira, fogo, faísca de aparelho com defeito e o alarme.
static func _ponto(cor: Color, tam: float, brilha: bool) -> QuadMesh:
	var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.0, 0.5); g.width = 64; g.height = 64; g.gradient = Gradient.new(); g.gradient.set_color(0, Color.WHITE); g.gradient.set_color(1, Color(1, 1, 1, 0))
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; m.albedo_texture = g; m.albedo_color = cor
	if brilha: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var q := QuadMesh.new(); q.size = Vector2(tam, tam); q.material = m; return q

static func _nuvem(q: QuadMesh, n: int, vida: float, raio: float, vel: Vector2, cores: Gradient, curva: Array) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.mesh = q; p.amount = n; p.lifetime = vida; p.preprocess = vida; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = raio; p.direction = Vector3.UP; p.spread = 12; p.gravity = Vector3.ZERO; p.initial_velocity_min = vel.x; p.initial_velocity_max = vel.y; p.color_ramp = cores; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var c := Curve.new(); for i in curva.size(): c.add_point(Vector2(i / float(curva.size() - 1), curva[i]))
	p.scale_amount_curve = c; return p

static func _cores(l: Array) -> Gradient: var g := Gradient.new(); g.offsets = PackedFloat32Array(range(l.size()).map(func(i): return i / float(l.size() - 1))); g.colors = PackedColorArray(l); return g

static func fogo() -> Node3D:
	var g := Node3D.new(); var f := _nuvem(_ponto(Color.WHITE, 0.34, false), 60, 0.75, 0.24, Vector2(0.9, 1.6), _cores([Color(1.6, 1.0, 0.35, 0.95), Color(1.7, 0.62, 0.12, 0.9), Color(1.1, 0.2, 0.04, 0.7), Color(0.3, 0.06, 0.02, 0)]), [0.7, 1.0, 0.65, 0.15]); f.position.y = 0.16; g.add_child(f)
	var b := _nuvem(_ponto(Color.WHITE, 0.4, true), 14, 0.5, 0.16, Vector2(0.6, 1.0), _cores([Color(1.8, 1.4, 0.7), Color(1.4, 0.7, 0.2, 0)]), [0.8, 0.5]); b.position.y = 0.12; g.add_child(b)
	var l := OmniLight3D.new(); l.light_color = Color("ff8a3a"); l.light_energy = 1.6; l.omni_range = 3.2; l.position.y = 0.8; g.add_child(l)
	var s := _nuvem(_ponto(Color.WHITE, 0.6, false), 12, 2.4, 0.15, Vector2(0.7, 1.0), _cores([Color(0.2, 0.19, 0.18, 0), Color(0.2, 0.19, 0.18, 0.34), Color(0.3, 0.29, 0.28, 0)]), [0.5, 1.2, 2.2]); s.position.y = 0.7; g.add_child(s)
	var m := Malha.new(); var r := RandomNumberGenerator.new(); r.seed = 8
	for i in 5: var a := i * TAU / 5; m.caixa("cor:241c18", Vector3.ZERO, Vector3(0.34, 0.07, 0.08), 0.02, 0, Transform3D(Basis(Vector3.UP, a + r.randf()), Vector3(cos(a) * 0.14, 0.05, sin(a) * 0.14)))
	g.add_child(m.no("brasa")); return g

static func sujeira(tipo: int) -> Node3D:
	var m := Malha.new(); var r := RandomNumberGenerator.new(); r.seed = 31 + tipo; var mat: String = ["cor:7b6248", "agua:7fa6ad", "cor:39342f"][clampi(tipo, 0, 2)]
	for i in 7 if tipo != 1 else 3:
		var a := r.randf() * TAU; var d := r.randf() * (0.26 if tipo != 1 else 0.14); var t := r.randf_range(0.07, 0.17) if tipo != 1 else r.randf_range(0.2, 0.3)
		m.torno(mat, [Vector2(0, 0.012 + i * 0.0006), Vector2(t * 0.85, 0.012 + i * 0.0006), Vector2(t, 0.002)], Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(1, 1, r.randf_range(0.55, 1.0))), Vector3(cos(a) * d, 0, sin(a) * d)), 18)
	if tipo != 1: for i in 16: var a := r.randf() * TAU; var d := r.randf() * 0.4; m.caixa(mat, Vector3.ZERO, Vector3(0.03, 0.02, 0.022) * r.randf_range(0.6, 1.5), 0.004, -1, Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * d, 0.012, sin(a) * d)))
	return m.no("sujeira", false)

## Faísca e fumaça por cima do aparelho.
static func defeito(alt: float) -> Node3D:
	var g := Node3D.new(); var f := _nuvem(_ponto(Color.WHITE, 0.07, true), 10, 0.5, 0.12, Vector2(0.8, 1.8), _cores([Color("fff3b0"), Color("ffb52e"), Color(1, 0.4, 0.1, 0)]), [1.0, 0.7, 0.3]); f.explosiveness = 0.85; f.spread = 60; f.gravity = Vector3(0, -4, 0); f.position.y = alt * 0.75; g.add_child(f)
	var s := _nuvem(_ponto(Color.WHITE, 0.3, false), 8, 2.0, 0.08, Vector2(0.3, 0.5), _cores([Color(0.3, 0.3, 0.3, 0), Color(0.3, 0.3, 0.3, 0.4), Color(0.4, 0.4, 0.4, 0)]), [0.6, 1.2, 2.0]); s.position.y = alt * 0.9; g.add_child(s); return g

static func alarme(h: String) -> Node3D:
	var m := Malha.new(); m.torno("grafite", [Vector2(0, 0), Vector2(0.17, 0), Vector2(0.17, 0.03), Vector2(0.03, 0.05), Vector2(0.03, 0.92), Vector2(0, 0.92)], Transform3D.IDENTITY, 24)
	m.caixa("esmalte", Vector3(0, 1.06, 0), Vector3(0.3, 0.38, 0.1), 0.03, 1); m.caixa("cor:" + h, Vector3(0, 1.13, 0.05), Vector3(0.2, 0.12, 0.012), 0.004, 0); for x in 3: for y in 2: m.caixa("grafite", Vector3((x - 1) * 0.06, 1.0 - y * 0.05, 0.053), Vector3(0.035, 0.028, 0.012), 0.004)
	m.torno("luz2:d8401a", [Vector2(0.045, 0), Vector2(0.045, 0.03), Vector2(0.03, 0.06), Vector2(0, 0.068)], Transform3D(Basis.IDENTITY, Vector3(0, 1.25, 0)), 18); return m.no("alarme")
