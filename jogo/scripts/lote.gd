class_name Lote extends Casa
## Um lote da cidade montado a partir dos dados do servidor: pisos, paredes, portas, janelas, telhado e objetos.
const LOTE_L := 14; const LOTE_P := 16; const ALTURA := 2.6
var dados := {}; var cobertos = {}; var forro_de = {}; var objetos = {}; var dentro_vis = true; var malha_piso: Node3D; var grama: Node3D; var regrama = false
static var cat := {}

static func de_piso(t: String) -> String: return {"madeira": "taco", "ladrilho": "granilite", "barro": "ceramica", "pedra": "piso:c9bda8", "azulejo": "azulejo"}.get(t, "piso:" + str(cat.pisos.get(t, {"cor": "#a7a49b"}).cor).substr(1))

func _limpar(n: Node) -> void: if n: n.queue_free()

func atualizar(d: Dictionary) -> void:
	dados = d; piso_y = 0.05; vidro = "vidro" if d.vago else "vidro_aceso"
	for p in paredes: p.no.queue_free(); for e in p.extras: if is_instance_valid(e) and not e.has_meta("obj"): e.queue_free()
	paredes.clear(); _limpar(malha_piso); _limpar(telhado); telhado = Node3D.new(); add_child(telhado); _limpar(grama); grama = null; regrama = true
	_cobrir(); _pisos(); _paredes(); _telhado()
	for o in objetos.values(): o.dentro = cobertos.has(Vector2i(o.x, o.z))
	dentro_vis = not dentro_vis; mostrar_dentro(not dentro_vis)

## Quadrados fechados por paredes: os que não alcançam a borda do lote.
func _cobrir() -> void:
	var muro = {}; for p in dados.paredes: muro["%s,%d,%d" % [p[0], p[1], p[2]]] = true
	var x0 = int(dados.x); var z0 = int(dados.z); var fora = {}; var f = [Vector2i(x0 - 1, z0 - 1)]; fora[f[0]] = true
	while f:
		var c: Vector2i = f.pop_back()
		for v in [[1, 0, "v,%d,%d" % [c.x + 1, c.y]], [-1, 0, "v,%d,%d" % [c.x, c.y]], [0, 1, "h,%d,%d" % [c.x, c.y + 1]], [0, -1, "h,%d,%d" % [c.x, c.y]]]:
			var q = c + Vector2i(v[0], v[1])
			if q.x < x0 - 1 or q.y < z0 - 1 or q.x > x0 + LOTE_L or q.y > z0 + LOTE_P or fora.has(q) or muro.has(v[2]): continue
			fora[q] = true; f.append(q)
	cobertos.clear()
	for x in range(x0, x0 + LOTE_L): for z in range(z0, z0 + LOTE_P): if not fora.has(Vector2i(x, z)): cobertos[Vector2i(x, z)] = true

func altura(x: float, z: float) -> float: var q = Vector2i(floori(x), floori(z)); return 0.05 if cobertos.has(q) or forro_de.has(q) else 0.0

func _pisos() -> void:
	var m = Malha.new(); forro_de.clear(); var por = {}
	for p in dados.pisos: forro_de[Vector2i(p[0], p[1])] = p[2]; por.get_or_add(p[2], []).append(Vector2i(p[0], p[1]))
	for t in por: _retangulos(por[t], func(a: Vector2i, w: int, h: int): m.quad(de_piso(t), Vector3(a.x, 0.05, a.y), Vector3(a.x + w, 0.05, a.y), Vector3(a.x + w, 0.05, a.y + h), Vector3(a.x, 0.05, a.y + h), Vector3.UP, Vector2(a.x, a.y)))
	var nus = cobertos.keys().filter(func(q): return not forro_de.has(q))
	_retangulos(nus, func(a: Vector2i, w: int, h: int): m.quad("concreto", Vector3(a.x, 0.045, a.y), Vector3(a.x + w, 0.045, a.y), Vector3(a.x + w, 0.045, a.y + h), Vector3(a.x, 0.045, a.y + h), Vector3.UP, Vector2(a.x, a.y)))
	var tem = {}; for q in forro_de: tem[q] = true
	for q in cobertos: tem[q] = true
	for q: Vector2i in tem:                         # beirada do piso
		for v in [[Vector2i(1, 0), Vector3(1, 0, 0)], [Vector2i(-1, 0), Vector3(-1, 0, 0)], [Vector2i(0, 1), Vector3(0, 0, 1)], [Vector2i(0, -1), Vector3(0, 0, -1)]]:
			if tem.has(q + v[0]): continue
			var c = Vector3(q.x + 0.5, 0, q.y + 0.5) + v[1] * 0.5; var l: Vector3 = Vector3(v[1].z, 0, v[1].x) * 0.5; m.quad("concreto", c - l - Vector3(0, 0.05, 0), c + l - Vector3(0, 0.05, 0), c + l + Vector3(0, 0.05, 0), c - l + Vector3(0, 0.05, 0), v[1])
	malha_piso = m.no("pisos", false); add_child(malha_piso)

## Junta quadrados iguais em retângulos, para desenhar menos.
static func _retangulos(qs: Array, f: Callable) -> void:
	var resta = {}; for q in qs: resta[q] = true
	qs.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	for q: Vector2i in qs:
		if not resta.has(q): continue
		var w = 1; while resta.has(q + Vector2i(w, 0)): w += 1
		var h = 1
		while range(w).all(func(i): return resta.has(q + Vector2i(i, h))): h += 1
		for x in w: for y in h: resta.erase(q + Vector2i(x, y))
		f.call(q, w, h)

func _paredes() -> void:
	var linhas = {}
	for p in dados.paredes: linhas.get_or_add([p[0], p[2] if p[0] == "h" else p[1]], []).append({"u": int(p[1] if p[0] == "h" else p[2]), "t": int(p[3]), "c": int(p[4])})
	for k in linhas:
		var es: Array = linhas[k]; es.sort_custom(func(a, b): return a.u < b.u); var i = 0
		while i < es.size():
			var j = i; var l0 = _lados(k, es[i].u)
			while j + 1 < es.size() and es[j + 1].u == es[j].u + 1 and es[j + 1].c == es[i].c and _lados(k, es[j + 1].u) == l0: j += 1
			_trecho(k, es.slice(i, j + 1), l0); i = j + 1

func _lados(k: Array, u: int) -> Array:                    # [lado +nn coberto, lado -nn coberto]
	return [cobertos.has(Vector2i(u, k[1])), cobertos.has(Vector2i(u, k[1] - 1))] if k[0] == "h" else [cobertos.has(Vector2i(k[1] - 1, u)), cobertos.has(Vector2i(k[1], u))]

func _trecho(k: Array, es: Array, lados: Array) -> void:
	var u0: int = es[0].u; var u1: int = es[-1].u + 1; var tinta = Color(cat.tintas[es[0].c] if es[0].c < cat.tintas.size() else cat.tintas[0])
	var a = Vector2(u0, k[1]) if k[0] == "h" else Vector2(k[1], u0); var b = Vector2(u1, k[1]) if k[0] == "h" else Vector2(k[1], u1)
	var ext = "cal:" + tinta.lerp(Color("cdb79a"), 0.18).to_html(false); var inte = "int:" + tinta.lerp(Color("efe6d4"), 0.55).to_html(false); var vaos = []; var i = 0; var fora: bool = lados[0] != lados[1]
	while i < es.size():
		if es[i].t == 2: vaos.append([es[i].u - u0 + 0.05, 0.9, 0.0, 2.1, "porta", 1.0, "cor:3f7467" if fora else "carvalho"])
		elif es[i].t == 3:
			var j = i; while j + 1 < es.size() and es[j + 1].t == 3: j += 1
			vaos.append([es[i].u - u0 + 0.1, float(j - i) + 0.8, 0.88, 1.25, "janela"]); i = j
		i += 1
	recuo = 0.0 if fora or not lados[0] else 0.015
	parede(a, b, inte if lados[0] else ext, inte if lados[1] else ext, vaos, fora, ALTURA)
	var p: Dictionary = paredes[-1]; if fora and lados[0]: p.normal = -p.normal
	if not lados[0] and not lados[1]: p.fora = true

func _telhado() -> void:
	telhado.name = "telhado"; var resta = cobertos.duplicate(); var cor = "telha"
	while resta:
		var ini: Vector2i = resta.keys()[0]; var f = [ini]; resta.erase(ini); var g = []
		while f:
			var c: Vector2i = f.pop_back(); g.append(c)
			for v in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: if resta.has(c + v): resta.erase(c + v); f.append(c + v)
		var x0 = INF; var x1 = -INF; var z0 = INF; var z1 = -INF
		for q: Vector2i in g: x0 = minf(x0, q.x); x1 = maxf(x1, q.x + 1); z0 = minf(z0, q.y); z1 = maxf(z1, q.y + 1)
		if g.size() == int((x1 - x0) * (z1 - z0)): _aguas(x0, x1, z0, z1, cor)
		else:
			var m = Malha.new(); _retangulos(g, func(a: Vector2i, w: int, h: int): m.caixa("cal", Vector3(a.x + w / 2.0, ALTURA + 0.16, a.y + h / 2.0), Vector3(w + 0.3, 0.2, h + 0.3), 0.01)); telhado.add_child(m.no("laje"))

func _aguas(x0: float, x1: float, z0: float, z1: float, cor: String) -> void:
	var deitado = x1 - x0 >= z1 - z0; var A = Vector2(x0, x1) if deitado else Vector2(z0, z1); var B = Vector2(z0, z1) if deitado else Vector2(x0, x1); var yb = ALTURA + 0.05; var vao = (B.y - B.x) / 2; var meio = (B.x + B.y) / 2; var inc = 0.4; var bei = 0.6; var topo = yb + vao * inc + 0.05; var m = Malha.new()
	var P = func(a: float, y: float, b: float) -> Vector3: return Vector3(a, y, b) if deitado else Vector3(b, y, a)
	var a0 = A.x - 0.45; var a1 = A.y + 0.45
	for s: float in [-1.0, 1.0]:
		var b0 = meio + s * (vao + bei); var y0 = topo - (vao + bei) * inc; var n: Vector3 = P.call(0, 1.0, s * inc); n = n.normalized(); var g = Vector3(0, 0.06, 0); var L = sqrt(pow(vao + bei, 2) * (1 + inc * inc))
		m.quad(cor, P.call(a0, y0, b0) + g, P.call(a1, y0, b0) + g, P.call(a1, topo, meio) + g, P.call(a0, topo, meio) + g, n); m.quad("carvalho", P.call(a0, y0, b0) - g, P.call(a1, y0, b0) - g, P.call(a1, topo, meio) - g, P.call(a0, topo, meio) - g, -n)
		var c: Vector3 = P.call((a0 + a1) / 2, y0, b0); m.caixa("nogueira", c, P.call(a1 - a0, 0.17, 0.045).abs(), 0.008)
		for ponta in [a0, a1]:
			var q: Vector3 = (P.call(ponta, y0, b0) + P.call(ponta, topo, meio)) / 2; var ang = atan(inc) * s; m.caixa("nogueira", Vector3.ZERO, P.call(0.045, 0.17, L).abs(), 0.008, 2 if deitado else 0, Transform3D(Basis(Vector3.RIGHT, ang) if deitado else Basis(Vector3.BACK, -ang), q))
	var nt = int((a1 - a0) / 0.33)
	for i in nt:                                     # cumeeira
		var u = a0 + (i + 0.5) * (a1 - a0) / nt; var an = []
		for k in [[-0.18, 0.12], [0.18, 0.1]]: an.append(range(7).map(func(t): return P.call(u + k[0], topo + 0.03 + sin(PI * t / 6.0) * k[1], meio + cos(PI * t / 6.0) * (k[1] + 0.03))))
		m.casca(cor, an, false)
	var ext = "cal:" + Color(cat.tintas[dados.paredes[0][4]] if dados.paredes and int(dados.paredes[0][4]) < cat.tintas.size() else cat.tintas[0]).lerp(Color("cdb79a"), 0.18).to_html(false)
	for s: float in [-1.0, 1.0]:                       # empenas
		var a = (A.y + ESP / 2) if s > 0 else (A.x - ESP / 2); var n: Vector3 = P.call(s, 0.0, 0.0); var p = [P.call(a, yb, B.x - ESP / 2), P.call(a, yb, B.y + ESP / 2), P.call(a, topo - 0.05, meio)]; m.tri(ext, p, [n, n, n], [Vector2(B.x, 0), Vector2(B.y, 0), Vector2(meio, topo - yb)])
	telhado.add_child(m.no("aguas")); var fm = Malha.new(); fm.quad("branco", Vector3(x0, yb, z0), Vector3(x1, yb, z0), Vector3(x1, yb, z1), Vector3(x0, yb, z1), Vector3.DOWN); telhado.add_child(fm.no("forro"))

# ---------- objetos ----------
func por_objeto(o: Array) -> void:
	tirar_objeto(int(o[0])); var n = Objetos.criar(o[1], int(o[6]), o[7]); var t = Objetos.lugar(o[1], o[2], o[3], int(o[4])); add_child(n); n.transform = t; var d = cobertos.has(Vector2i(int(o[2]), int(o[3])))
	n.position.y = altura(t.origin.x, t.origin.z) + (_topo(int(o[2]), int(o[3])) if o[1] == "fogo" else 0.0); objetos[int(o[0])] = {"id": int(o[0]), "tipo": o[1], "x": int(o[2]), "z": int(o[3]), "rot": int(o[4]), "cor": int(o[6]), "est": o[7], "andar": int(o[8]), "no": n, "dentro": d}; n.visible = dentro_vis or not d

## Altura do móvel que ocupa o quadrado, para o fogo aparecer por cima dele.
func _topo(x: int, z: int) -> float:
	var r := 0.0
	for q in objetos.values(): var t = Objetos.tamanho(q.tipo, q.rot); if x >= q.x and z >= q.z and x < q.x + t.x and z < q.z + t.y and not cat.objetos[q.tipo].get("passa", false): r = maxf(r, minf(cat.objetos[q.tipo].h * 0.85, 1.3))
	return r

func tirar_objeto(id: int) -> void: if objetos.has(id): objetos[id].no.queue_free(); objetos.erase(id)

func mostrar_dentro(v: bool) -> void:
	if v == dentro_vis: return
	dentro_vis = v; for o in objetos.values(): if o.dentro: o.no.visible = v
