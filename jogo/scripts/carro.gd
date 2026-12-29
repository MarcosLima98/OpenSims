class_name Carro extends Node3D
## "Joaninha": compacto de linhas próprias, arredondado, em dois tons. A frente olha para +z.
const EIXO := 1.17; const RAIO := 0.315
var rodas: Array[Node3D] = []; var vel = 0.0

static func _s(pts: Array, z: float) -> float:            # curva suave por pontos [z, valor], z decrescente
	for i in pts.size() - 1:
		if z <= pts[i][0] and z >= pts[i + 1][0]:
			var t: float = (pts[i][0] - z) / (pts[i][0] - pts[i + 1][0]); var a: Array = pts[maxi(i - 1, 0)]; var d: Array = pts[mini(i + 2, pts.size() - 1)]
			return cubic_interpolate(pts[i][1], pts[i + 1][1], a[1], d[1], t)
	return pts[0][1] if z > pts[0][0] else pts[-1][1]

var forma := {}; var eixo = EIXO; var raio = RAIO; var assentos: Array[Vector3] = []

## Qualquer carro do catálogo ou de um mod, a partir das medidas da forma.
func do_catalogo(d: Dictionary, cor: Color) -> Carro:
	forma = d.forma; var L: float = forma.comp / 2.0; var W: float = forma.larg / 2.0; eixo = L * 0.62; raio = clampf(forma.get("roda", 0.33), 0.27, 0.4) * 0.95
	var cint: float = 0.27 + forma.corpo + 0.06; var tp: float = cint + forma.teto + 0.02; var c0: float = forma.cabine[0] * L; var c1: float = forma.cabine[1] * L; var red: float = forma.get("redondo", 0.1); var est: String = forma.estilo
	var ponta = cint - 0.3 - red * 0.35; var capo = cint - 0.05; var tras = cint - 0.02 if est != "fechado" or c0 > -L * 0.6 else cint
	var topo = [[L, 0.5], [L - 0.05, ponta], [L - 0.25, lerpf(ponta, capo, 0.72)], [maxf(c1 + 0.3, L * 0.62), capo], [c1 + 0.12, cint + 0.02], [c1 - 0.3, lerpf(cint, tp, 0.74)], [c1 - 0.55, tp - 0.03], [(c0 + c1) / 2 - 0.1, tp]]
	if c0 < -L * 0.72: topo += [[c0 + 0.3, tp - 0.04], [c0 + 0.12, lerpf(cint, tp, 0.7)], [c0, lerpf(cint, tp, 0.25)], [-L + 0.06, ponta + 0.05], [-L, 0.5]]
	else: topo += [[c0 + 0.42, tp - 0.03], [c0 + 0.16, lerpf(cint, tp, 0.62)], [c0 - 0.06, tras + 0.02], [-L + 0.3, tras - 0.04], [-L + 0.05, ponta + 0.06], [-L, 0.5]]
	var meia = [[L, W * 0.6], [L - 0.06, W * (0.82 - red * 0.6)], [L - 0.25, W * 0.93], [L * 0.6, W * 0.985], [0.2, W], [-0.4, W], [-L * 0.6, W * 0.985], [-L + 0.25, W * 0.94], [-L + 0.06, W * (0.84 - red * 0.6)], [-L, W * 0.6]]
	var baixo = [[L, 0.42], [L - 0.1, 0.29], [L - 0.45, 0.23], [-L + 0.45, 0.23], [-L + 0.1, 0.29], [-L, 0.42]]
	for i in int(d.lugares): assentos.append(Vector3(-0.36 if i % 2 else 0.36, 0, c1 - 0.78 - (i / 2) * 0.8))
	return _montar(cor, Color("efe4cd") if est == "fechado" and red > 0.12 else cor, _casco_de(topo, meia, baixo, cint, L, tp), {"rodas": Vector4(eixo, -eixo, raio, raio + 0.055), "cintura": cint, "topo": tp, "porta_a": c1 - 0.06, "porta_b": maxf((c0 + c1) / 2 - 0.12, c1 - 1.05), "vidro_z": Vector4(c1 + 0.12, c1 - 0.5, c0 + 0.42, c0 + 0.02), "estilo": {"fechado": 0.0, "aberto": 1.0, "cacamba": 2.0}[est], "para_brisa": c1 - 0.42, "larg": W}, L, W, cint, d)

func _casco_de(topo: Array, meia: Array, baixo: Array, cint0: float, L: float, tp: float) -> Malha:
	var an = []; var N = 84; var M = 56
	for i in N + 1:
		var t = cos(PI * i / N); var z = L * signf(t) * pow(absf(t), 0.92); var yt = _s(topo, z); var w = _s(meia, z); var yb = _s(baixo, z); var cint = minf(cint0, yt - 0.05); var cab = clampf((yt - cint0 - 0.05) / maxf(tp - cint0 - 0.08, 0.1), 0, 1); var wt = w * lerpf(0.9, 0.76, cab); var a = []
		for k in M:
			var g = TAU * k / M; var c = cos(g); var s = sin(g); var x: float; var y: float
			if s >= 0: y = cint + (yt - cint) * pow(s, lerpf(0.62, 0.36, cab)); x = signf(c) * pow(absf(c), lerpf(0.5, 0.3, cab)) * lerpf(w, wt, smoothstep(0, 1, clampf((y - cint) / maxf(yt - cint, 0.01), 0, 1)))
			else: y = cint - (cint - yb) * pow(absf(s), 0.62); x = signf(c) * pow(absf(c), 0.34) * w * lerpf(1.0, 0.9, pow(absf(s), 2.2)); x *= 1.0 + 0.02 * exp(-pow((y - cint0 * 0.7) / 0.13, 2.0))
			a.append(Vector3(x, y, z))
		an.append(a)
	var m = Malha.new(); m.casca("lataria", an); return m

func _montar(cor: Color, teto: Color, casca_: Malha, par: Dictionary, L: float, W: float, cint: float, d: Dictionary) -> Carro:
	var i = casca_.no("casco"); var mt = ShaderMaterial.new(); mt.shader = load("res://sombras/lataria.gdshader"); par.tinta = cor; par.teto = teto
	for k in par: mt.set_shader_parameter(k, par[k])
	i.mesh.surface_set_material(0, mt); add_child(i); var v = MeshInstance3D.new(); v.mesh = i.mesh; v.scale = Vector3(0.988, 0.994, 0.992); var mv = ShaderMaterial.new()
	if not vidraca: vidraca = Shader.new(); vidraca.code = (mt.shader as Shader).code.replace("//VIDRO", "#define VIDRO")
	mv.shader = vidraca; for k in par: mv.set_shader_parameter(k, par[k])
	v.material_override = mv; v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(v)
	var m = Malha.new(); var c1: float = d.forma.cabine[1] * L; var est: String = d.forma.estilo; var liso = "verniz:" + cor.to_html(false); var yf = cint - 0.2
	for s in [-1.0, 1.0]:
		for e in [1.0, -1.0]:
			var an = []
			for x in [W * 0.5, W * 0.985]: an.append(range(21).map(func(k): var g: float = PI * k / 20.0; return Vector3(s * x, raio + sin(g) * (raio + 0.06), e * eixo + cos(g) * (raio + 0.06))))
			m.casca("borracha", an, false)
		var tf = Transform3D(Basis(Vector3.RIGHT, PI / 2 - 0.12), Vector3(s * W * 0.66, yf, L - 0.17)); m.torno("aco", [Vector2(0.0, -0.08), Vector2(0.125, -0.08), Vector2(0.13, 0.05), Vector2(0.12, 0.07), Vector2(0.106, 0.064), Vector2(0.1, 0.04), Vector2(0, 0.02)], tf, 28); m.torno("luz1:fff0cc", [Vector2(0.102, 0.045), Vector2(0.075, 0.066), Vector2(0.04, 0.077), Vector2(0, 0.08)], tf, 20)
		m.torno("lanterna", [Vector2(0.0, -0.06), Vector2(0.07, -0.06), Vector2(0.073, 0.03), Vector2(0.055, 0.05), Vector2(0, 0.056)], Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(s * W * 0.72, yf + 0.02, -L + 0.13)), 18, Vector2(0.85, 1.6))
		m.casca(liso, _elipse(Vector3(s * (W + 0.1), cint + 0.1, c1 - 0.1), Vector3(0.09, 0.058, 0.045))); m.tubo("grafite", [Vector3(s * (W - 0.03), cint + 0.03, c1 - 0.08), Vector3(s * (W + 0.07), cint + 0.08, c1 - 0.09)], 0.013); m.caixa("aco", Vector3(s * (W + 0.008), cint - 0.12, maxf(c1 - 0.85, 0.02 - L * 0.3)), Vector3(0.022, 0.024, 0.15), 0.01)
	for e in [1.0, -1.0]:
		m.tubo("aco", range(15).map(func(k): var g: float = lerpf(-1.12, 1.12, k / 14.0); return Vector3(sin(g) * W * 0.93, 0.43, e * (L - 0.53 + cos(g) * 0.57))), 0.04, 10); m.caixa("papel", Vector3(0, 0.45, e * (L + 0.085)), Vector3(0.36, 0.115, 0.012), 0.004)
	for k in 5: m.caixa("aco", Vector3(0, yf - 0.1 + k * 0.03, L - 0.03 - k * 0.005), Vector3(W * 0.6 - absf(k - 2) * 0.05, 0.011, 0.03), 0.004)
	m.caixa("grafite", Vector3(0, 0.33, -0.05), Vector3(W * 1.75, 0.06, L * 1.5), 0.01); m.caixa("grafite", Vector3(0, cint - 0.03, c1 - 0.08), Vector3(W * 1.72, 0.2, 0.26), 0.05)
	for q in assentos: m.caixa("couro", Vector3(q.x, 0.5, q.z), Vector3(0.5, 0.18, 0.5), 0.06); m.caixa("couro", Vector3(q.x, 0.8, q.z - 0.3), Vector3(0.48, 0.52, 0.13), 0.06); m.caixa("couro", Vector3(q.x, 1.1, q.z - 0.32), Vector3(0.26, 0.13, 0.09), 0.04)
	if assentos: m.tubo("preto", range(25).map(func(k): return Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0.36, cint + 0.04, assentos[0].z + 0.42)) * Vector3(cos(k * TAU / 24) * 0.17, sin(k * TAU / 24) * 0.17, 0)), 0.013, 8)
	if est == "cacamba":
		var z0: float = -eixo - 0.52; var z1: float = d.forma.cabine[0] * L; var fz = (z0 + z1) / 2; m.caixa("mad:7a4f35", Vector3(0, cint - 0.3, fz), Vector3(W * 1.76, 0.04, absf(z1 - z0)), 0.004)
		for s in [-1, 1]: m.caixa(liso, Vector3(s * (W - 0.13), cint - 0.15, fz), Vector3(0.03, 0.3, absf(z1 - z0)), 0.004); m.caixa(liso, Vector3(0, cint - 0.15, z0 if s < 0 else z1 - 0.02), Vector3(W * 1.76, 0.3, 0.03), 0.004)
	add_child(m.no("detalhes")); if d.has("enfeites"): add_child(Objetos.de_mod(d.enfeites, cor))
	for s in [-1.0, 1.0]: for e in [1.0, -1.0]: var p = Node3D.new(); var r = _roda(s, raio); p.position = Vector3(s * (W - 0.1), raio, e * eixo); p.add_child(r); add_child(p); rodas.append(r)
	return self
static var vidraca: Shader

func casco() -> Malha:
	var topo = [[1.86, 0.52], [1.8, 0.66], [1.62, 0.79], [1.2, 0.89], [0.86, 0.94], [0.72, 0.99], [0.34, 1.29], [0.08, 1.41], [-0.35, 1.45], [-0.85, 1.415], [-1.2, 1.3], [-1.52, 1.0], [-1.7, 0.86], [-1.8, 0.68], [-1.86, 0.52]]
	var meia = [[1.86, 0.5], [1.8, 0.62], [1.62, 0.745], [1.2, 0.81], [0.5, 0.835], [-0.4, 0.84], [-1.1, 0.83], [-1.6, 0.765], [-1.8, 0.64], [-1.86, 0.5]]
	var baixo = [[1.86, 0.42], [1.75, 0.28], [1.4, 0.22], [-1.4, 0.22], [-1.75, 0.28], [-1.86, 0.42]]
	var an = []; var N = 96
	for i in N + 1:
		var t = cos(PI * i / N); var z = 1.86 * signf(t) * pow(absf(t), 0.92)
		var yt = _s(topo, z); var w = _s(meia, z); var yb = _s(baixo, z); var cint = minf(0.9, yt - 0.05); var cab = clampf((yt - 0.95) / 0.42, 0, 1); var wt = w * lerpf(0.9, 0.73, cab); var a = []; var M = 72
		for k in M:
			var g = TAU * k / M; var c = cos(g); var s = sin(g); var x: float; var y: float
			if s >= 0:                                # da cintura para cima
				var e = lerpf(0.62, 0.36, cab); y = cint + (yt - cint) * pow(s, e if s > 0 else 1.0); x = signf(c) * pow(absf(c), lerpf(0.5, 0.3, cab)); var kk = clampf((y - cint) / maxf(yt - cint, 0.01), 0, 1); x *= lerpf(w, wt, smoothstep(0, 1, kk))
			else: y = cint + (cint - yb) * signf(s) * pow(absf(s), 0.62); x = signf(c) * pow(absf(c), 0.34) * w * lerpf(1.0, 0.9, pow(absf(s), 2.2)); x *= 1.0 + 0.022 * exp(-pow((y - 0.62) / 0.13, 2.0))
			a.append(Vector3(x, y, z))
		an.append(a)
	var m = Malha.new(); m.casca("lataria", an); return m

func montar(cor := Color("b5482f"), teto := Color("efe4cd")) -> Carro:
	var i = casco().no("casco"); var mt = ShaderMaterial.new(); mt.shader = load("res://sombras/lataria.gdshader")
	var par = {"tinta": cor, "teto": teto, "rodas": Vector4(EIXO, -EIXO, RAIO, 0.375), "cintura": 0.9, "topo": 1.45, "porta_a": 0.62, "porta_b": -0.36, "vidro_z": Vector4(0.72, 0.14, -1.02, -1.42)}
	for k in par: mt.set_shader_parameter(k, par[k])
	i.mesh.surface_set_material(0, mt); add_child(i)
	var v = MeshInstance3D.new(); v.mesh = i.mesh; v.scale = Vector3(0.988, 0.994, 0.992); var mv: ShaderMaterial = mt.duplicate(); var sv = Shader.new(); sv.code = (mt.shader as Shader).code.replace("//VIDRO", "#define VIDRO"); mv.shader = sv;
	for k in par: mv.set_shader_parameter(k, par[k])
	v.material_override = mv; v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(v)
	var m = Malha.new()
	for s in [-1.0, 1.0]:
		for e in [1.0, -1.0]:                         # interior da caixa de roda e friso do arco
			var an = []
			for x in [0.42, 0.83]:
				var a = []
				for k in 25: var g = PI * k / 24.0; a.append(Vector3(s * x, RAIO + sin(g) * 0.385, e * EIXO + cos(g) * 0.385))
				an.append(a)
			m.casca("borracha", an, false)
		# faróis redondos com aro
		var tf = Transform3D(Basis(Vector3.RIGHT, PI / 2 - 0.12), Vector3(s * 0.55, 0.67, 1.67)); m.torno("aco", [Vector2(0.0, -0.05), Vector2(0.135, -0.05), Vector2(0.138, 0.05), Vector2(0.128, 0.072), Vector2(0.112, 0.066), Vector2(0.105, 0.04), Vector2(0, 0.02)], tf, 32); m.torno("luz_farol", [Vector2(0.108, 0.045), Vector2(0.08, 0.068), Vector2(0.04, 0.08), Vector2(0, 0.083)], tf, 24)
		var tl = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(s * 0.58, 0.72, -1.7)); m.torno("lanterna", [Vector2(0.0, -0.04), Vector2(0.075, -0.04), Vector2(0.078, 0.04), Vector2(0.06, 0.06), Vector2(0, 0.066)], tl, 20, Vector2(0.85, 1.7))
		m.casca("lataria_lisa", _elipse(Vector3(s * 0.94, 1.0, 0.56), Vector3(0.095, 0.062, 0.05)), true); m.tubo("grafite", [Vector3(s * 0.8, 0.94, 0.58), Vector3(s * 0.9, 0.98, 0.57)], 0.014)
		m.caixa("aco", Vector3(s * 0.848, 0.78, -0.2), Vector3(0.022, 0.024, 0.15), 0.01); m.tubo("aco", [Vector3(s * 0.1, 0.975, 0.76), Vector3(s * 0.1 - 0.34, 1.02, 0.7)], 0.006, 6)
	for e in [1.0, -1.0]:                             # para-choque em curva
		var p = []
		for k in 15: var g = lerpf(-1.12, 1.12, k / 14.0); p.append(Vector3(sin(g) * 0.79, 0.43, e * (1.33 + cos(g) * 0.57)))
		m.tubo("aco", p, 0.042, 12); m.caixa("papel", Vector3(0, 0.56 if e < 0 else 0.45, e * (1.9 if e < 0 else 1.945)), Vector3(0.38, 0.12, 0.012), 0.004)
	for k in 5: m.caixa("aco", Vector3(0, 0.6 + k * 0.032 - 0.02, 1.835 - k * 0.006), Vector3(0.5 - absf(k - 2) * 0.05, 0.011, 0.03), 0.004)
	# interior
	m.caixa("grafite", Vector3(0, 0.3, -0.2), Vector3(1.4, 0.06, 2.3), 0.01); m.caixa("grafite", Vector3(0, 0.84, 0.62), Vector3(1.42, 0.22, 0.3), 0.06)
	for b in [[0.36, 0.0], [-0.36, 0.0], [0.36, -0.82], [-0.36, -0.82]]:
		m.caixa("couro", Vector3(b[0], 0.52, b[1]), Vector3(0.5, 0.16, 0.5), 0.06); m.caixa("couro", Vector3(b[0], 0.83, b[1] - 0.29), Vector3(0.48, 0.56, 0.13), 0.06, -1, Transform3D.IDENTITY); m.caixa("couro", Vector3(b[0], 1.17, b[1] - 0.31), Vector3(0.26, 0.14, 0.09), 0.04)
	var vol = []
	for k in 25: vol.append(Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0.36, 0.93, 0.4)) * Vector3(cos(k * TAU / 24) * 0.17, sin(k * TAU / 24) * 0.17, 0))
	m.tubo("preto", vol, 0.013, 8); add_child(m.no("detalhes"))
	for s in [-1.0, 1.0]: for e in [1.0, -1.0]: var r = _roda(s); r.position = Vector3(s * 0.725, RAIO, e * EIXO); add_child(r); rodas.append(r)
	return self

static func _elipse(c: Vector3, t: Vector3) -> Array:
	var an = []
	for i in 9:
		var a = []; var f = PI * i / 8.0
		for k in 16: a.append(c + Vector3(cos(f) * t.x, sin(f) * cos(k * TAU / 16) * t.y, sin(f) * sin(k * TAU / 16) * t.z))
		an.append(a)
	return an

func _roda(s: float, R := RAIO) -> Node3D:
	var m = Malha.new(); var t = Transform3D(Basis(Vector3.BACK, -s * PI / 2), Vector3.ZERO)
	m.torno("borracha", [Vector2(R * 0.66, -0.08), Vector2(R * 0.9, -0.09), Vector2(R * 0.98, -0.075), Vector2(R, -0.05), Vector2(R, 0.05), Vector2(R * 0.98, 0.075), Vector2(R * 0.9, 0.09), Vector2(R * 0.68, 0.082), Vector2(R * 0.66, 0.06)], t, 40)
	m.torno("branco", [Vector2(R * 0.88, 0.0905), Vector2(R * 0.8, 0.0905), Vector2(R * 0.795, 0.08)], t, 40)
	m.torno("aco", [Vector2(R * 0.68, 0.075), Vector2(R * 0.63, 0.07), Vector2(R * 0.55, 0.035), Vector2(R * 0.3, 0.05), Vector2(R * 0.24, 0.085), Vector2(R * 0.12, 0.1), Vector2(0, 0.103)], t, 32); m.torno("preto", [Vector2(R * 0.66, -0.06), Vector2(0, -0.05)], t, 24)
	for k in 10: var a = k * TAU / 10; m.caixa("preto", Vector3(cos(a) * R * 0.44, 0.047, sin(a) * R * 0.44), Vector3(0.022, 0.006, 0.05), 0.003, 2, t)
	var n = Node3D.new(); n.add_child(m.no("roda")); return n

func esterco(d: float) -> void:
	for i in [0, 2]: if rodas.size() > 2: (rodas[i].get_parent() as Node3D).rotation.y = d

func _process(dt: float) -> void:
	for r in rodas: r.rotate_x(vel * dt / raio)
