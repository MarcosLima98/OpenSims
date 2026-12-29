class_name Objetos
## Transforma cada tipo do catálogo em um objeto 3D. Cada desenho é montado uma vez e repetido.
## O número da cor guarda tudo: cor + 100 x madeira + 1000 x pano + 10000 x metal, na ordem de acabamentos.json.
const CASAS := {"cor": 1, "madeira": 100, "pano": 1000, "metal": 10000}; const PRONTOS := ["wooden_display_shelves_01", "coffee_table_round_01"]
static var cat := {}; static var pecas = {}; static var prontos = {}

static func parte(v: int, qual: String) -> int: return v % 100 if qual == "cor" else v / int(CASAS[qual]) % 10
static func com(v: int, qual: String, i: int) -> int: return v + (i - parte(v, qual)) * int(CASAS[qual])
static func cor(i: int) -> Color: var c: Array = cat.acabamentos.cor; return Color(c[i % 100] if i >= 0 and i % 100 < c.size() else c[0])
static func familia(k: String) -> String:
	var t := k.get_slice(":", 0); return "madeira" if t in ["nogueira", "carvalho", "mad", "verniz"] else "pano" if t in ["pano", "boucle"] else "metal" if t in ["latao", "aco", "grafite"] else ""

## Chama faz.call(malha, superfície, família, chave do material) em cada parte que tem família.
static func cada_parte(n: Node, faz: Callable) -> void:
	for m: Node in [n] + n.find_children("*", "MeshInstance3D", true, false):
		if not m is MeshInstance3D: continue
		for i in m.mesh.get_surface_count():
			var k: Variant = Materiais._feitos.find_key(m.mesh.surface_get_material(i))
			if k != null: if familia(k): faz.call(m, i, familia(k), k)
			elif PRONTOS.any(func(p): return p in str(n.get_path_to(m)) if n != m else false): faz.call(m, i, "madeira", "nogueira")

## Troca madeira, pano e metal pelos acabamentos escolhidos.
static func acabar(n: Node, tipo: String, v: int) -> void:
	var pode: Array = cat.objetos.get(tipo, {}).get("acaba", [])
	cada_parte(n, func(m: MeshInstance3D, i: int, fam: String, k: String) -> void:
		var q := parte(v, fam); if q == 0 or not fam in pode or q >= cat.acabamentos[fam].size(): return
		var mat: String = cat.acabamentos[fam][q].mat; m.set_surface_override_material(i, Materiais.pegar(mat + ":" + k.get_slice(":", 1) if fam == "pano" else mat)))

## Material de verdade para cada cor das listas de peças.
static func _mat(c: String, b: int, macio: bool, k: Color) -> String:
	if c.begins_with("$"): var f = float(c.substr(1)); c = "#" + (k * f if f < 1 else k.lightened((f - 1.0) * 0.6)).to_html(false).left(6); if macio: return "pano:" + c
	if b == -2: return "agua:2f6f73"
	if b == -3: return "folha:" + c
	if b == 1: return "luz1:" + c
	if b == 2: return "luz2:" + c
	match c:
		"#7c4d2e": return "nogueira"
		"#a86f42": return "mad:a06a42"
		"#cf9a63", "#c8813f": return "carvalho"
		"#4a2c20", "#3b2418": return "verniz:4a2c20"
		"#4a4f55": return "grafite"
		"#d9a441": return "latao"
		"#b9bfc4": return "aco"
		"#f4ead5", "#ffffff", "#fff", "#eef2ee": return "esmalte"
		"#5f4130", "#463025": return "terra"
		"#5f9a4c", "#7db356", "#8cc063", "#cfe59a", "#9a5a86": return "folha:" + c
		"#cfc7b4", "#b8b2a5", "#d2ccbd", "#a7866d": return "piso:" + c.substr(1)
	return ("verniz:" if b == -4 else "cor:") + c.substr(1)

static func _desenhar(lista: Array, k: Color, macio := false) -> Node3D:
	var m = Malha.new()
	for o: Dictionary in lista:
		var t = Transform3D.IDENTITY
		if o.t: var a: Array = o.t; t = Transform3D(Vector3(a[0], a[1], a[2]), Vector3(a[4], a[5], a[6]), Vector3(a[8], a[9], a[10]), Vector3(a[12], a[13], a[14]))
		var mt = _mat(o.c, int(o.b), macio, k); var a: Array = o.get("a", [])
		match o.f:
			"caixa": m.caixa(mt, Vector3(a[0], a[1], a[2]), Vector3(a[3], a[4], a[5]), minf(maxf(a[6], 0.004) * 1.15, minf(a[3], minf(a[4], a[5])) * 0.48) if a[6] > 0 else 0.0, -1, t)
			"cil":
				if absf(a[5]) < 0.002: continue
				var p = [Vector2(0, a[1]), Vector2(a[3], a[1]), Vector2(a[4], a[1] + a[5]), Vector2(0, a[1] + a[5])]; if a[3] > 0.05 and a[5] > 0.03: var q = minf(0.012, a[5] * 0.3); p = [Vector2(0, a[1]), Vector2(a[3], a[1]), Vector2(a[3], a[1] + 0.001), Vector2(a[4], a[1] + a[5] - q), Vector2(maxf(a[4] - q, 0), a[1] + a[5]), Vector2(0, a[1] + a[5])]
				m.torno(mt, _duro(p), t * Transform3D(Basis.IDENTITY, Vector3(a[0], 0, a[2])), 28 if maxf(a[3], a[4]) > 0.05 else 12)
			"esf":
				var p = []; var f: float = PI / 2 * (1 + a[6]); for i in 13: var g = f * i / 12.0; p.append(Vector2(sin(g), cos(g) * a[4]))
				m.torno(mt, p, t * Transform3D(Basis.IDENTITY.scaled(Vector3(a[3], 1, a[5])), Vector3(a[0], a[1], a[2])), 24 if a[3] > 0.05 else 10)
			"face":
				var ps = []; for q in o.p: ps.append(t * Vector3(q[0], q[1], q[2]))
				var n: Vector3 = (ps[1] - ps[0]).cross(ps[2] - ps[0]).normalized(); if n.dot(ps[0] - t * Vector3(o.ce[0], o.ce[1], o.ce[2])) < 0: n = -n
				for i in range(1, ps.size() - 1): m.tri(mt, [ps[0], ps[i], ps[i + 1]], [n, n, n], [Vector2(ps[0].x, ps[0].z), Vector2(ps[i].x, ps[i].z), Vector2(ps[i + 1].x, ps[i + 1].z)])
	return m.no("pecas")

## Repete os pontos de quina para o torno não arredondar a borda.
static func _duro(p: Array) -> Array:
	var r = []; for i in p.size(): r.append(p[i]); if i > 0 and i < p.size() - 1: r.append(p[i] + (p[i + 1] - p[i]).normalized() * 0.0008)
	return r

## Peças vindas de mods, já conferidas pelo servidor ou pela ponte de visita.
static func de_mod(lista: Array, k: Color) -> Node3D:
	var m = Malha.new()
	for p: Dictionary in lista:
		var c: String = p.cor; if c.begins_with("$"): c = "#" + (k.lightened(0.15) if c == "$cor_clara" else k.darkened(0.25) if c == "$cor_escura" else k).to_html(false)
		var mt = ("luz1:" if p.brilho == 1 else "luz2:" if p.brilho == 2 else "cor:") + c.substr(1); var g: Array = p.gira
		var t = Transform3D(Basis(Vector3.UP, deg_to_rad(g[1])) * Basis(Vector3.RIGHT, deg_to_rad(g[0])) * Basis(Vector3.BACK, deg_to_rad(g[2])), Vector3(p.em[0], p.em[1], p.em[2]))
		match p.forma:
			"caixa": m.caixa(mt, Vector3(0, p.tam[1] / 2.0, 0), Vector3(p.tam[0], p.tam[1], p.tam[2]), minf(p.quina, minf(p.tam[0], minf(p.tam[1], p.tam[2])) * 0.48), -1, t)
			"cilindro": m.torno(mt, _duro([Vector2(0, 0), Vector2(p.raio[0], 0), Vector2(p.raio[1], p.alt), Vector2(0, p.alt)]), t, maxi(int(p.lados), 5))
			_: var q = []; for i in 11: q.append(Vector2(sin(PI * i / 10.0), cos(PI * i / 10.0) * p.raio[1])); m.torno(mt, q, t * Transform3D(Basis.IDENTITY.scaled(Vector3(p.raio[0], 1, p.raio[2])), Vector3.ZERO), 20)
	return m.no("mod")

static func _base(w: float, h: float, d: float, mat := "nogueira") -> Node3D: var m = Malha.new(); m.caixa(mat, Vector3(0, h / 2 + 0.04, 0), Vector3(w, h, d), 0.012, 0); m.caixa("grafite", Vector3(0, 0.03, 0), Vector3(w - 0.08, 0.06, d - 0.08), 0.004); return m.no("base")
static func _junta(ns: Array) -> Node3D:
	var g = Node3D.new(); for n in ns: var o: Node3D = n[0]; o.position += Vector3(n[1], n[2], n[3]); o.rotation.y += n[4] if n.size() > 4 else 0.0; g.add_child(o)
	return g

static func _novo(tipo: String, ic: int, est: String) -> Node3D:
	var P = Moveis.pronto; var k = cor(ic); var h = k.to_html(false); var c: Dictionary = cat.objetos.get(tipo, {})
	if est == "quebrado": return _junta([[_novo(tipo, ic, ""), 0, 0, 0], [Perigo.defeito(c.h), 0, 0, 0]])
	if c.has("modelo"): return de_mod(c.modelo, k)
	match tipo:
		"cama": return Moveis.cama(0.86, 1.86, "pano:" + h, "pano:" + k.lightened(0.45).to_html(false))
		"cama_casal": return Moveis.cama(1.74, 1.86, "pano:" + h, "pano:" + k.lightened(0.45).to_html(false))
		"sofa": return Moveis.sofa(1.94, h)
		"poltrona": return Moveis.poltrona(h)
		"cadeira": var n: Node3D = P.call("dining_chair_02", "", 0.96); return Moveis.tingir(n, k.lerp(Color.WHITE, 0.35).lightened(0.2))
		"geladeira": var n = Moveis.geladeira(h); n.scale = Vector3(1.15, 1, 1.15); return n
		"fogao": var n: Node3D = P.call("electric_stove", "", 1.05); n.scale.x = 1.6; return n
		"bancada_cozinha": return Moveis.cozinha(1.0, k.lerp(Color("8fa79c"), 0.35).to_html(false))
		"mesa": return Moveis.mesa(1.8, 0.86)
		"pia": return Moveis.lavatorio(0.9, k.lerp(Color("7a4f35"), 0.55).to_html(false))
		"televisor": return _junta([[_base(0.92, 0.42, 0.56), 0, 0, 0], [P.call("Television_01", "", 1.05), 0, 0.46, 0]])
		"estante":
			var g = Node3D.new()
			for x in [-0.475, 0.475]:
				var e: Node3D = P.call("wooden_display_shelves_01"); var a := Node3D.new(); a.add_child(e); e.rotation.y = -PI / 2; a.scale = Vector3(0.88, 1.2, 0.9); a.position = Vector3(x, 0, -0.2); g.add_child(a)
			for q in [[-0.6, 0.62], [0.35, 0.62], [-0.35, 1.0], [0.6, 1.0], [0.4, 1.4], [-0.55, 1.4]]: var l: Node3D = P.call("book_encyclopedia_set_01", "", 0.62); l.position = Vector3(q[0], q[1] + 0.02, -0.12); g.add_child(l)
			return g
		"vaso": return P.call("potted_plant_02", "", 1.1)
		"planta_grande": return P.call("potted_plant_01", "", 1.1)
		"tapete": return Moveis.tapete(1.92, 1.92, "tapete:" + h)
		"mesinha": return P.call("coffee_table_round_01", "", 0.7)
		"guarda_roupa": return Moveis.armario()
		"escrivaninha": return _junta([[Moveis.mesa(1.8, 0.8, "nogueira"), 0, 0, 0], [P.call("classic_laptop", "", 0.72), -0.15, 0.77, 0.05], [P.call("desk_lamp_arm_01", "", 0.65), 0.7, 0.77, -0.15, -0.6]])
		"radio": return _junta([[_base(0.72, 0.5, 0.42), 0, 0, 0], [P.call("boombox"), 0, 0.54, 0]])
		"arvore": return Verde.arvore(3 + ic, 3.9, Color("557a35"), Color("c9402c"), 0.9, true)
		"ipe": return Verde.arvore(12, 4.6, Color("e3ac28"), Color("f7d667"), 1.05)
		"palmeira": return Verde.palmeira()
		"arbusto": return Verde.arbusto(21, Vector3(0.95, 0.8, 0.95), Color("557a39"), Color("d9785a"))
		"cerca": return Verde.arbusto(24, Vector3(1.05, 0.9, 0.55), Color("48703a"))
		"poste": return Rua.poste()
		"lago": return Moveis.lago()
		"sujeira": return Perigo.sujeira(ic)
		"fogo": return Perigo.fogo()
		"alarme": return Perigo.alarme(h)
		"escada": return Moveis.escada()
		"vitrine": return _junta([[_desenhar(pecas[tipo], k), 0, 0, 0], [Carro.new().do_catalogo(cat.carros.andorinha, Color(cat.pinturas[maxi(ic, 0)])), 0, 0.08, 0]])
	var ch = tipo + ("|" + est if est and pecas.has(tipo + "|" + est) else "|vazio" if tipo == "canteiro" else "")
	if pecas.has(ch): return _desenhar(pecas[ch], k, tipo in ["rede", "saco"])
	return _base(0.8, 0.8, 0.8, "cor:" + h)

static func criar(tipo: String, ic: int, est := "") -> Node3D:
	var ch = "%s|%d|%s" % [tipo, ic, est]
	if not prontos.has(ch):
		var n = _novo(tipo, ic % 100, est); var g = Node3D.new(); g.add_child(n); prontos[ch] = g
		if ic >= 100: acabar(g, tipo, ic)
	return (prontos[ch] as Node3D).duplicate()

static func tamanho(tipo: String, rot: int) -> Vector2: var c: Dictionary = cat.objetos[tipo]; return Vector2(c.d, c.w) if rot % 2 else Vector2(c.w, c.d)
static func lugar(tipo: String, x: float, z: float, rot: int) -> Transform3D: var t = tamanho(tipo, rot); return Transform3D(Basis(Vector3.UP, rot * PI / 2), Vector3(x + t.x / 2, 0, z + t.y / 2))
