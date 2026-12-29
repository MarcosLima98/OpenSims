class_name Lote extends Casa
## Um lote da cidade montado a partir dos dados do servidor: pisos, paredes, portas, janelas, telhado e objetos.
const LOTE_L := 14; const LOTE_P := 16; const ALTURA := 2.6
var dados := {}; var cobertos = {}; var forro_de = {}; var objetos = {}; var dentro_vis = true; var malha_piso: Node3D; var grama: Node3D; var regrama = false; var cercas: Node3D
static var cat := {}
## Cada andar fora do térreo é outro Lote, filho deste, com os dados já no chão dele. Na rede, o andar vem somado em z: z + FAIXA x andar.
const FAIXA := 1000; const PE := 2.8
var andar := 0; var andares := {}; var escadas := {}; var terreo: Lote; var furos := {}; var aberto := false; var visto := 99; var bruto := {}
static func andar_de(z: int) -> int: return floori(z / float(FAIXA))
static func do_andar(d: Dictionary, a: int) -> Dictionary:
	var r := d.duplicate(); r.paredes = []; r.pisos = []; if a: r.relevo = []
	for p in d.paredes: if andar_de(int(p[2])) == a: r.paredes.append([p[0], p[1], int(p[2]) - a * FAIXA, p[3], p[4]])
	for p in d.pisos: if andar_de(int(p[1])) == a: r.pisos.append([p[0], int(p[1]) - a * FAIXA, p[2]])
	return r
func nivel(a: int) -> Lote:
	if a == 0: return self
	if not andares.has(a): var n := Lote.new(); n.andar = a; n.terreo = self; n.position.y = a * PE; n.dados = do_andar(bruto, a); n.piso_y = 0.05; andares[a] = n; add_child(n)
	return andares[a]
func niveis() -> Array: return [self] + andares.values()
func todos_objetos() -> Array:
	var r := []
	for n in niveis(): r.append_array(n.objetos.values())
	return r
func achar(id: int) -> Dictionary:
	for n in niveis(): if n.objetos.has(id): return n.objetos[id]
	return {}

func receber(d: Dictionary) -> void:
	var tem := {}; for p in d.paredes: tem[andar_de(int(p[2]))] = true
	for p in d.pisos: tem[andar_de(int(p[1]))] = true
	bruto = d; if not dados: dados = do_andar(d, 0)
	for a in tem: nivel(a)
	refazer_andares()
## Refaz tudo, de cima para baixo, porque o telhado depende do andar de cima e o vão depende das escadas.
func refazer_andares() -> void:
	var as_ := andares.keys(); as_.sort(); as_.reverse()
	for a in as_: _furar(a)
	_furar(0)
	for a in as_: if a > 0: andares[a].atualizar(do_andar(bruto, a))
	sumiu = false; atualizar(do_andar(bruto, 0))
	for a in as_: if a < 0: andares[a].atualizar(do_andar(bruto, a))
func _furar(a: int) -> void:
	var n := nivel(a); n.furos.clear(); var b: Variant = self if a == 1 else andares.get(a - 1); if b == null: return
	for o in b.objetos.values(): if cat.objetos[o.tipo].get("escada", false): var t := Objetos.tamanho(o.tipo, o.rot); for x in int(t.x): for z in int(t.y): n.furos[Vector2i(o.x + x, o.z + z)] = true
func _acima() -> Lote: var t: Lote = terreo if terreo else self; return t.andares.get(andar + 1) if andar != -1 else null

static func de_piso(t: String) -> String: return {"madeira": "taco", "ladrilho": "granilite", "barro": "ceramica", "pedra": "piso:c9bda8", "azulejo": "azulejo"}.get(t, "piso:" + str(cat.pisos.get(t, {"cor": "#a7a49b"}).cor).substr(1))

func _limpar(n: Node) -> void: if n: n.queue_free()

func atualizar(d: Dictionary) -> void:
	dados = d; piso_y = 0.05; chao_y = andar * PE; vidro = "vidro" if d.vago else "vidro_aceso"
	for p in paredes: p.no.queue_free(); for e in p.extras: if is_instance_valid(e) and not e.has_meta("obj"): e.queue_free()
	paredes.clear(); _limpar(malha_piso); _limpar(cercas); _limpar(telhado); telhado = Node3D.new(); add_child(telhado); _limpar(grama); grama = null; regrama = true
	relevo.clear(); for r in d.get("relevo", []): relevo[Vector2i(r[0], r[1])] = int(r[2])
	_cobrir(); _pisos(); _paredes(); _cercas(); _telhado(); _terreno()
	for o in objetos.values(): o.dentro = cobertos.has(Vector2i(o.x, o.z)); _assentar(o)
	dentro_vis = not dentro_vis; mostrar_dentro(not dentro_vis)

## Paredes tortas, com as mesmas contas de servidor/formas.py: "d" e "e" são as diagonais do quadrado, "cRQ" é um quarto de
## círculo de raio R em volta do canto, no lado Q.
const SINAIS := [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1)]
static func torta(o: String) -> bool: return o != "h" and o != "v"
static func raio(o: String) -> int: return int(o[1])
static func forma_vale(o: String) -> bool: return o in ["h", "v", "d", "e"] or (o.length() == 3 and o[0] == "c" and o[1] in "23456" and o[2] in "0123")
static func celulas(o: String, x: int, z: int) -> Array:
	if not torta(o): return [Vector2i(x, z)]
	if o in ["d", "e"]: return [Vector2i(x, z)]
	var r := raio(o); var s: Vector2i = SINAIS[int(o[2])]; var c := []
	for i in r: for j in r: if Vector2(i, j).length() < r - 0.0001 and Vector2(i + 1, j + 1).length() > r + 0.0001: c.append(Vector2i(x + (i if s.x > 0 else -i - 1), z + (j if s.y > 0 else -j - 1)))
	return c
static func lado(o: String, x: int, z: int, p: Vector2) -> bool:
	if o == "d": return p.x - x > p.y - z
	if o == "e": return p.x - x + p.y - z < 1
	return p.distance_to(Vector2(x, z)) < raio(o)
static func metros(o: String) -> float: return 1.0 if not torta(o) else 1.4 if o in ["d", "e"] else ceilf(raio(o) * PI / 2)
## Os pedaços retos com que a parede é desenhada: [começo, fim].
static func tracos(o: String, x: int, z: int) -> Array:
	var a := Vector2(x, z)
	if o == "h": return [[a, a + Vector2(1, 0)]]
	if o == "v": return [[a, a + Vector2(0, 1)]]
	if o == "d": return [[a, a + Vector2(1, 1)]]
	if o == "e": return [[a + Vector2(1, 0), a + Vector2(0, 1)]]
	var r := raio(o); var n := r * 2; var pts := []; var s: Vector2i = SINAIS[int(o[2])]
	for i in n + 1: var g := PI / 2 * i / n; pts.append(a + Vector2(cos(g) * s.x, sin(g) * s.y) * r)
	return range(n).map(func(i): return [pts[i], pts[i + 1]])
static func distancia(o: String, x: int, z: int, p: Vector2) -> float:
	var m := INF
	for t in tracos(o, x, z): m = minf(m, p.distance_to(Geometry2D.get_closest_point_to_segment(p, t[0], t[1])))
	return m

## Quadrados fechados por paredes: os que não alcançam a borda do lote. Um quadrado cortado por parede torta tem dois lados;
## corte guarda a parede que passa nele, e meia, o lado fechado quando só um deles está.
var corte := {}; var meia := {}
func _cobrir() -> void:
	corte.clear(); meia.clear(); cobertos.clear(); var muro := {}
	for p in dados.paredes:
		if p[3] >= 5: continue
		if torta(p[0]): for c in celulas(p[0], p[1], p[2]): corte[c] = p
		else: muro["%s,%d,%d" % [p[0], p[1], p[2]]] = true
	var x0 := int(dados.x); var z0 := int(dados.z); var fora := {}; var f := [[Vector2i(x0 - 1, z0 - 1), 0]]; fora[f[0]] = true
	var parte := func(q: Vector2i, p: Vector2) -> int: return 0 if not corte.has(q) else 1 if lado(corte[q][0], corte[q][1], corte[q][2], p) else 2
	while f:
		var no: Array = f.pop_back(); var c: Vector2i = no[0]
		for v in [[1, 0, "v,%d,%d" % [c.x + 1, c.y]], [-1, 0, "v,%d,%d" % [c.x, c.y]], [0, 1, "h,%d,%d" % [c.x, c.y + 1]], [0, -1, "h,%d,%d" % [c.x, c.y]]]:
			var q := c + Vector2i(v[0], v[1])
			if q.x < x0 - 1 or q.y < z0 - 1 or q.x > x0 + LOTE_L or q.y > z0 + LOTE_P or muro.has(v[2]): continue
			if not corte.has(c) and not corte.has(q):
				if not fora.has([q, 0]): fora[[q, 0]] = true; f.append([q, 0])
				continue
			for i in 8:
				var t := (i + 0.5) / 8.0; var p := Vector2(c.x + maxi(v[0], 0), c.y + t) if v[0] else Vector2(c.x + t, c.y + maxi(v[1], 0))
				if parte.call(c, p) != no[1]: continue
				var n := [q, parte.call(q, p)]
				if not fora.has(n): fora[n] = true; f.append(n)
	for x in range(x0, x0 + LOTE_L): for z in range(z0, z0 + LOTE_P): var q := Vector2i(x, z); if not corte.has(q) and not fora.has([q, 0]): cobertos[q] = true
	for q: Vector2i in corte:
		var a: bool = not fora.has([q, 1]); var b: bool = not fora.has([q, 2])
		for k in 2:                                     # um lado tão fino que não encosta em nada segue o outro
			var tem := false; for i in 8: var t := (i + 0.5) / 8.0; for p in [Vector2(t, 0), Vector2(t, 1), Vector2(0, t), Vector2(1, t)]: if parte.call(q, Vector2(q) + p) == k + 1: tem = true
			if not tem and k == 0: a = b
			elif not tem: b = a
		if a or b: cobertos[q] = true
		if a != b: meia[q] = a

## O pedaço do quadrado que fica desse lado da parede, como leque de triângulos: o primeiro ponto é o vértice comum.
func _recorte(q: Vector2i, qual: bool) -> Array:
	var w: Array = corte[q]; var o: String = w[0]; var cs := [Vector2(q), Vector2(q) + Vector2(1, 0), Vector2(q) + Vector2(1, 1), Vector2(q) + Vector2(0, 1)]
	var linha := []; if o == "d": linha = [cs[0], cs[2]]
	elif o == "e": linha = [cs[1], cs[3]]
	else:
		for t in tracos(o, w[1], w[2]): var pol := Geometry2D.intersect_polyline_with_polygon(PackedVector2Array(t), PackedVector2Array(cs)); for l in pol: for p in l: linha.append(p)
	var centro := Vector2(w[1], w[2]); var pts := linha + cs.filter(func(p): return lado(o, w[1], w[2], p) == qual and not (not o[0] == "c" and p in linha))
	var ap: Vector2
	if o[0] == "c": var ord := cs.duplicate(); ord.sort_custom(func(a, b): return a.distance_squared_to(centro) < b.distance_squared_to(centro)); ap = ord[0] if qual else ord[3]
	else: ap = pts[-1]
	var meio := Vector2.ZERO; for p in cs: meio += p / 4.0
	var eixo := (meio - ap).angle(); var resto := pts.filter(func(p): return p.distance_to(ap) > 0.001); resto.sort_custom(func(a, b): return wrapf((a - ap).angle() - eixo, -PI, PI) < wrapf((b - ap).angle() - eixo, -PI, PI))
	return [ap] + resto
func _leque(m: Malha, mat: String, q: Vector2i, y: float, n := Vector3.UP) -> void:
	var l := _recorte(q, meia[q]); for i in range(1, l.size() - 1): var t := [l[0], l[i], l[i + 1]]; m.tri(mat, t.map(func(p): return Vector3(p.x, y, p.y)), [n, n, n], t)

func altura(x: float, z: float) -> float: var q = Vector2i(floori(x), floori(z)); return 0.05 if cobertos.has(q) or forro_de.has(q) else morro(x, z)

## Relevo: cada canto de quadrado tem uma altura, em degraus de 25 cm. Cada quadrado são dois triângulos, divididos de
## (0, 0) a (1, 1); morro() e a malha usam a mesma divisão, para ninguém flutuar nem afundar.
const DEGRAU := 0.25
var relevo := {}; var malha_relevo: MeshInstance3D; static var mat_relevo: ShaderMaterial
func canto(x: int, z: int) -> float: return relevo.get(Vector2i(x, z), 0) * DEGRAU
func morro(x: float, z: float) -> float:
	if relevo.is_empty(): return 0.0
	var i := floori(x); var k := floori(z); var u := x - i; var v := z - k; var a := canto(i, k); var c := canto(i + 1, k + 1)
	if u > v: var b := canto(i + 1, k); return a + (b - a) * u + (c - b) * v
	var d := canto(i, k + 1); return a + (d - a) * v + (c - d) * u
func inclinacao(x: float, z: float) -> Vector3: return Vector3(morro(x - 0.3, z) - morro(x + 0.3, z), 0.6, morro(x, z - 0.3) - morro(x, z + 0.3)).normalized()
func inclinado(x: int, z: int) -> bool: return relevo.has(Vector2i(x, z)) or relevo.has(Vector2i(x + 1, z)) or relevo.has(Vector2i(x, z + 1)) or relevo.has(Vector2i(x + 1, z + 1))
func quadrados_do_relevo() -> Array:
	var r := {}
	for c: Vector2i in relevo: for v in [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]: r[c + v] = true
	return r.keys()
func _terreno() -> void:
	_limpar(malha_relevo); malha_relevo = null
	if relevo.is_empty(): return
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Vector2i in quadrados_do_relevo():
		for v in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			var x: int = q.x + v[0]; var z: int = q.y + v[1]
			s.set_normal(Vector3(canto(x - 1, z) - canto(x + 1, z), 2.0, canto(x, z - 1) - canto(x, z + 1)).normalized()); s.add_vertex(Vector3(x, canto(x, z) - 0.02, z))
	malha_relevo = MeshInstance3D.new(); malha_relevo.name = "relevo"; malha_relevo.mesh = s.commit(); malha_relevo.material_override = mat_relevo; add_child(malha_relevo)
func _assentar(o: Dictionary) -> void:
	var t := Objetos.lugar(o.tipo, o.x, o.z, o.rot).origin; o.no.position.y = altura(t.x, t.z) + (_topo(o.x, o.z) if o.tipo == "fogo" else 0.0)

func _pisos() -> void:
	var m = Malha.new(); forro_de.clear(); var por = {}
	var agua = {}; for p in dados.pisos: if cat.pisos.get(p[2], {}).get("agua", false): agua[Vector2i(p[0], p[1])] = true
	for p in dados.pisos: forro_de[Vector2i(p[0], p[1])] = p[2]; if not agua.has(Vector2i(p[0], p[1])) and not furos.has(Vector2i(p[0], p[1])): por.get_or_add(p[2], []).append(Vector2i(p[0], p[1]))
	for t in por:
		for q in por[t]: if meia.has(q): _leque(m, de_piso(t), q, 0.05); if andar > 0: _leque(m, "branco", q, -0.15, Vector3.DOWN)
		por[t] = por[t].filter(func(q): return not meia.has(q))
	for t in por: _retangulos(por[t], func(a: Vector2i, w: int, h: int): m.quad(de_piso(t), Vector3(a.x, 0.05, a.y), Vector3(a.x + w, 0.05, a.y), Vector3(a.x + w, 0.05, a.y + h), Vector3(a.x, 0.05, a.y + h), Vector3.UP, Vector2(a.x, a.y)))
	_piscina(m, agua)
	for t in por: if andar > 0: _retangulos(por[t], func(a: Vector2i, w: int, h: int): m.caixa("branco", Vector3(a.x + w / 2.0, -0.055, a.y + h / 2.0), Vector3(w + ESP, 0.19, h + ESP), 0.0))
	var nus = [] if andar else cobertos.keys().filter(func(q): return not forro_de.has(q) and not furos.has(q))
	for q in nus: if meia.has(q): _leque(m, "concreto", q, 0.045)
	nus = nus.filter(func(q): return not meia.has(q))
	_retangulos(nus, func(a: Vector2i, w: int, h: int): m.quad("concreto", Vector3(a.x, 0.045, a.y), Vector3(a.x + w, 0.045, a.y), Vector3(a.x + w, 0.045, a.y + h), Vector3(a.x, 0.045, a.y + h), Vector3.UP, Vector2(a.x, a.y)))
	var tem = {}; for q in forro_de: tem[q] = true
	if andar == 0: for q in cobertos: tem[q] = true
	for q in agua: tem.erase(q)
	if andar == -1: _terra(m, tem)
	for q: Vector2i in tem:                         # beirada do piso
		if meia.has(q): continue
		for v in [[Vector2i(1, 0), Vector3(1, 0, 0)], [Vector2i(-1, 0), Vector3(-1, 0, 0)], [Vector2i(0, 1), Vector3(0, 0, 1)], [Vector2i(0, -1), Vector3(0, 0, -1)]]:
			if tem.has(q + v[0]) or agua.has(q + v[0]): continue
			var c = Vector3(q.x + 0.5, 0, q.y + 0.5) + v[1] * 0.5; var l: Vector3 = Vector3(v[1].z, 0, v[1].x) * 0.5; m.quad("concreto", c - l - Vector3(0, 0.05, 0), c + l - Vector3(0, 0.05, 0), c + l + Vector3(0, 0.05, 0), c - l + Vector3(0, 0.05, 0), v[1])
	if furos: _parapeito(m)
	malha_piso = m.no("pisos", false); add_child(malha_piso)

## Corrimão em volta do vão da escada, menos na chegada.
func _parapeito(m: Malha) -> void:
	var t0: Lote = terreo if terreo else self; var b: Lote = t0 if andar == 1 else t0.andares.get(andar - 1); if b == null: return
	for o in b.objetos.values():
		if not cat.objetos[o.tipo].get("escada", false): continue
		var t := Objetos.lugar(o.tipo, o.x, o.z, o.rot)
		for l in [[Vector3(-0.5, 0, 2), Vector3(0.5, 0, 2)], [Vector3(-0.5, 0, 2), Vector3(-0.5, 0, -2)], [Vector3(0.5, 0, 2), Vector3(0.5, 0, -2)]]:
			var p: Vector3 = t * l[0]; var q: Vector3 = t * l[1]; var meio := (p + q) / 2; var k := [["v", roundi(p.x), floori(minf(p.z, q.z))]] if absf(p.x - q.x) < 0.1 else [["h", floori(minf(p.x, q.x)), roundi(p.z)]]
			if dados.paredes.any(func(w): return w[0] == k[0][0] and w[1] == k[0][1] and w[2] == k[0][2]): continue
			m.caixa("nogueira", meio + Vector3(0, 0.95, 0), (q - p).abs() + Vector3(0.05, 0.05, 0.05), 0.012, 0); var n := maxi(2, roundi(p.distance_to(q) / 0.25))
			for i in n + 1: var c := p.lerp(q, i / float(n)); m.caixa("grafite", c + Vector3(0, 0.5, 0), Vector3(0.02, 0.88, 0.02), 0.0)

## No porão: a terra em volta do que foi cavado. As faces olham para dentro, então as da frente não tapam a vista.
func _terra(m: Malha, tem: Dictionary) -> void:
	var resto := []; var x0 := int(dados.x); var z0 := int(dados.z)
	for x in range(x0, x0 + LOTE_L): for z in range(z0, z0 + LOTE_P): if not tem.has(Vector2i(x, z)): resto.append(Vector2i(x, z))
	_limpar(cima); var t := Malha.new()
	_retangulos(resto, func(a: Vector2i, w: int, h: int): t.quad("terra", Vector3(a.x, PE - 0.04, a.y), Vector3(a.x + w, PE - 0.04, a.y), Vector3(a.x + w, PE - 0.04, a.y + h), Vector3(a.x, PE - 0.04, a.y + h), Vector3.UP, Vector2(a.x, a.y)))
	cima = t.no("terra", false); add_child(cima)
	for q: Vector2i in tem:
		for v in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]:
			if tem.has(q + v): continue
			var c := Vector3(q.x + 0.5 + v.x * 0.5, 0, q.y + 0.5 + v.y * 0.5); var l := Vector3(v.y, 0, v.x) * 0.5; var n := Vector3(-v.x, 0, -v.y)
			m.quad("concreto_porao", c - l, c + l, c + l + Vector3(0, PE - 0.04, 0), c - l + Vector3(0, PE - 0.04, 0), n)

## Água na altura do gramado, com uma borda de pedra em volta. O fundo não aparece: a água é escura.
func _piscina(m: Malha, agua: Dictionary) -> void:
	_retangulos(agua.keys(), func(a: Vector2i, w: int, h: int): m.quad("agua:3f9db0", Vector3(a.x, 0.035, a.y), Vector3(a.x + w, 0.035, a.y), Vector3(a.x + w, 0.035, a.y + h), Vector3(a.x, 0.035, a.y + h), Vector3.UP, Vector2(a.x, a.y)))
	for q: Vector2i in agua:
		for v in [[Vector2i(1, 0), Vector3(1, 0, 0)], [Vector2i(-1, 0), Vector3(-1, 0, 0)], [Vector2i(0, 1), Vector3(0, 0, 1)], [Vector2i(0, -1), Vector3(0, 0, -1)]]:
			if agua.has(q + v[0]): continue
			var d: Vector3 = v[1]; var c = Vector3(q.x + 0.5, 0.045, q.y + 0.5) + d * 0.42; m.caixa("pedra", c, Vector3(1.0, 0.09, 0.16) if d.x == 0 else Vector3(0.16, 0.09, 1.0), 0.012); m.caixa("azulejo", c - d * 0.09 - Vector3(0, 0.01, 0), Vector3(1.0, 0.05, 0.02) if d.x == 0 else Vector3(0.02, 0.05, 1.0), 0.0)

## Cercas de ripas, portões entreabertos e muretas.
func _cercas() -> void:
	var m = Malha.new(); var postes = {}
	for p in dados.paredes:
		if p[3] < 5: continue
		for tr in tracos(p[0], p[1], p[2]): _cerca(m, p, tr, postes)
	cercas = m.no("cercas"); add_child(cercas)
func _cerca(m: Malha, p: Array, tr: Array, postes: Dictionary) -> void:
		var dir: Vector2 = tr[1] - tr[0]; var eixo := Basis(Vector3.UP, -dir.angle()); eixo.x *= dir.length(); var base := Transform3D(eixo, Vector3(tr[0].x, altura(p[1] + 0.5, p[2] + 0.5) * 0.5, tr[0].y)); var tinta = Color(cat.tintas[p[4]] if p[4] < cat.tintas.size() else cat.tintas[0])
		if p[3] == 7:
			var cal = "cal:" + tinta.lerp(Color("cdb79a"), 0.18).to_html(false); m.caixa(cal, Vector3(0.5, 0.35, 0), Vector3(1.0 + ESP, 0.7, ESP), 0.004, -1, base); m.caixa("concreto", Vector3(0.5, 0.73, 0), Vector3(1.0 + ESP + 0.06, 0.07, ESP + 0.08), 0.012, -1, base); return
		var mad = "verniz:" + tinta.lerp(Color("f4ead5"), 0.35).to_html(false)
		for u in [0, 1]: var q: Vector3 = (base * Vector3(u, 0, 0)).snappedf(0.01); if not postes.has(q): postes[q] = true; m.caixa(mad, q + Vector3(0, 0.5, 0), Vector3(0.09, 1.0, 0.09), 0.012, 1); m.caixa(mad, q + Vector3(0, 1.02, 0), Vector3(0.12, 0.04, 0.12), 0.012, 1)
		var t = base * Transform3D(Basis(Vector3.UP, 1.05), Vector3(0.06, 0, 0)) if p[3] == 6 else base; var ini = 0.0 if p[3] == 6 else 0.05; var comp = 0.88 if p[3] == 6 else 0.9
		for y in [0.28, 0.72]: m.caixa(mad, Vector3(ini + comp / 2, y, 0), Vector3(comp, 0.07, 0.03), 0.005, 0, t)
		for i in 5: var alto = 0.86 + (0.05 if p[3] == 6 else 0.0) * sin(PI * (i + 0.5) / 5.0); m.caixa(mad, Vector3(ini + comp * (i + 0.5) / 5.0, 0.08 + alto / 2, 0.026), Vector3(0.095, alto, 0.022), 0.008, 1, t)
		if p[3] == 6: m.caixa(mad, Vector3(ini + comp / 2, 0.5, -0.004), Vector3(0.96, 0.055, 0.024), 0.004, 0, t * Transform3D(Basis(Vector3.BACK, 0.46), Vector3(-0.17, 0.11, 0))); m.caixa("latao", Vector3(ini + comp - 0.05, 0.74, 0.045), Vector3(0.09, 0.025, 0.02), 0.006, 0, t)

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
	_tortas()
	for p in dados.paredes: if p[3] < 5 and not torta(p[0]): linhas.get_or_add([p[0], p[2] if p[0] == "h" else p[1]], []).append({"u": int(p[1] if p[0] == "h" else p[2]), "t": int(p[3]), "c": int(p[4])})
	for k in linhas:
		var es: Array = linhas[k]; es.sort_custom(func(a, b): return a.u < b.u); var i = 0
		while i < es.size():
			var j = i; var l0 = _lados(k, es[i].u)
			while j + 1 < es.size() and es[j + 1].u == es[j].u + 1 and es[j + 1].c == es[i].c and _lados(k, es[j + 1].u) == l0: j += 1
			_trecho(k, es.slice(i, j + 1), l0); i = j + 1

func _lados(k: Array, u: int) -> Array:                    # [lado +nn coberto, lado -nn coberto]
	return [cobertos.has(Vector2i(u, k[1])), cobertos.has(Vector2i(u, k[1] - 1))] if k[0] == "h" else [cobertos.has(Vector2i(k[1] - 1, u)), cobertos.has(Vector2i(k[1], u))]

## Diagonais em seguida viram uma parede só; cada curva é feita de pedaços retos curtos.
func _tortas() -> void:
	var retas := {}
	for p in dados.paredes:
		if p[3] >= 5 or not torta(p[0]): continue
		var tinta := Color(cat.tintas[p[4]] if p[4] < cat.tintas.size() else cat.tintas[0])
		if p[0] in ["d", "e"]: retas.get_or_add([p[0], p[1] - p[2] if p[0] == "d" else p[1] + p[2]], []).append(p); continue
		recuo = ESP / 2 - 0.012; rente = 0.0
		for t in tracos(p[0], p[1], p[2]):
			var comp: float = t[0].distance_to(t[1]); _erguer(t[0], t[1], tinta, _lados_torta(p, t), [[0.08, comp - 0.16, 0.88, 1.25, "janela"]] if p[3] == 3 else []); _base_torta(t)
		recuo = 0.0; rente = ESP / 2
	for k in retas:
		var es: Array = retas[k]; es.sort_custom(func(a, b): return a[2] < b[2]); var i := 0
		while i < es.size():
			var t0: Array = tracos(es[i][0], es[i][1], es[i][2])[0]; var l0 := _lados_torta(es[i], t0); var j := i
			while j + 1 < es.size() and es[j + 1][2] == es[j][2] + 1 and es[j + 1][4] == es[i][4] and _lados_torta(es[j + 1], tracos(es[j + 1][0], es[j + 1][1], es[j + 1][2])[0]) == l0: j += 1
			var vaos := []; for n in range(i, j + 1): if es[n][3] == 3: vaos.append([(n - i) * sqrt(2.0) + 0.2, 1.01, 0.88, 1.25, "janela"])
			var t := [t0[0], tracos(es[j][0], es[j][1], es[j][2])[0][1]]; _erguer(t[0], t[1], Color(cat.tintas[es[i][4]] if es[i][4] < cat.tintas.size() else cat.tintas[0]), l0, vaos); _base_torta(t); i = j + 1

func _lados_torta(p: Array, t: Array) -> Array:
	var meio: Vector2 = (t[0] + t[1]) / 2; var d: Vector2 = (t[1] - t[0]).normalized(); var nn := Vector2(-d.y, d.x); var r := []
	for s in [1, -1]:
		var u: Vector2 = meio + nn * 0.12 * s; var q := Vector2i(u.floor()); r.append(cobertos.has(q) and (not meia.has(q) or meia[q] == lado(corte[q][0], corte[q][1], corte[q][2], u)))
	return r
## No andar de cima, tapa a fresta entre a parede de baixo e esta.
func _base_torta(t: Array) -> void:
	if andar <= 0: return
	var m := Malha.new(); var d: Vector2 = t[1] - t[0]; m.caixa("branco", Vector3(d.length() / 2, -0.055, 0), Vector3(d.length() + 0.05, 0.19, ESP), 0.0, -1, Transform3D(Basis(Vector3.UP, -d.angle()), Vector3(t[0].x, 0, t[0].y))); malha_piso.add_child(m.no("base"))

func _trecho(k: Array, es: Array, lados: Array) -> void:
	var u0: int = es[0].u; var u1: int = es[-1].u + 1; var tinta = Color(cat.tintas[es[0].c] if es[0].c < cat.tintas.size() else cat.tintas[0])
	var a = Vector2(u0, k[1]) if k[0] == "h" else Vector2(k[1], u0); var b = Vector2(u1, k[1]) if k[0] == "h" else Vector2(k[1], u1)
	var vaos = []; var i = 0; var fora: bool = lados[0] != lados[1]
	while i < es.size():
		if es[i].t == 2: vaos.append([es[i].u - u0 + 0.05, 0.9, 0.0, 2.1, "porta", 1.0, "cor:3f7467" if fora else "carvalho"])
		elif es[i].t == 3:
			var j = i; while j + 1 < es.size() and es[j + 1].t == 3: j += 1
			vaos.append([es[i].u - u0 + 0.1, float(j - i) + 0.8, 0.88, 1.25, "janela"]); i = j
		i += 1
	recuo = 0.0 if fora or not lados[0] else 0.015
	_erguer(a, b, tinta, lados, vaos)

## lados: se é coberto do lado da normal (+nn de Casa.parede) e do outro.
func _erguer(a: Vector2, b: Vector2, tinta: Color, lados: Array, vaos: Array) -> void:
	var ext = "cal:" + tinta.lerp(Color("cdb79a"), 0.18).to_html(false); var inte = "int:" + tinta.lerp(Color("efe6d4"), 0.55).to_html(false); var fora: bool = lados[0] != lados[1]
	parede(a, b, inte if lados[0] else ext, inte if lados[1] else ext, vaos, fora, ALTURA)
	var p: Dictionary = paredes[-1]; if fora and lados[0]: p.normal = -p.normal
	if not lados[0] and not lados[1]: p.fora = true

func _telhado() -> void:
	telhado.name = "telhado"; var cheio := _cheio(); var resta = cheio.duplicate(); if andar < 0: return
	var es: Array = dados.telhado if dados.tipo == "casa" else ["duas", 0, 1]; var T: Dictionary = cat.telhados; var cor: String = "telha" if int(es[1]) == 0 else "telha:" + str(T.cores[int(es[1])].cor).substr(1); var inc: float = T.alturas[int(es[2])].inc
	var em_cima := {}; if sobe_existe(): for p in _acima().dados.pisos: em_cima[Vector2i(p[0], p[1])] = true
	var sobe := _acima(); if sobe: for p in sobe.dados.pisos: resta.erase(Vector2i(p[0], p[1]))
	if sobe: for q in sobe.furos: resta.erase(q)
	var misto := resta.size() < cheio.size()              # com andar em cima, o que sobra vira uma aba encostada na parede
	while resta:
		var ini: Vector2i = resta.keys()[0]; var f = [ini]; resta.erase(ini); var g = []
		while f:
			var c: Vector2i = f.pop_back(); g.append(c)
			for v in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: if resta.has(c + v): resta.erase(c + v); f.append(c + v)
		var x0 = INF; var x1 = -INF; var z0 = INF; var z1 = -INF
		for q: Vector2i in g: x0 = minf(x0, q.x); x1 = maxf(x1, q.x + 1); z0 = minf(z0, q.y); z1 = maxf(z1, q.y + 1)
		if es[0] in ["duas", "lado"] and not misto and g.size() == int((x1 - x0) * (z1 - z0)): _aguas(x0, x1, z0, z1, cor, inc, (x1 - x0 >= z1 - z0) == (es[0] == "duas"))
		elif es[0] != "laje" and dados.tipo == "casa": _abas(g, em_cima, cor, inc, misto)
		else:
			var m = Malha.new(); _retangulos(g, func(a: Vector2i, w: int, h: int): m.caixa("cal", Vector3(a.x + w / 2.0, ALTURA + 0.16, a.y + h / 2.0), Vector3(w + 0.3, 0.2, h + 0.3), 0.01)); telhado.add_child(m.no("laje"))

## O telhado cobre também o canto de fora das paredes tortas, como uma varandinha, para seguir reto.
func _cheio() -> Dictionary:
	var r := cobertos.duplicate(); var corridas := {}
	for p in dados.paredes:
		if p[3] >= 5 or not torta(p[0]): continue
		var qs := celulas(p[0], p[1], p[2])
		if p[0] in ["d", "e"]: corridas.get_or_add([p[0], p[1] - p[2] if p[0] == "d" else p[1] + p[2]], []).append(qs[0]); continue
		if not qs.any(func(q): return meia.get(q, false)): continue
		var n := raio(p[0]); var s: Vector2i = SINAIS[int(p[0][2])]
		for i in n: for j in n: r[Vector2i(p[1] + (i if s.x > 0 else -i - 1), p[2] + (j if s.y > 0 else -j - 1))] = true
	for k in corridas:
		var qs: Array = corridas[k]; qs.sort_custom(func(a, b): return a.y < b.y); var i := 0
		while i < qs.size():
			var j := i; while j + 1 < qs.size() and qs[j + 1].y == qs[j].y + 1: j += 1
			if j - i < 6 and meia.has(qs[i]):
				var dentro: bool = meia[qs[i]]          # o lado de cima da diagonal; o canto de fora é o de baixo
				for a in range(i, j + 1): for b in range(i, a): r[Vector2i(qs[b].x, qs[a].y) if dentro else Vector2i(qs[a].x, qs[b].y)] = true
			i = j + 1
	return r

func sobe_existe() -> bool: return _acima() != null

## Telhado que cai para todos os lados, em qualquer desenho de cômodo: a altura cresce com a distância até a beirada.
## Trabalha em quadradinhos de meio metro. Onde há andar em cima, conta como dentro, e a aba sobe na direção da parede.
func _abas(g: Array, em_cima: Dictionary, cor: String, inc: float, misto: bool) -> void:
	var H := {}; var B := {}; var yb := ALTURA + 0.05; var m := Malha.new()
	for q in em_cima: for i in 2: for k in 2: B[Vector2i(q.x * 2 + i, q.y * 2 + k)] = true
	for q: Vector2i in g: for i in range(-1, 3): for k in range(-1, 3): var c := Vector2i(q.x * 2 + i, q.y * 2 + k); if not B.has(c): H[c] = true
	var tem := func(c: Vector2i) -> bool: return H.has(c) or B.has(c)
	var D := {}; var f := []; var pontos := {}
	for c in H.keys() + B.keys(): for v in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]: pontos[c + v] = true
	for p: Vector2i in pontos: if not (tem.call(p) and tem.call(p - Vector2i(1, 0)) and tem.call(p - Vector2i(0, 1)) and tem.call(p - Vector2i(1, 1))): D[p] = 0; f.append(p)
	var n := 0
	while n < f.size():
		var p: Vector2i = f[n]; n += 1
		for i in range(-1, 2): for k in range(-1, 2): var q := p + Vector2i(i, k); if pontos.has(q) and not D.has(q): D[q] = D[p] + 1; f.append(q)
	var teto := 0.8 if misto else 99.0
	var P := func(p: Vector2i) -> Vector3: return Vector3(p.x * 0.5, yb + 0.06 + minf((D[p] - 1) * 0.5 * inc, teto), p.y * 0.5)
	var face := func(mat: String, a: Vector3, b: Vector3, c: Vector3, baixo: float) -> void:
		var no := (b - a).cross(c - a).normalized(); if no.y < 0: no = -no
		var de_x := absf(no.x) > absf(no.z); var k := 1.0 / maxf(no.y, 0.2); var d := Vector3(0, baixo, 0); if baixo: no = -no
		m.tri(mat, [a - d, b - d, c - d], [no, no, no], [a, b, c].map(func(v): return Vector2(v.z, v.x * k) if de_x else Vector2(v.x, v.z * k)))
	for c: Vector2i in H:
		var q := [c, c + Vector2i(1, 0), c + Vector2i(1, 1), c + Vector2i(0, 1)]; var h := q.map(func(v): return D[v]); var impar := 0
		for i in 4: if h[(i + 1) % 4] == h[(i + 2) % 4] and h[(i + 2) % 4] == h[(i + 3) % 4] and h[i] != h[(i + 1) % 4]: impar = i; if h[i] > h[(i + 1) % 4] and P.call(q[i]).y > P.call(q[(i + 1) % 4]).y: m.tubo(cor, [P.call(q[i]), P.call(q[(i + 2) % 4])], 0.07, 6)
		var a: Vector3 = P.call(q[impar]); var b: Vector3 = P.call(q[(impar + 1) % 4]); var e: Vector3 = P.call(q[(impar + 2) % 4]); var d: Vector3 = P.call(q[(impar + 3) % 4])
		face.call(cor, a, b, e, 0.0); face.call(cor, a, e, d, 0.0); face.call("carvalho", a, b, e, 0.12); face.call("carvalho", a, e, d, 0.12)
		for l in [[Vector2i(0, -1), 0, 1], [Vector2i(1, 0), 1, 2], [Vector2i(0, 1), 2, 3], [Vector2i(-1, 0), 3, 0]]:
			var u: Vector3 = P.call(q[l[1]]); var w: Vector3 = P.call(q[l[2]])
			if not tem.call(c + l[0]): m.caixa("nogueira", (u + w) / 2 - Vector3(0, 0.06, 0), Vector3(0.545 if l[0].y else 0.045, 0.17, 0.045 if l[0].y else 0.545), 0.0)
			elif l[0].x + l[0].y > 0 and is_equal_approx(u.y, w.y) and H.has(c + l[0]):      # cumeeira
				var o: Vector2i = l[0]; if D[q[l[1]] + o] < D[q[l[1]]] and D[q[l[1]] - o] < D[q[l[1]]] and D[q[l[2]] + o] < D[q[l[2]]] and D[q[l[2]] - o] < D[q[l[2]]] and P.call(q[l[1]] - o).y < u.y: m.tubo(cor, [u, w], 0.08, 6)
	telhado.add_child(m.no("abas")); var fm := Malha.new(); _retangulos(g.duplicate(), func(a: Vector2i, w: int, h: int): fm.quad("branco", Vector3(a.x, yb, a.y), Vector3(a.x + w, yb, a.y), Vector3(a.x + w, yb, a.y + h), Vector3(a.x, yb, a.y + h), Vector3.DOWN)); telhado.add_child(fm.no("forro"))

func _aguas(x0: float, x1: float, z0: float, z1: float, cor: String, inc: float, deitado: bool) -> void:
	var A = Vector2(x0, x1) if deitado else Vector2(z0, z1); var B = Vector2(z0, z1) if deitado else Vector2(x0, x1); var yb = ALTURA + 0.05; var vao = (B.y - B.x) / 2; var meio = (B.x + B.y) / 2; var bei = 0.6; var topo = yb + vao * inc + 0.05; var m = Malha.new()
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
	if int(o[8]) != andar: nivel(int(o[8])).por_objeto(o); return
	tirar_objeto(int(o[0])); var n = Objetos.criar(o[1], int(o[6]), o[7]); var t = Objetos.lugar(o[1], o[2], o[3], int(o[4])); add_child(n); n.transform = t; var d = cobertos.has(Vector2i(int(o[2]), int(o[3])))
	objetos[int(o[0])] = {"id": int(o[0]), "tipo": o[1], "x": int(o[2]), "z": int(o[3]), "rot": int(o[4]), "cor": int(o[6]), "est": o[7], "andar": int(o[8]), "no": n, "dentro": d}; _assentar(objetos[int(o[0])]); n.visible = dentro_vis or not d
	if cat.objetos[o[1]].get("escada", false): escadas[int(o[0])] = objetos[int(o[0])]

## Altura do móvel que ocupa o quadrado, para o fogo aparecer por cima dele.
func _topo(x: int, z: int) -> float:
	var r := 0.0
	for q in objetos.values(): var t = Objetos.tamanho(q.tipo, q.rot); if x >= q.x and z >= q.z and x < q.x + t.x and z < q.z + t.y and not cat.objetos[q.tipo].get("passa", false): r = maxf(r, minf(cat.objetos[q.tipo].h * 0.85, 1.3))
	return r

func tirar_objeto(id: int) -> void:
	if objetos.has(id): objetos[id].no.queue_free(); objetos.erase(id); escadas.erase(id); return
	for n in andares.values(): n.tirar_objeto(id)

## Altura do chão para quem está nesse andar, contando os degraus.
func altura_em(x: float, z: float, a: int) -> float:
	for b in [a, a - 1]:
		var n: Lote = self if b == 0 else andares.get(b); if n == null: continue
		for o in n.escadas.values():
			var t := Objetos.tamanho(o.tipo, o.rot); if x < o.x or z < o.z or x >= o.x + t.x or z >= o.z + t.y: continue
			var p := Objetos.lugar(o.tipo, o.x, o.z, o.rot).affine_inverse() * Vector3(x, 0, z); return b * PE + 0.05 + clampf((2.0 - p.z) / 4.0, 0, 1) * PE
	var q: Lote = self if a == 0 else andares.get(a); return a * PE + (0.05 if q == null or a else q.altura(x, z))

## Abre a casa até o andar visto: os de cima somem, o visto fica sem telhado e com paredes cortadas.
func ver(cam: Vector3, abre: bool, dt: float, qual: int, dentro: bool) -> void:
	aberto = abre; visto = qual if abre else 99; var porao := visto < 0
	for n: Lote in niveis():
		if n != self: n.visible = n.andar <= visto        # o porão fica embaixo do chão: só aparece pelo vão da escada
		if n.andar < 0 and n.cima: n.cima.visible = porao
		n.abrir(cam, abre and n.andar == visto, dt); n.mostrar_dentro(dentro and (n.andar < 0 or not porao))
	if porao:
		telhado.visible = false
		for p in paredes: for e in p.extras: e.visible = false
	if porao or sumiu:                              # vendo o porão, o térreo sai da frente
		sumiu = porao
		for p in paredes: p.no.visible = not porao
		malha_piso.visible = not porao; cercas.visible = not porao
		if malha_relevo: malha_relevo.visible = not porao
		for o in objetos.values(): o.no.visible = not porao and (dentro_vis or not o.dentro)
var sumiu := false; var cima: Node3D

func mostrar_dentro(v: bool) -> void:
	if v == dentro_vis: return
	dentro_vis = v; for o in objetos.values(): if o.dentro: o.no.visible = v
