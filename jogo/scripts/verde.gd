class_name Verde
## Gramado, árvores e arbustos feitos em código.
static var _ruido: NoiseTexture2D
static func ruido() -> NoiseTexture2D:
	if not _ruido:
		_ruido = NoiseTexture2D.new(); _ruido.width = 512; _ruido.height = 512; _ruido.seamless = true; _ruido.generate_mipmaps = true
		var n := FastNoiseLite.new(); n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; n.frequency = 0.012; n.fractal_octaves = 5; _ruido.noise = n
	return _ruido

static func gramado(tam: Vector2, livre: Callable, dens: int, centro := Vector3.ZERO, sem := 5, morro := Callable()) -> MultiMeshInstance3D:
	var r := RandomNumberGenerator.new(); r.seed = sem
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:                                  # um tufo com cinco lâminas curvas
		var a := k * 1.256 + 0.3; var b := Vector3(cos(a), 0, sin(a)) * 0.035; var l := Vector3(-sin(a), 0, cos(a)) * 0.0075; var hh := 0.075 + 0.02 * (k % 3); var f := Vector3(cos(a * 1.7), 0, sin(a * 1.7)) * 0.05
		var p := [b - l, b + l, b + f * 0.35 + Vector3(0, hh * 0.55, 0) - l * 0.8, b + f * 0.35 + Vector3(0, hh * 0.55, 0) + l * 0.8, b + f + Vector3(0, hh, 0)]
		for t in [[0, 1, 2], [1, 3, 2], [2, 3, 4]]:
			for i in t: s.set_normal((Vector3.UP + b * 6.0).normalized()); s.add_vertex(p[i])
	var m := s.commit(); var mt := ShaderMaterial.new(); mt.shader = load("res://sombras/folhagem.gdshader"); mt.set_shader_parameter("altura", 0.11); mt.set_shader_parameter("vento", 0.018); mt.set_shader_parameter("base", Color("3d5220")); mt.set_shader_parameter("ponta", Color("8ba048")); m.surface_set_material(0, mt)
	var ts: Array[Transform3D] = []
	for i in dens:
		var p := centro + Vector3(r.randf_range(-tam.x, tam.x) / 2, 0, r.randf_range(-tam.y, tam.y) / 2)
		if morro.is_valid(): p.y = morro.call(p.x, p.z)
		if livre.call(p): ts.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.7, 1.3)), p))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = m; mm.instance_count = ts.size()
	for i in ts.size(): mm.set_instance_transform(i, ts[i]); var v := r.randf_range(0.8, 1.15); mm.set_instance_color(i, Color(v * r.randf_range(0.95, 1.12), v, v * 0.9))
	var no := MultiMeshInstance3D.new(); no.multimesh = mm; no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; no.visibility_range_end = 60.0; no.visibility_range_end_margin = 8.0; no.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF; return no

## Textura de um raminho com várias folhas, desenhada pixel a pixel.
static var _ramos := {}
static func ramo(cor: Color, larga := 0.34, flor := false) -> ImageTexture:
	var k := "%s%s%s" % [cor, larga, flor]
	if _ramos.has(k): return _ramos[k]
	var N := 256; var img := Image.create(N, N, false, Image.FORMAT_RGBA8); img.fill(Color(cor.r * 0.6, cor.g * 0.6, cor.b * 0.6, 0)); var r := RandomNumberGenerator.new(); r.seed = 9
	var fs := []
	for i in 34: var a := i * 2.39996; var d := sqrt((i + 0.6) / 34.0) * 0.36; fs.append([Vector2(0.5 + cos(a) * d, 0.5 + sin(a) * d), a + r.randf_range(-0.6, 0.6), r.randf_range(0.085, 0.13), r.randf_range(0.72, 1.18)])
	for y in N: for x in N:
		var p := Vector2(x + 0.5, y + 0.5) / N
		for f in fs:
			var q: Vector2 = (p - f[0]).rotated(-f[1]) / f[2]
			if absf(q.x) > 1.0: continue
			var w := larga * (1.0 - q.x * q.x) * (1.15 - 0.4 * q.x) if not flor else 0.8 * sqrt(1.0 - q.x * q.x)
			if absf(q.y) < w:
				var nerv := 1.0 - 0.22 * smoothstep(0.07, 0.0, absf(q.y)) if not flor else 1.0
				var c: Color = cor * float(f[3]) * (0.86 + 0.2 * absf(q.y) / w) * nerv; img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	img.generate_mipmaps(); var t := ImageTexture.create_from_image(img); _ramos[k] = t; return t

static func _mat_copa(cor: Color, larga: float, flor: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://sombras/folhagem.gdshader"); m.set_shader_parameter("tem_folha", true); m.set_shader_parameter("folha", ramo(cor, larga, flor)); m.set_shader_parameter("vento", 0.035); return m

static func arvore(sem: int, alt := 6.0, cor := Color("5d7f35"), flor := Color.TRANSPARENT, aberta := 1.0, fruta := false) -> Node3D:
	var r := RandomNumberGenerator.new(); r.seed = sem; var no := Node3D.new(); var m := Malha.new(); var pontas := []
	var cresce := func(eu: Callable, p: Vector3, d: Vector3, comp: float, raio: float, n: int) -> void:
		var an := []; var pts := [p]; var q := p; var dd := d
		for i in 6: dd = (dd + Vector3(r.randf_range(-0.14, 0.14), 0.05, r.randf_range(-0.14, 0.14))).normalized(); q += dd * comp / 6; pts.append(q)
		for i in 7:
			var dir: Vector3 = (pts[mini(i + 1, 6)] - pts[maxi(i - 1, 0)]).normalized(); var u := dir.cross(Vector3(0.3, 0.1, 0.95)).normalized(); var v := dir.cross(u); var rr := lerpf(raio, raio * 0.62, i / 6.0) * (1.35 if n == 4 and i == 0 else 1.0); var a := []
			for k in 9: a.append(pts[i] + (u * cos(k * TAU / 9) + v * sin(k * TAU / 9)) * rr * (1.0 + 0.1 * sin(k * 2.0 + i)))
			an.append(a)
		m.casca("tronco", an)
		if n <= 2: pontas.append(q)
		if n <= 1: pontas.append(pts[3]); return
		var f := 3 if n > 2 else 2 + r.randi() % 2; var g := r.randf() * TAU
		for i in f:
			var az := g + i * TAU / f + r.randf_range(-0.3, 0.3); var inc := r.randf_range(0.55, 0.85) * aberta
			var nd := (dd * cos(inc) + Vector3(cos(az), 0.12, sin(az)) * sin(inc)).normalized(); eu.call(eu, q, nd, comp * r.randf_range(0.62, 0.8), raio * 0.6, n - 1)
	cresce.call(cresce, Vector3.ZERO, Vector3.UP, alt * 0.34, alt * 0.03, 4)
	no.add_child(m.no("tronco"))
	var cm := Vector3.ZERO
	for p: Vector3 in pontas: cm += p / pontas.size()
	var ts := []
	for p: Vector3 in pontas:
		for i in 9: ts.append(p + Vector3(r.randfn(0, 1), r.randfn(0, 0.7), r.randfn(0, 1)) * alt * 0.052)
	no.add_child(_cartas(ts, cm, alt * 0.15, r, _mat_copa(cor, 0.34, false)))
	if fruta:
		var fm := Malha.new()
		for p: Vector3 in ts: if r.randf() < 0.28: var q := cm + (p - cm) * 1.12 - Vector3(0, 0.06, 0); fm.torno("verniz:" + flor.to_html(false), [Vector2(0, -0.04), Vector2(0.034, -0.02), Vector2(0.036, 0.012), Vector2(0, 0.03)], Transform3D(Basis.IDENTITY, q), 7)
		no.add_child(fm.no("frutas"))
	elif flor.a > 0: no.add_child(_cartas(ts.filter(func(_p): return r.randf() < 0.5), cm, alt * 0.11, r, _mat_copa(flor, 0.6, true)))
	return no

static func _cartas(ts: Array, cm: Vector3, tam: float, r: RandomNumberGenerator, mt: Material) -> MeshInstance3D:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var baixo := INF; var cima := -INF
	for p: Vector3 in ts: baixo = minf(baixo, p.y); cima = maxf(cima, p.y)
	for p: Vector3 in ts:
		var b := Basis.from_euler(Vector3(r.randf_range(-0.9, 0.9), r.randf() * TAU, r.randf() * TAU)); var t := tam * r.randf_range(0.75, 1.25); var n := ((p - cm) * Vector3(1, 1.2, 1)).normalized()
		var luz := lerpf(0.62, 1.12, (p.y - baixo) / maxf(cima - baixo, 0.01)) * r.randf_range(0.88, 1.1); s.set_color(Color(luz * r.randf_range(0.94, 1.1), luz, luz * 0.92))
		for q in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
			s.set_normal((n + b * Vector3(q[0], q[1], 0) * 0.3).normalized()); s.set_uv(Vector2(q[0], q[1]) * 0.5 + Vector2(0.5, 0.5)); s.add_vertex(p + b * Vector3(q[0], q[1], 0.15 * (q[0] * q[1])) * t / 2)
	var i := MeshInstance3D.new(); i.mesh = s.commit(); i.mesh.surface_set_material(0, mt); return i

static func arbusto(sem: int, tam := Vector3(1, 0.8, 0.8), cor := Color("4f7434"), flor := Color.TRANSPARENT) -> Node3D:
	var r := RandomNumberGenerator.new(); r.seed = sem; var no := Node3D.new(); var ts := []
	for i in int(260 * tam.x * maxf(tam.y, tam.z) + 40):
		var v := Vector3(r.randfn(0, 1), r.randfn(0, 1), r.randfn(0, 1)).normalized() * pow(r.randf_range(0.45, 1.0), 0.5); ts.append(Vector3(v.x * tam.x / 2, (v.y * 0.5 + 0.5) * tam.y, v.z * tam.z / 2))
	no.add_child(_cartas(ts, Vector3(0, tam.y * 0.35, 0), 0.24, r, _mat_copa(cor, 0.4, false)))
	if flor.a > 0: no.add_child(_cartas(ts.filter(func(p): return r.randf() < 0.22 and p.y > tam.y * 0.4), Vector3(0, tam.y * 0.35, 0), 0.17, r, _mat_copa(flor, 0.6, true)))
	return no

static func palmeira() -> Node3D:
	var m := Malha.new(); var pts := []
	for i in 12: var t := i / 11.0; pts.append(Vector3(sin(t * 1.4) * 0.32, t * 4.0, 0))
	var an := []
	for i in 23:
		var t := i / 22.0; var c := Vector3(sin(t * 1.4) * 0.32, t * 4.0, 0); var r := lerpf(0.15, 0.085, t) * (1.0 + 0.09 * (i % 2)) * (1.5 if i == 0 else 1.0); var a := []
		for k in 12: a.append(c + Vector3(cos(k * TAU / 12) * r, 0, sin(k * TAU / 12) * r))
		an.append(a)
	m.casca("tronco", an); var topo: Vector3 = pts[-1]; var f := "folha:5c8740"
	for i in 5: m.torno("mad:8a5a30", [Vector2(0, -0.1), Vector2(0.08, -0.05), Vector2(0.09, 0.03), Vector2(0.05, 0.1), Vector2(0, 0.11)], Transform3D(Basis.IDENTITY, topo + Vector3(cos(i * 1.26) * 0.15, -0.12, sin(i * 1.26) * 0.15)), 12)
	for k in 15:                                          # folha com folíolos dos dois lados
		var a := k * 2.4; var sobe := 0.75 - (k % 4) * 0.33; var p := topo; var g := sobe; var d := Vector3(cos(a), 0, sin(a)); var l := d.cross(Vector3.UP); var nerv := [p]
		for i in 14:
			var q := p + (d * cos(g) + Vector3.UP * sin(g)) * 0.135; var w := 0.42 * sin(PI * pow((i + 1) / 15.5, 0.75))
			for s in [-1.0, 1.0]:
				var ponta: Vector3 = q + l * s * w + d * 0.16 - Vector3.UP * w * 0.45; var n: Vector3 = (Vector3.UP + l * s * 0.3).normalized()
				m.tri(f, [p, q, ponta], [n, n, n], [Vector2.ZERO, Vector2(0, 0.1), Vector2(0.3, 0.1)])
			p = q; g -= 0.135; nerv.append(p)
		m.tubo("folha:7f9a4c", nerv, 0.011, 4)
	var n := Node3D.new(); n.add_child(m.no("palmeira")); return n
