class_name Moveis
## Móveis fixos e feitos sob medida: cozinha, cama, banheiro, cortinas e tapetes. A frente olha para +z.
static func _no(m: Malha, nome: String) -> Node3D: return m.no(nome)

## Corpo macio: caixa subdividida com lados estufados e costura.
static func almofada(m: Malha, mat: String, c: Vector3, t: Vector3, estufa := 0.5, tr := Transform3D.IDENTITY, sem := 0.0) -> void:
	var N := 12
	for lado: float in [1.0, -1.0]:
		var an := []
		for i in N + 1:
			var a := []
			for j in N + 1:
				var u := -1.0 + 2.0 * i / N; var v := -1.0 + 2.0 * j / N; var e := pow((1 - pow(absf(u), 3.2)) * (1 - pow(absf(v), 3.2)), 0.42)
				var pux := 1.0 - 0.045 * (1 - e) * (1.0 - absf(absf(u) - absf(v))); var amassa := 0.02 * sin(u * 5.0 + sem) * cos(v * 4.0 + sem * 1.7) * e
				a.append(tr * (c + Vector3(u * t.x / 2 * pux, lado * (e * t.y / 2 * (1.0 - estufa * 0.12 * (u * u + v * v)) + amassa), v * t.z / 2 * pux)))
			an.append(a)
		m.casca_orientada(mat, an, tr.basis.y * lado)

static func cama(L := 1.6, C := 2.05, pano := "linho_jade", manta := "linho_mostarda") -> Node3D:
	var m := Malha.new(); var aba := L / 2 + 0.33
	m.caixa("nogueira", Vector3(0, 0.2, 0), Vector3(L + 0.12, 0.2, C + 0.08), 0.03, 0)
	for s in [-1, 1]: for e in [-1, 1]: m.caixa("nogueira", Vector3(s * (L / 2 - 0.08), 0.05, e * (C / 2 - 0.12)), Vector3(0.07, 0.12, 0.07), 0.01, 1)
	m.caixa("linho", Vector3(0, 0.42, 0), Vector3(L, 0.25, C), 0.07)
	for k in 5: m.caixa("nogueira" if k % 1 == 0 else "carvalho", Vector3((k - 2) * L * 0.225, 0.78, -C / 2 - 0.03), Vector3(L * 0.215, 0.86, 0.05), 0.02, 1)
	# edredom que cai nos lados, com dobras
	var an := []; var nu := 40; var nv := 34
	for i in nu + 1:
		var a := []
		for j in nv + 1:
			var x := lerpf(-aba, aba, float(i) / nu); var z := lerpf(-0.42, C / 2 + 0.095, float(j) / nv); var bx := absf(x) - (L / 2 - 0.02); var bz := z - (C / 2 - 0.02)
			var y := 0.602 + 0.03 * sin(x * 3.1 + 0.6) * cos(z * 2.7) + 0.012 * sin(x * 11.0 + z * 4.0) + 0.02 * exp(-pow((z + 0.42) * 7.0, 2.0)); var px := x; var pz := z
			if bx > 0: var q := minf(bx, 0.33); y -= q * 0.95; px = signf(x) * (L / 2 + 0.03 + 0.03 * sin(z * 13.0) * smoothstep(0, 0.3, q) + minf(bx, 0.05) * 0.6)
			if bz > 0 and bx <= 0: pz = C / 2 + 0.03 + 0.028 * sin(x * 12.0) * smoothstep(0, 0.3, bz); y -= bz * 0.95
			elif bz > 0: pz = C / 2 + 0.01
			a.append(Vector3(px, y, pz))
		an.append(a)
	m.casca_orientada(pano, an, Vector3.UP)
	var ma := []
	for i in 25:                                       # manta dobrada no pé
		var a := []
		for j in 13: var x := lerpf(-aba + 0.08, aba - 0.08, i / 24.0); var z := lerpf(0.42, 0.86, j / 12.0); var q := maxf(absf(x) - (L / 2 - 0.01), 0.0); a.append(Vector3(signf(x) * minf(absf(x), L / 2 + 0.07 + 0.01 * sin(z * 30)), 0.65 + 0.03 * sin(x * 3.1 + 0.6) * cos(z * 2.7) + 0.02 * (1.0 - pow(absf(j / 6.0 - 1.0), 4.0)) - q * 1.1 + 0.006 * sin(x * 17), z))
		ma.append(a)
	m.casca_orientada(manta, ma, Vector3.UP)
	for s in ([-1, 1] if L > 1.2 else [0]):
		almofada(m, "linho", Vector3(s * L * 0.245, 0.66, -0.72 + (2.05 - C) / 2), Vector3(0.68, 0.2, 0.46), 0.5, Transform3D(Basis(Vector3.RIGHT, 0.28), Vector3(0, -0.1, -0.22)), s * 2.0)
	if L > 1.2: almofada(m, "linho_barro", Vector3.ZERO, Vector3(0.46, 0.17, 0.46), 0.5, Transform3D(Basis(Vector3.RIGHT, 1.05) * Basis(Vector3.UP, 0.1), Vector3(0.08, 0.76, -0.4)), 4.0)
	return _no(m, "cama")

static func cozinha(comp := 4.2, cor := "") -> Node3D:
	var A := "cor:" + cor if cor else "armario"
	var m := Malha.new(); var n := int(round(comp / 0.6)); var w := comp / n; var pia := 3
	m.caixa("grafite", Vector3(0, 0.05, -0.03), Vector3(comp, 0.1, 0.52), 0.002)
	m.caixa(A, Vector3(0, 0.47, -0.02), Vector3(comp, 0.76, 0.56), 0.004)
	var x0 := -comp / 2
	m.caixa("pedra", Vector3(0, 0.88, 0.0), Vector3(comp + 0.03, 0.04, 0.64), 0.008)
	for k in n:
		var cx := x0 + (k + 0.5) * w
		var partes := [[0.12, 0.72]] if k % 3 else [[0.12, 0.24], [0.375, 0.225], [0.615, 0.225]]
		for q in partes:
			var cy: float = q[0] + q[1] / 2; m.caixa(A, Vector3(cx, cy, 0.272), Vector3(w - 0.008, q[1] - 0.008, 0.02), 0.003)
			for l in [[0, q[1] / 2 - 0.035, w - 0.008, 0.055], [0, -q[1] / 2 + 0.035, w - 0.008, 0.055], [w / 2 - 0.034, 0, 0.055, q[1] - 0.008], [-w / 2 + 0.034, 0, 0.055, q[1] - 0.008]]: m.caixa(A, Vector3(cx + l[0], cy + l[1], 0.286), Vector3(l[2], l[3], 0.012), 0.003)
			m.tubo("latao", [Vector3(cx - 0.06, cy + q[1] / 2 - 0.036, 0.315), Vector3(cx + 0.06, cy + q[1] / 2 - 0.036, 0.315)], 0.006, 8)
			for s in [-1, 1]: m.tubo("latao", [Vector3(cx + s * 0.055, cy + q[1] / 2 - 0.036, 0.29), Vector3(cx + s * 0.055, cy + q[1] / 2 - 0.036, 0.315)], 0.005, 6)
	if comp < 2.0: return _no(m, "bancada")
	# cuba e torneira
	var px := x0 + (pia + 0.5) * w; m.caixa("aco", Vector3(px, 0.9, 0.02), Vector3(0.56, 0.012, 0.42), 0.005); m.caixa("grafite", Vector3(px, 0.9025, 0.02), Vector3(0.48, 0.012, 0.34), 0.004)
	var t := []
	for k in 15: var g := PI * k / 14.0; t.append(Vector3(px, 1.12 + sin(g) * 0.1, -0.21 + 0.09 - cos(g) * 0.09))
	m.tubo("latao", [Vector3(px, 0.9, -0.21), Vector3(px, 1.12, -0.21)] + t + [Vector3(px, 1.07, -0.03)], 0.013, 12)
	for s in [-1, 1]: m.torno("latao", [Vector2(0.02, 0), Vector2(0.02, 0.05), Vector2(0.03, 0.055), Vector2(0.03, 0.075), Vector2(0, 0.08)], Transform3D(Basis.IDENTITY, Vector3(px + s * 0.11, 0.9, -0.21)), 14)
	# azulejo com paginação, prateleira de madeira e louça
	var larg := 0.1; var i := 0
	for y in 5: for x in int(comp / 0.2): m.caixa("esmalte" if (x * 7 + y * 3) % 11 else "esmalte_jade", Vector3(x0 + 0.1 + x * 0.2 + (0.1 if y % 2 else 0.0) * 0.0, 0.952 + y * larg, -0.297), Vector3(0.194, larg - 0.006, 0.012), 0.004)
	m.caixa("nogueira", Vector3(0.0, 1.62, -0.19), Vector3(comp * 0.72, 0.035, 0.22), 0.006, 0)
	for k in 4: m.torno("esmalte" if k % 2 else "esmalte_jade", [Vector2(0.0, 0.0), Vector2(0.045, 0), Vector2(0.075, 0.05), Vector2(0.08, 0.085), Vector2(0.074, 0.085), Vector2(0.04, 0.012), Vector2(0, 0.01)], Transform3D(Basis.IDENTITY, Vector3(-1.1 + k * 0.2, 1.638, -0.18)), 24)
	for k in 5: m.torno("vidro" if false else "esmalte", [Vector2(0, 0), Vector2(0.04, 0), Vector2(0.042, 0.09), Vector2(0.037, 0.09), Vector2(0.034, 0.01), Vector2(0, 0.01)], Transform3D(Basis.IDENTITY, Vector3(0.1 + k * 0.12, 1.638, -0.18)), 18)
	return _no(m, "cozinha")

static func geladeira(cor := "") -> Node3D:
	var E := "verniz:" + cor if cor else "esmalte_jade"
	var m := Malha.new(); m.caixa(E, Vector3(0, 0.95, -0.03), Vector3(0.7, 1.76, 0.62), 0.07); m.caixa("grafite", Vector3(0, 0.04, -0.03), Vector3(0.62, 0.08, 0.56), 0.01)
	for q in [[0.7, 1.12], [1.545, 0.54]]: m.caixa(E, Vector3(0, q[0], 0.3), Vector3(0.69, q[1], 0.075), 0.034); m.tubo("latao", [Vector3(-0.27, q[0] + (0.12 if q[1] > 1 else -0.18), 0.33), Vector3(-0.27, q[0] + (0.13 if q[1] > 1 else -0.17), 0.385), Vector3(-0.27, q[0] + (0.43 if q[1] > 1 else 0.05), 0.385), Vector3(-0.27, q[0] + (0.44 if q[1] > 1 else 0.06), 0.33)], 0.011, 10)
	return _no(m, "geladeira")

static func banheiro() -> Node3D:
	var m := Malha.new(); var o := func(c: Vector3, rx: float, rz: float, qz := 1.0) -> Array:
		var a := []
		for k in 32: var g := TAU * k / 32.0; a.append(c + Vector3(cos(g) * rx, 0, sin(g) * rz * (1.0 if sin(g) > 0 else qz)))
		return a
	m.casca("esmalte", [o.call(Vector3(0, 0, -0.02), 0.13, 0.22), o.call(Vector3(0, 0.1, -0.03), 0.115, 0.19), o.call(Vector3(0, 0.26, 0.02), 0.15, 0.22), o.call(Vector3(0, 0.38, 0.06), 0.19, 0.26), o.call(Vector3(0, 0.4, 0.06), 0.19, 0.26), o.call(Vector3(0, 0.4, 0.06), 0.13, 0.19), o.call(Vector3(0, 0.3, 0.05), 0.1, 0.13), o.call(Vector3(0, 0.22, 0.03), 0.02, 0.03)])
	m.casca("branco", [o.call(Vector3(0, 0.402, 0.06), 0.196, 0.268), o.call(Vector3(0, 0.428, 0.06), 0.196, 0.268), o.call(Vector3(0, 0.436, 0.06), 0.17, 0.24), o.call(Vector3(0, 0.438, 0.06), 0.01, 0.01)]); m.caixa("esmalte", Vector3(0, 0.6, -0.27), Vector3(0.38, 0.36, 0.17), 0.03); m.caixa("esmalte", Vector3(0, 0.79, -0.27), Vector3(0.4, 0.035, 0.19), 0.014); m.torno("latao", [Vector2(0.025, 0), Vector2(0.025, 0.012), Vector2(0, 0.014)], Transform3D(Basis.IDENTITY, Vector3(0, 0.807, -0.27)), 16)
	return _no(m, "vaso")

static func lavatorio(L := 0.95, cor := "") -> Node3D:
	var A := "cor:" + cor if cor else "nogueira"
	var m := Malha.new(); m.caixa(A, Vector3(0, 0.55, 0), Vector3(L, 0.42, 0.46), 0.012, 0); m.caixa("pedra", Vector3(0, 0.78, 0.01), Vector3(L + 0.05, 0.035, 0.5), 0.008)
	for s in [-1, 1]: m.caixa(A, Vector3(s * 0.235, 0.55, 0.235), Vector3(0.455, 0.4, 0.018), 0.005, 0); m.tubo("latao", [Vector3(s * 0.235 - 0.05, 0.72, 0.265), Vector3(s * 0.235 + 0.05, 0.72, 0.265)], 0.006, 8)
	m.torno("esmalte", [Vector2(0, 0), Vector2(0.12, 0), Vector2(0.19, 0.06), Vector2(0.205, 0.13), Vector2(0.196, 0.132), Vector2(0.17, 0.06), Vector2(0.1, 0.015), Vector2(0, 0.012)], Transform3D(Basis.IDENTITY, Vector3(0, 0.797, 0.03)), 36)
	m.tubo("latao", [Vector3(0, 0.797, -0.19), Vector3(0, 1.0, -0.19), Vector3(0, 1.02, -0.17), Vector3(0, 1.02, -0.05), Vector3(0, 1.0, -0.035)], 0.012, 12)
	var tr := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 1.5, -0.235)); m.torno("latao", [Vector2(0.36, 0), Vector2(0.36, 0.03), Vector2(0.345, 0.03), Vector2(0.343, 0.02)], tr, 48); m.torno("espelho", [Vector2(0.345, 0.021), Vector2(0, 0.021)], tr, 48)
	return _no(m, "lavatorio")

static func chuveiro() -> Node3D:
	var m := Malha.new(); m.caixa("esmalte", Vector3(0, 0.03, 0), Vector3(1.2, 0.06, 0.95), 0.015)
	for y in 11: for x in 8: m.caixa("esmalte_jade" if (x + y) % 5 == 0 else "esmalte", Vector3(-0.525 + x * 0.15, 0.16 + y * 0.2, -0.468), Vector3(0.144, 0.194, 0.012), 0.004)
	m.tubo("latao", [Vector3(0.2, 1.0, -0.44), Vector3(0.2, 2.1, -0.44), Vector3(0.2, 2.16, -0.4), Vector3(0.2, 2.16, -0.12)], 0.011, 10); m.torno("latao", [Vector2(0.13, 0), Vector2(0.13, 0.014), Vector2(0.02, 0.03)], Transform3D(Basis.IDENTITY, Vector3(0.2, 2.13, -0.12)), 32)
	var v := Malha.new(); v.caixa("vidro", Vector3(0, 1.05, 0.46), Vector3(1.2, 1.95, 0.01), 0.0); var n := _no(m, "chuveiro"); n.add_child(v.no("box", false)); return n

static func cortina(larg: float, alt: float, mat := "linho") -> Node3D:
	var m := Malha.new(); m.tubo("latao", [Vector3(-larg / 2 - 0.25, alt, 0), Vector3(larg / 2 + 0.25, alt, 0)], 0.012, 10)
	for s in [-1.0, 1.0]:
		var an := []; var W := larg * 0.27
		for i in 90:
			var u := i / 89.0; var x: float = s * (larg / 2 + 0.2 - u * W); var a := []
			for j in 15: var v := j / 14.0; var fr := sin(u * 46.0 + v * 0.5) * lerpf(0.028, 0.045, v) + 0.012 * sin(u * 17 + v * 3); a.append(Vector3(x + s * 0.02 * sin(v * 3.0 + u * 5.0), lerpf(alt + 0.01, 0.02, v), fr))
			an.append(a)
		m.casca_orientada(mat, an, Vector3.BACK)
	return _no(m, "cortina")

static func tapete(w: float, d: float, mat := "tapete") -> Node3D:
	var m := Malha.new(); m.caixa(mat, Vector3(0, 0.009, 0), Vector3(w, 0.018, d), 0.006)
	for s in [-1, 1]: for k in int(d / 0.03): m.caixa("linho", Vector3(s * (w / 2 + 0.025), 0.005, -d / 2 + 0.015 + k * 0.03), Vector3(0.06, 0.006, 0.012), 0.0)
	return _no(m, "tapete")

static func pendente(alt := 0.9) -> Node3D:
	var m := Malha.new(); m.tubo("preto", [Vector3(0, 0, 0), Vector3(0, -alt, 0)], 0.004, 6); m.torno("palhinha", [Vector2(0.03, 0.02), Vector2(0.08, 0.005), Vector2(0.13, -0.025), Vector2(0.175, -0.07), Vector2(0.21, -0.125), Vector2(0.235, -0.185), Vector2(0.25, -0.25), Vector2(0.245, -0.25), Vector2(0.205, -0.125), Vector2(0.17, -0.075), Vector2(0.08, -0.005)], Transform3D(Basis.IDENTITY, Vector3(0, -alt, 0)), 40); m.torno("luz_lamp", [Vector2(0, -0.2), Vector2(0.04, -0.18), Vector2(0.045, -0.14), Vector2(0.015, -0.06)], Transform3D(Basis.IDENTITY, Vector3(0, -alt, 0)), 18)
	var n := _no(m, "pendente"); var l := OmniLight3D.new(); l.position.y = -alt - 0.28; l.light_color = Color("ffcf94"); l.light_energy = 1.3; l.omni_range = 5.5; l.omni_attenuation = 1.3; l.shadow_enabled = true; l.shadow_blur = 1.6; n.add_child(l); return n

## Modelo pronto de arte/modelos, apoiado no chão e centrado. so filtra as partes pelo fim do nome.
static func pronto(nome: String, so := "", escala := 1.0) -> Node3D:
	var o: Node3D = (load("res://arte/modelos/%s/%s.gltf" % [nome, nome]) as PackedScene).instantiate(); var caixa_t := AABB(); var pri := true
	for m: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		if so and not String(m.name).ends_with(so): m.visible = false; continue
		var t := m.transform; var p := m.get_parent()
		while p and p != o: t = (p as Node3D).transform * t; p = p.get_parent()
		var a := t * m.get_aabb(); caixa_t = a if pri else caixa_t.merge(a); pri = false
	var g := Node3D.new(); g.name = nome; g.add_child(o); o.scale = Vector3.ONE * escala; o.position = Vector3(-caixa_t.get_center().x, -caixa_t.position.y, -caixa_t.get_center().z) * escala
	return g

## Troca o tecido ou couro de um modelo pronto por uma cor da nossa paleta.
static func tingir(n: Node3D, cor: Color) -> Node3D:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count(): var k: StandardMaterial3D = m.mesh.surface_get_material(i).duplicate(); k.albedo_color = cor; m.set_surface_override_material(i, k)
	return n

static func sofa(L := 2.3, cor := "") -> Node3D:
	var m := Malha.new(); var T := "pano:" + Color(cor).lerp(Color("e6dccb"), 0.25).to_html(false) if cor else "boucle"
	m.caixa("nogueira", Vector3(0, 0.17, 0), Vector3(L, 0.07, 0.86), 0.012, 0)
	for s in [-1, 1]: for e in [-1, 1]: m.torno("nogueira", [Vector2(0.018, 0), Vector2(0.028, 0.14)], Transform3D(Basis.IDENTITY, Vector3(s * (L / 2 - 0.1), 0, e * 0.34)), 12)
	m.caixa(T, Vector3(0, 0.27, -0.02), Vector3(L - 0.06, 0.14, 0.82), 0.05)
	m.caixa(T, Vector3(0, 0.55, -0.35), Vector3(L - 0.06, 0.56, 0.16), 0.07)
	for s in [-1, 1]: m.caixa(T, Vector3(s * (L / 2 - 0.11), 0.43, 0.0), Vector3(0.19, 0.4, 0.86), 0.075)
	for k in 2:
		var x := (k - 0.5) * (L - 0.44) / 2.0
		almofada(m, T, Vector3(x, 0.42, 0.06), Vector3((L - 0.42) / 2, 0.21, 0.72), 0.25, Transform3D.IDENTITY, k * 3.0)
		almofada(m, T, Vector3.ZERO, Vector3((L - 0.46) / 2, 0.24, 0.5), 0.35, Transform3D(Basis(Vector3.RIGHT, 1.32), Vector3(x, 0.71, -0.2)), k * 2.0 + 1.0)
	if L > 1.2: almofada(m, "linho_barro", Vector3.ZERO, Vector3(0.46, 0.17, 0.46), 0.5, Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, 1.15), Vector3(-0.72, 0.7, 0.0)), 1.0)
	almofada(m, "linho_mostarda", Vector3.ZERO, Vector3(0.4, 0.15, 0.4), 0.5, Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 1.05), Vector3(-0.46, 0.66, 0.12)), 5.0)
	almofada(m, "linho_jade", Vector3.ZERO, Vector3(0.48, 0.17, 0.48), 0.5, Transform3D(Basis(Vector3.UP, -0.3) * Basis(Vector3.RIGHT, 1.12), Vector3(0.74, 0.7, 0.0)), 2.0)
	return _no(m, "sofa")

static func armario() -> Node3D:
	var m := Malha.new(); m.caixa("nogueira", Vector3(0, 1.15, 0), Vector3(1.9, 2.2, 0.6), 0.008, 1); m.caixa("grafite", Vector3(0, 0.03, 0), Vector3(1.84, 0.06, 0.52), 0.002)
	for k in 4:
		var x := -0.7125 + k * 0.475; m.caixa("nogueira" if k in [0, 3] else "palhinha", Vector3(x, 1.15, 0.308), Vector3(0.468, 2.16, 0.02), 0.004, 1)
		for q in [[0, 1.05, 0.468, 0.06], [0, -1.05, 0.468, 0.06], [0.206, 0, 0.056, 2.16], [-0.206, 0, 0.056, 2.16]]: m.caixa("nogueira", Vector3(x + q[0], 1.15 + q[1], 0.322), Vector3(q[2], q[3], 0.014), 0.003)
		var h := x + (0.2 if k % 2 == 0 else -0.2); m.tubo("latao", [Vector3(h, 1.02, 0.35), Vector3(h, 1.24, 0.35)], 0.008, 8)
	return _no(m, "armario")

## Quadros com gravuras próprias: sol e morros, folhas, e formas da calçada.
static func quadro(tipo: int, w := 0.6, h := 0.8) -> Node3D:
	var N := 256; var H := int(N * h / w); var img := Image.create(N, H, false, Image.FORMAT_RGB8); var P := [Color("efe4cd"), Color("b9603f"), Color("3f7467"), Color("d8a23f"), Color("2c4a43"), Color("cf9474")]
	for y in H: for x in N:
		var u := (x + 0.5) / N; var v := (y + 0.5) / N; var hh := float(H) / N; var c: Color = P[0]
		if u > 0.09 and u < 0.91 and v > 0.09 and v < hh - 0.09:
			if tipo == 0:
				c = Color("ead3ac"); if Vector2(u - 0.62, v - 0.42).length() < 0.17: c = P[1]
				if v > 0.62 + 0.09 * sin(u * 5.0): c = P[3]
				if v > 0.78 + 0.08 * sin(u * 6.5 + 2.0): c = P[5]
				if v > 0.95 + 0.07 * sin(u * 4.5 + 4.0): c = P[2]
				if v > 1.1 + 0.05 * sin(u * 7.0): c = P[4]
			elif tipo == 1:
				c = Color("e8dcc2")
				for k in 9:
					var a := -1.35 + k * 0.34; var q := Vector2(u - 0.5, v - hh + 0.16); var t := q.dot(Vector2(sin(a), -cos(a))) / (0.66 + 0.24 * cos(a)); var d := q.dot(Vector2(cos(a), sin(a)))
					if t > 0.0 and t < 1.0 and absf(d) < 0.055 * sin(PI * pow(t, 0.7)): c = P[0] if absf(d) < 0.003 else P[2] if k % 2 else P[4]
			else:
				var g := Vector2(floorf(u * 4.0), floorf(v * 4.0)); var f := Vector2(fposmod(u * 4.0, 1.0), fposmod(v * 4.0, 1.0)); var i := int(g.x * 3 + g.y * 5) % 5
				c = P[i] if i != 4 else P[5]; var o := Vector2(0, 0) if int(g.x + g.y) % 2 else Vector2(1, 1); if (f - o).length() < 1.0 and (f - (Vector2.ONE - o)).length() < 1.0: c = P[(i + 2) % 5]
		img.set_pixel(x, y, c * (0.97 + 0.03 * sin(x * 12.9 + y * 78.2)))
	img.generate_mipmaps(); var mt := StandardMaterial3D.new(); mt.albedo_texture = ImageTexture.create_from_image(img); mt.roughness = 0.85
	var m := Malha.new()
	for s in [-1, 1]: m.caixa("nogueira", Vector3(s * (w / 2 + 0.012), 0, 0.015), Vector3(0.028, h + 0.05, 0.03), 0.004, 1); m.caixa("nogueira", Vector3(0, s * (h / 2 + 0.012), 0.015), Vector3(w + 0.05, 0.028, 0.03), 0.004, 0)
	var n := _no(m, "quadro"); var q := MeshInstance3D.new(); var pm := QuadMesh.new(); pm.size = Vector2(w, h); q.mesh = pm; q.material_override = mt; q.position.z = 0.014; n.add_child(q); return n

static func poltrona(cor: String) -> Node3D:
	var m := Malha.new(); var T := "pano:" + cor
	for s in [-1, 1]:
		m.tubo("nogueira", [Vector3(s * 0.36, 0.0, 0.33), Vector3(s * 0.38, 0.3, 0.34), Vector3(s * 0.385, 0.58, 0.32)], 0.02); m.tubo("nogueira", [Vector3(s * 0.33, 0.0, -0.4), Vector3(s * 0.37, 0.3, -0.3), Vector3(s * 0.385, 0.6, -0.26), Vector3(s * 0.36, 0.86, -0.36)], 0.02)
		m.caixa("nogueira", Vector3(s * 0.385, 0.6, 0.03), Vector3(0.07, 0.03, 0.68), 0.014, 2); m.caixa("nogueira", Vector3(s * 0.36, 0.28, 0.0), Vector3(0.035, 0.06, 0.62), 0.01, 2)
	m.caixa("nogueira", Vector3(0, 0.28, 0.29), Vector3(0.7, 0.06, 0.035), 0.01, 0); m.caixa("nogueira", Vector3(0, 0.28, -0.29), Vector3(0.7, 0.06, 0.035), 0.01, 0)
	almofada(m, T, Vector3(0, 0.38, 0.03), Vector3(0.7, 0.19, 0.68), 0.25); almofada(m, T, Vector3.ZERO, Vector3(0.7, 0.19, 0.6), 0.3, Transform3D(Basis(Vector3.RIGHT, 1.28), Vector3(0, 0.7, -0.27)), 1.0)
	return _no(m, "poltrona")

static func mesa(L := 1.8, D := 0.86, mat := "carvalho") -> Node3D:
	var m := Malha.new(); m.caixa(mat, Vector3(0, 0.745, 0), Vector3(L, 0.045, D), 0.014, 0); m.caixa(mat, Vector3(0, 0.68, 0), Vector3(L - 0.3, 0.08, D - 0.26), 0.006, 0)
	for s in [-1, 1]: for e in [-1, 1]: m.tubo(mat, [Vector3(s * (L / 2 - 0.09), 0, e * (D / 2 - 0.08)), Vector3(s * (L / 2 - 0.17), 0.72, e * (D / 2 - 0.15))], 0.026, 12)
	return _no(m, "mesa")

static func lago() -> Node3D:
	var m := Malha.new(); var N := 64; var b := func(k: float, y: float) -> Array:
		var r := []
		for i in N: var a := i * TAU / N; var q := k * (1 + 0.06 * sin(a * 3 + 1) + 0.04 * sin(a * 5)); r.append(Vector3(cos(a) * 3.75 * q, y, sin(a) * 2.7 * q))
		return r
	m.casca_orientada("terra", [b.call(1.06, 0.0) + [b.call(1.06, 0.0)[0]], b.call(0.99, 0.07) + [b.call(0.99, 0.07)[0]], b.call(0.9, 0.02) + [b.call(0.9, 0.02)[0]]], Vector3.UP); m.casca_orientada("agua:2b6468", [b.call(0.96, 0.045) + [b.call(0.96, 0.045)[0]], b.call(0.02, 0.045) + [b.call(0.02, 0.045)[0]]], Vector3.UP)
	for i in 26: var a := i * 0.2417 * TAU / 1.53; var r := 0.09 + 0.09 * absf(sin(i * 3.7)); m.torno("piso:9a958a", [Vector2(0, -0.04), Vector2(r, -0.02), Vector2(r * 0.92, r * 0.5), Vector2(r * 0.4, r * 0.75), Vector2(0, r * 0.78)], Transform3D(Basis(Vector3.UP, i), Vector3(cos(a) * 3.82, 0.02, sin(a) * 2.76)), 9, Vector2(1.25, 0.85))
	for q in [[-2.2, 1.0, 0.3], [-1.75, 1.32, 0.22], [2.1, -1.1, 0.28], [2.45, -0.65, 0.2]]: m.torno("folha:5f8a45", [Vector2(q[2], 0.055), Vector2(q[2] * 0.95, 0.062), Vector2(0, 0.058)], Transform3D(Basis.IDENTITY, Vector3(q[0], 0, q[1])), 20)
	for i in 30: var a := 3.3 + i * 0.05; m.tubo("folha:7c9a4c", [Vector3(cos(a) * 3.6, 0, sin(a) * 2.55), Vector3(cos(a) * 3.6 + 0.04 * sin(i * 5.0), 0.5, sin(a) * 2.55), Vector3(cos(a) * 3.6 + 0.12 * sin(i * 5.0), 0.8 + 0.2 * sin(i * 2.0), sin(a) * 2.55 + 0.05)], 0.008, 4)
	return _no(m, "lago")

## Escada reta de um andar: sobe de +z para -z, com 4 m de comprimento.
static func escada() -> Node3D:
	var m := Malha.new(); var N := 14; var H: float = Lote.PE; var c := 4.0 / N
	for i in N: m.caixa("nogueira", Vector3(0, (i + 1) * H / N - 0.02, 2.0 - (i + 0.5) * c), Vector3(0.9, 0.045, c + 0.03), 0.008, 0); m.caixa("branco", Vector3(0, (i + 0.5) * H / N - 0.02, 2.0 - i * c - 0.02), Vector3(0.88, H / N - 0.03, 0.02), 0.0, 0)
	var ang := atan2(H, 4.0); var L := sqrt(H * H + 16.0)
	for s in [-1, 1]:
		m.caixa("nogueira", Vector3(s * 0.45, H / 2 - 0.06, 0), Vector3(0.045, 0.26, L), 0.006, 2, Transform3D(Basis(Vector3.RIGHT, ang), Vector3(s * 0.45, H / 2 - 0.06, 0)) * Transform3D(Basis.IDENTITY, -Vector3(s * 0.45, H / 2 - 0.06, 0)))
		m.tubo("nogueira", [Vector3(s * 0.45, 0.95, 1.95), Vector3(s * 0.45, H + 0.88, -1.9)], 0.024, 10)
		for i in range(0, N, 2): var z := 1.86 - i * c; var y := (i + 1) * H / N; m.tubo("grafite", [Vector3(s * 0.45, y, z), Vector3(s * 0.45, y + 0.8, z)], 0.009, 6)
	return _no(m, "escada")
