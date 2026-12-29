class_name Casa extends Node3D
## Casa térrea: planta aberta, beiral largo, varanda com cobogó. A frente olha para +z.
const ALT := 2.75; const ESP := 0.16
var paredes: Array[Dictionary] = []      # {no, meio, normal, fora, extras}
var telhado := Node3D.new()
var chao_y := 0.0; var recuo := 0.0; var rente := ESP / 2; var piso_y := 0.2; var vidro := "vidro"; var cor_fora := "cal"; var cor_destaque := "cal_jade"

func montar(fora := "cal", destaque := "cal_jade") -> Casa:
	cor_fora = fora; cor_destaque = destaque
	pisos(); corpo(); varanda(); cobertura()
	return self

func pisos() -> void:
	var m := Malha.new()
	m.caixa("concreto", Vector3(0, 0.05, 1.2), Vector3(13.6, 0.3, 12.0), 0.02)
	var p := func(mat: String, x0: float, z0: float, x1: float, z1: float): m.quad(mat, Vector3(x0, 0.215, z0), Vector3(x1, 0.215, z0), Vector3(x1, 0.215, z1), Vector3(x0, 0.215, z1), Vector3.UP, Vector2(x0, z0))
	p.call("taco", -6.5, -0.5, 1.5, 4.5); p.call("granilite", -6.5, -4.5, 1.5, -0.5); p.call("taco", 1.5, -4.5, 6.5, 0.2)
	p.call("taco", 1.5, 0.2, 3.5, 4.5); p.call("granilite", 3.5, 0.2, 6.5, 4.5); p.call("ceramica", -6.7, 4.5, 6.7, 7.1)
	m.caixa("concreto", Vector3(-1.6, 0.03, 7.45), Vector3(2.4, 0.16, 0.7), 0.02)
	add_child(m.no("pisos"))

## vaos: [distância do começo, largura, altura da base, altura, tipo]
func parede(a: Vector2, b: Vector2, lado_a: String, lado_b: String, vaos := [], fora := false, alto := ALT) -> void:
	var m := Malha.new(); var vd := Malha.new(); var comp := a.distance_to(b); var d := (b - a) / comp; var nn := Vector2(-d.y, d.x)
	var ini := -ESP / 2.0 + recuo; var fim := comp + ESP / 2.0 - recuo
	var P := func(u: float, y: float, s: float) -> Vector3: return Vector3(a.x + d.x * u + nn.x * s, piso_y + y, a.y + d.y * u + nn.y * s)
	var D3 := Vector3(d.x, 0, d.y); var N3 := Vector3(nn.x, 0, nn.y); var h := ESP / 2.0
	var us := [ini, fim]
	for v: Array in vaos: us.append_array([v[0], v[0] + v[1]])
	us.sort()
	for i in us.size() - 1:
		var u0: float = us[i]; var u1: float = us[i + 1]
		if u1 - u0 < 0.001: continue
		var faixas := [[0.0, alto]]
		for v: Array in vaos:
			if u0 >= v[0] - 0.001 and u1 <= v[0] + v[1] + 0.001: faixas = [[0.0, v[2]], [v[2] + v[3], alto]]
		for f in faixas:
			if f[1] - f[0] < 0.001: continue
			m.quad(lado_a, P.call(u0, f[0], h), P.call(u1, f[0], h), P.call(u1, f[1], h), P.call(u0, f[1], h), N3, Vector2(u0, f[0]))
			m.quad(lado_b, P.call(u0, f[0], -h), P.call(u1, f[0], -h), P.call(u1, f[1], -h), P.call(u0, f[1], -h), -N3, Vector2(u0, f[0]))
	m.quad(lado_a, P.call(ini, alto, -h), P.call(fim, alto, -h), P.call(fim, alto, h), P.call(ini, alto, h), Vector3.UP)
	m.quad(lado_a, P.call(ini, 0, -h), P.call(ini, 0, h), P.call(ini, alto, h), P.call(ini, alto, -h), -D3)
	m.quad(lado_a, P.call(fim, 0, -h), P.call(fim, 0, h), P.call(fim, alto, h), P.call(fim, alto, -h), D3)
	var base := Transform3D(Basis(D3, Vector3.UP, N3 if D3.cross(Vector3.UP).dot(N3) > 0 else -N3), P.call(0.0, 0.0, 0.0))
	var sinal := 1.0 if D3.cross(Vector3.UP).dot(N3) > 0 else -1.0      # +1: lado_a fica em +z local
	for v: Array in vaos:                               # requadro, esquadria e folha
		var u0: float = v[0]; var u1: float = v[0] + v[1]; var y0: float = v[2]; var y1: float = v[2] + v[3]
		m.quad(lado_a, P.call(u0, y0, -h), P.call(u0, y1, -h), P.call(u0, y1, h), P.call(u0, y0, h), D3)
		m.quad(lado_a, P.call(u1, y0, -h), P.call(u1, y1, -h), P.call(u1, y1, h), P.call(u1, y0, h), -D3)
		m.quad(lado_a, P.call(u0, y1, -h), P.call(u1, y1, -h), P.call(u1, y1, h), P.call(u0, y1, h), Vector3.DOWN)
		if y0 > 0: m.quad(lado_a, P.call(u0, y0, -h), P.call(u1, y0, -h), P.call(u1, y0, h), P.call(u0, y0, h), Vector3.UP)
		if v.size() < 5 or v[4] == "vao": continue
		var w: float = v[1]; var alt: float = v[3]; var c := (u0 + u1) / 2.0
		for s in [-1, 1]: m.caixa("nogueira", Vector3(c + s * (w / 2 - 0.03), y0 + alt / 2, 0), Vector3(0.06, alt, ESP + 0.05), 0.006, 1, base)
		m.caixa("nogueira", Vector3(c, y1 - 0.03, 0), Vector3(w, 0.06, ESP + 0.05), 0.006, 0, base)
		if v[4] == "janela":
			m.caixa("nogueira", Vector3(c, y0 + 0.03, 0), Vector3(w, 0.06, ESP + 0.05), 0.006, 0, base)
			m.caixa("pedra", Vector3(c, y0 - 0.015, 0), Vector3(w + 0.14, 0.04, ESP + 0.16), 0.008, 0, base)
			var folhas := maxi(1, roundi(w / 0.95))
			for k in range(1, folhas): m.caixa("nogueira", Vector3(u0 + w * k / folhas, y0 + alt / 2, 0), Vector3(0.05, alt, 0.07), 0.006, 1, base)
			vd.caixa(vidro, Vector3(c, y0 + alt / 2, 0), Vector3(w - 0.08, alt - 0.08, 0.012), 0.0, 0, base)
		elif v[4] == "porta":
			var t := base * Transform3D(Basis(Vector3.UP, 1.25 * (v[5] if v.size() > 5 else 1.0)), Vector3(u0 + 0.06, 0, 0))
			folha(m, t, w - 0.12, alt - 0.07, v[6] if v.size() > 6 else "carvalho")
		elif v[4] == "entrada":
			var t := base * Transform3D(Basis(Vector3.UP, 0.0), Vector3(u0 + 0.06, 0, 0))
			folha(m, t, w - 0.12, alt - 0.07, "esmalte_jade")
	# rodapé dos lados internos
	for s in [[h, lado_a], [-h, lado_b]]:
		if (s[1] as String).begins_with("cal"): continue
		for i in us.size() - 1:
			var u0: float = us[i]; var u1: float = us[i + 1]; var livre := u1 - u0 > 0.02
			for v: Array in vaos:
				if v[2] <= 0.01 and u0 >= v[0] - 0.001 and u1 <= v[0] + v[1] + 0.001: livre = false
			if livre: m.caixa("branco", Vector3((maxf(u0, rente) + minf(u1, comp - rente)) / 2, 0.055, sinal * (s[0] + signf(s[0]) * 0.008)), Vector3(minf(u1, comp - rente) - maxf(u0, rente), 0.09, 0.018), 0.004, 0, base)
	var no := m.no("parede"); add_child(no); var extras := []
	if vd.partes: var nv := vd.no("vidros", false); add_child(nv); extras.append(nv)
	paredes.append({"no": no, "a": a, "b": b, "normal": nn, "vaos": vaos, "fora": fora, "corte": 100.0, "extras": extras})

func folha(m: Malha, t: Transform3D, w: float, alt: float, mat: String) -> void:
	m.caixa(mat, Vector3(w / 2, alt / 2, 0), Vector3(w, alt, 0.04), 0.004, 1, t)
	for y in [[0.12, alt * 0.42], [alt * 0.5, alt - 0.14]]:
		for s in [-1, 1]: m.caixa(mat, Vector3(w / 2, (y[0] + y[1]) / 2, s * 0.022), Vector3(w - 0.26, y[1] - y[0], 0.012), 0.005, 1, t)
	for s in [-1, 1]:
		m.torno("latao", [Vector2(0, 0), Vector2(0.026, 0), Vector2(0.026, 0.012), Vector2(0.01, 0.016), Vector2(0.01, 0.05), Vector2(0, 0.05)], t * Transform3D(Basis(Vector3.RIGHT, s * PI / 2), Vector3(w - 0.08, 1.0, s * 0.02)), 14)
		m.caixa("latao", Vector3(w - 0.13, 1.0, s * 0.068), Vector3(0.13, 0.02, 0.018), 0.008, 0, t)

func corpo() -> void:
	var f := cor_fora; var j := cor_destaque
	# contorno, com lado_a sempre à esquerda de quem anda de a para b
	parede(Vector2(-6.5, 4.5), Vector2(3.5, 4.5), f, "int_creme", [[0.7, 2.8, 0.55, 1.75, "janela"], [4.4, 1.0, 0.0, 2.2, "entrada"], [5.7, 1.9, 0.0, 2.3, "janela"]], true)
	parede(Vector2(3.5, 4.5), Vector2(6.5, 4.5), j, "azulejo", [[0.9, 1.2, 1.5, 0.7, "janela"]], true)
	parede(Vector2(6.5, 4.5), Vector2(6.5, 0.2), j, "azulejo", [], true)
	parede(Vector2(6.5, 0.2), Vector2(6.5, -4.5), f, "int_nevoa", [[1.3, 2.0, 0.85, 1.4, "janela"]], true)
	parede(Vector2(6.5, -4.5), Vector2(1.5, -4.5), f, "int_nevoa", [], true)
	parede(Vector2(1.5, -4.5), Vector2(-6.5, -4.5), f, "int_salvia", [[1.2, 2.2, 1.12, 1.1, "janela"], [5.4, 1.7, 0.0, 2.3, "janela"]], true)
	parede(Vector2(-6.5, -4.5), Vector2(-6.5, 4.5), f, "int_creme", [[5.6, 2.2, 0.85, 1.45, "janela"]], true)
	# divisórias
	parede(Vector2(1.5, -4.5), Vector2(1.5, 0.2), "int_salvia", "int_nevoa", [])
	parede(Vector2(1.5, 0.2), Vector2(6.5, 0.2), "int_nevoa" if false else "int_creme", "int_nevoa", [[0.55, 0.9, 0.0, 2.15, "porta", -1.0]])
	parede(Vector2(3.5, 0.2), Vector2(3.5, 4.5), "azulejo" if false else "int_creme", "azulejo", [[0.7, 0.85, 0.0, 2.15, "porta", 1.0]])

func varanda() -> void:
	var m := Malha.new()
	for x in [-6.4, -3.1, 0.2, 3.5, 6.4]: m.caixa("nogueira", Vector3(x, 1.5, 6.95), Vector3(0.12, 2.6, 0.12), 0.012, 1)
	m.caixa("nogueira", Vector3(0, 2.72, 6.95), Vector3(13.2, 0.2, 0.1), 0.01, 0)
	add_child(m.no("varanda"))
	add_child(cobogo(Vector3(3.62, 0.22, 6.95), 2.68, 2.38))

## Elemento vazado próprio do jogo: folha em losango dentro de um quadro.
func cobogo(p: Vector3, larg: float, alt: float) -> MultiMeshInstance3D:
	var L := 0.298; var m := Malha.new(); var F := func(k: float, z: float) -> Array:
		var r := []
		for i in 24:
			var a := i * TAU / 24.0; var c := cos(a); var s := sin(a)
			r.append(Vector3((c * absf(c) ** 0.35) * 0.118 * k + s * 0.02, (s * absf(s) ** 0.35) * 0.118 * k + c * 0.02, z))
		return r
	var Q := func(z: float) -> Array:
		var r := []
		for i in 24:
			var a := i * TAU / 24.0; var v := Vector2(cos(a), sin(a)); v /= maxf(absf(v.x), absf(v.y)); r.append(Vector3(v.x * L / 2, v.y * L / 2, z))
		return r
	m.casca("cal_barro", [Q.call(-0.045), Q.call(0.045), F.call(1.06, 0.045), F.call(1.0, 0.03), F.call(1.0, -0.03), F.call(1.06, -0.045), Q.call(-0.045)])
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m.pronta()
	var nx := int(larg / L); var ny := int(alt / L); mm.instance_count = nx * ny
	for i in nx * ny:
		var x := i % nx; var y := i / nx
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, PI / 2 if (x + y) % 2 else 0.0), p + Vector3((x + 0.5) * L, (y + 0.5) * L, 0)))
	var no := MultiMeshInstance3D.new(); no.multimesh = mm; no.name = "cobogo"; return no

func cobertura() -> void:
	telhado.name = "telhado"; add_child(telhado)
	var m := Malha.new(); var yb := ALT + 0.2; var X := 7.35; var topo := yb + 1.75
	var agua := func(z0: float, y0: float, z1: float, y1: float):    # de baixo para cima
		var n := Vector3(0, absf(z1 - z0), signf(z0 - z1) * (y1 - y0)).normalized(); var g := Vector3(0, 0.07, 0)
		m.quad("telha", Vector3(-X, y0, z0) + g, Vector3(X, y0, z0) + g, Vector3(X, y1, z1) + g, Vector3(-X, y1, z1) + g, n)
		m.quad("carvalho", Vector3(-X, y0, z0) - g, Vector3(X, y0, z0) - g, Vector3(X, y1, z1) - g, Vector3(-X, y1, z1) - g, -n)
		m.caixa("nogueira", Vector3(0, y0 - 0.01, z0), Vector3(X * 2, 0.2, 0.05), 0.008, 0)
		for s in [-1, 1]:
			var a := Vector3(s * X, y0, z0); var b := Vector3(s * X, y1, z1); var c := (a + b) / 2; var comp := a.distance_to(b)
			var t := Transform3D(Basis(Vector3.RIGHT, -atan2(y1 - y0, z1 - z0)), c); m.caixa("nogueira", Vector3.ZERO, Vector3(0.05, 0.2, comp), 0.008, 2, t)
	agua.call(7.75, yb - 0.28, 0.0, topo); agua.call(-5.4, yb + 0.12, 0.0, topo)
	# cumeeira de telhas curvas
	for i in 44:
		var x := -X + 0.17 + i * (X * 2 - 0.3) / 43.0; var an := []
		for k in [[-0.19, 0.135], [0.19, 0.115]]:
			var a := []
			for q in 9: var t := PI * q / 8.0; a.append(Vector3(x + k[0], topo + 0.03 + sin(t) * k[1], cos(t) * (k[1] + 0.03)))
			an.append(a)
		m.casca("telha", an, false)
	for s in [-1, 1]:                              # empenas
		var x: float = s * 6.58; var n := Vector3(s, 0, 0); var y0 := yb
		var pt := func(z: float) -> Vector3: return Vector3(x, (topo - 0.08) - (absf(z) / (7.75 if z > 0 else 5.4)) * (topo - (yb - 0.28 if z > 0 else yb + 0.12)), z)
		var ant := -4.58
		for i in 24:
			var z := -4.58 + (i + 1) * 9.16 / 24.0
			m.quad(cor_fora, Vector3(x, y0, ant), Vector3(x, y0, z), pt.call(z), pt.call(ant), n, Vector2(ant, 0)); ant = z
	telhado.add_child(m.no("aguas"))
	var fm := Malha.new(); fm.quad("branco", Vector3(-6.5, yb + 0.01, -4.5), Vector3(6.5, yb + 0.01, -4.5), Vector3(6.5, yb + 0.01, 4.5), Vector3(-6.5, yb + 0.01, 4.5), Vector3.DOWN); telhado.add_child(fm.no("forro"))

## Abre a casa para a câmera: some o telhado e abaixa as paredes que ficam na frente.
func abrir(cam: Vector3, ver_dentro: bool, dt: float) -> void:
	telhado.visible = not ver_dentro
	for p in paredes:
		var alvo := 100.0
		if ver_dentro:
			var meio: Vector2 = (p.a + p.b) / 2.0; var ate := Vector2(cam.x - global_position.x, cam.z - global_position.z); var baixo := piso_y + 0.24; var alto := piso_y + 2.78
			var frente: bool = ate.dot(p.normal) > meio.dot(p.normal) if p.fora else false
			if p.fora and frente: alvo = baixo
			if not p.fora: alvo = baixo if absf((ate - meio).normalized().dot(p.normal)) > 0.55 else alto
			if alvo > 50.0: alvo = alto
		var c: float = p.corte
		c = lerpf(minf(c, 3.2), minf(alvo, 3.2), 1.0 - exp(-dt * 9.0)) if alvo < 50.0 or c < 3.1 else 100.0
		p.corte = c
		(p.no as MeshInstance3D).set_instance_shader_parameter("corte", c + chao_y if c < 50.0 else 100.0)
		for e: Node3D in p.extras: e.visible = c > 2.4
