class_name Planta
## Um pedaço de casa guardado como dados: {l, p, paredes, pisos, objetos}, com posições a partir do canto.
## As casas prontas olham para a rua em z = p; nos lotes do outro lado da rua, giram meia volta.
const PASTA := "user://plantas/"

## Copia os quadrados de x0,z0 até x1,z1 (sem incluir o fim). Leva os móveis que cabem inteiros.
static func copiar(d: Dictionary, objetos: Array, x0: int, z0: int, x1: int, z1: int) -> Dictionary:
	var p := {"formato": 1, "l": x1 - x0, "p": z1 - z0, "paredes": [], "pisos": [], "objetos": []}
	for w in d.paredes: if Lote.celulas(w[0], w[1], w[2]).all(func(q): return q.x >= x0 and q.y >= z0 and q.x < x1 and q.y < z1) if Lote.torta(w[0]) else w[1] >= x0 and w[2] >= z0 and w[1] <= x1 - (1 if w[0] == "h" else 0) and w[2] <= z1 - (1 if w[0] == "v" else 0): p.paredes.append([w[0], w[1] - x0, w[2] - z0, w[3], w[4]])
	for q in d.pisos: if q[0] >= x0 and q[1] >= z0 and q[0] < x1 and q[1] < z1: p.pisos.append([q[0] - x0, q[1] - z0, q[2]])
	for o in objetos: var t := Objetos.tamanho(o.tipo, o.rot); if o.x >= x0 and o.z >= z0 and o.x + t.x <= x1 and o.z + t.y <= z1 and not Objetos.cat.objetos[o.tipo].get("publico", false): p.objetos.append([o.tipo, o.x - x0, o.z - z0, o.rot, o.cor])
	return p

static func vazia(p: Dictionary) -> bool: return not (p.paredes or p.pisos or p.objetos)

## O z de cada item traz o andar: _f é a parte do andar, _z a posição no chão.
static func _f(z: int) -> int: return Lote.andar_de(z) * Lote.FAIXA
static func _z(z: int) -> int: return z - _f(z)
static func subir(p: Dictionary, a: int) -> Dictionary:
	var r := p.duplicate(true); var d := a * Lote.FAIXA
	for w in r.paredes: w[2] += d
	for q in r.pisos: q[1] += d
	for o in r.objetos: o[2] += d
	return r

## A casa inteira, com todos os andares.
static func casa(l: Lote) -> Dictionary:
	var r := {}
	for n: Lote in l.niveis():
		var p := subir(copiar(n.dados, n.objetos.values(), l.dados.x, l.dados.z, l.dados.x + 14, l.dados.z + 16), n.andar)
		if not r: r = p
		else: for k in ["paredes", "pisos", "objetos"]: r[k].append_array(p[k])
	r["casa"] = true; r["telhado"] = l.dados.telhado; r["relevo"] = l.dados.get("relevo", []).map(func(c): return [c[0] - l.dados.x, c[1] - l.dados.z, c[2]]); return para_lote(r, l.dados.norte)

## Gira um quarto de volta, no mesmo sentido em que os móveis giram.
static func girar(p: Dictionary) -> Dictionary:
	var r := p.duplicate(true); var w: int = p.l; r.l = p.p; r.p = p.l
	r.paredes = p.paredes.map(func(a):
		if a[0] in ["d", "e"]: return ["e" if a[0] == "d" else "d", _z(a[2]), w - a[1] - 1 + _f(a[2]), a[3], a[4]]
		if a[0][0] == "c": return ["c%s%d" % [a[0][1], (int(a[0][2]) + 3) % 4], _z(a[2]), w - a[1] + _f(a[2]), a[3], a[4]]
		return ["v", _z(a[2]), w - a[1] - 1 + _f(a[2]), a[3], a[4]] if a[0] == "h" else ["h", _z(a[2]), w - a[1] + _f(a[2]), a[3], a[4]])
	if p.has("relevo"): r.relevo = p.relevo.map(func(c): return [c[1], w - c[0], c[2]])
	r.pisos = p.pisos.map(func(q): return [_z(q[1]), w - q[0] - 1 + _f(q[1]), q[2]])
	r.objetos = p.objetos.filter(func(o): return Objetos.cat.objetos.has(o[0])).map(func(o): var t := Objetos.tamanho(o[0], int(o[3])); return [o[0], _z(o[2]), w - o[1] - int(t.x) + _f(o[2]), (int(o[3]) + 1) % 4, o[4]])
	return r

static func para_lote(p: Dictionary, norte: bool) -> Dictionary: return p if norte else girar(girar(p))

static func preco(p: Dictionary) -> int:
	var c: Dictionary = Objetos.cat.precos; var r := 0; var muros := 0.0
	for a in p.paredes: muros += [0, c.parede, c.porta, c.janela, 0, c.cerca, c.portao, c.mureta][int(a[3])] * Lote.metros(a[0])
	r = roundi(muros)
	for o in p.objetos: r += int(Objetos.cat.objetos.get(o[0], {}).get("preco", 0))
	for q in p.pisos: r += int(Objetos.cat.pisos.get(q[2], {}).get("preco", c.piso))
	for v in p.get("relevo", []): r += absi(int(v[2])) * int(c.terreno)
	return r

# ---------- arquivos ----------
static func ler(arq: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(arq)) if FileAccess.file_exists(arq) else null
	if not d is Dictionary or not d.get("paredes") is Array or not d.get("pisos") is Array or not d.get("objetos") is Array or not d.get("nome") is String: return {}
	if not d.get("l") is float or not d.get("p") is float or d.l < 1 or d.p < 1 or d.l > 16 or d.p > 16: return {}
	d = Rede.inteiros(d)
	var inteiro = func(v: Variant) -> bool: return v is int
	if not d.paredes.all(func(a): return a is Array and a.size() == 5 and a[0] is String and Lote.forma_vale(a[0]) and a.slice(1).all(inteiro) and a[3] in [1, 2, 3, 5, 6, 7]): return {}
	if not d.pisos.all(func(a): return a is Array and a.size() == 3 and a[2] is String and a.slice(0, 2).all(inteiro)): return {}
	if not d.objetos.all(func(a): return a is Array and a.size() == 5 and a[0] is String and a.slice(1).all(inteiro)): return {}
	var t: Variant = d.get("telhado"); if not (t is Array and t.size() == 3 and t[0] is String and Objetos.cat.telhados.tipos.has(t[0]) and t[1] is int and t[2] is int): d.erase("telhado")
	var rel: Variant = d.get("relevo"); if not (rel is Array and rel.all(func(c): return c is Array and c.size() == 3 and c.all(inteiro))): d.erase("relevo")
	d["arq"] = arq; return d

static func todas() -> Array:
	var r := []
	for pasta in ["res://plantas/", PASTA]: for f in (DirAccess.get_files_at(pasta) if DirAccess.dir_exists_absolute(pasta) else PackedStringArray()): if f.ends_with(".json"): var p := ler(pasta + f); if p: p["minha"] = pasta == PASTA; r.append(p)
	return r

static func guardar(p: Dictionary, nome: String) -> bool:
	DirAccess.make_dir_recursive_absolute(PASTA); var base := nome.validate_filename().to_lower().replace(" ", "_").replace(".", "_"); base = base if base else "planta"; var arq := PASTA + base + ".json"; var n := 2
	while FileAccess.file_exists(arq): arq = PASTA + "%s_%d.json" % [base, n]; n += 1
	var d := p.duplicate(true); d["nome"] = nome; for k in ["arq", "minha"]: d.erase(k)
	var f := FileAccess.open(arq, FileAccess.WRITE); if f == null: return false
	f.store_string(JSON.stringify(d)); return true

## Desenho da planta visto de cima.
class Desenho extends Control:
	var p := {}
	func _draw() -> void:
		var k := minf(size.x / p.l, size.y / p.p); draw_set_transform((size - Vector2(p.l, p.p) * k) / 2, 0, Vector2(k, k)); draw_rect(Rect2(0, 0, p.l, p.p), Color("a9bd8a"))
		for q in p.pisos: if Planta._f(q[1]) == 0: draw_rect(Rect2(q[0], q[1], 1.02, 1.02), Color(Objetos.cat.pisos.get(q[2], {"cor": "#a7a49b"}).cor).lightened(0.25))
		for o in p.objetos: if Objetos.cat.objetos.has(o[0]) and Planta._f(o[2]) == 0: var t := Objetos.tamanho(o[0], int(o[3])); draw_rect(Rect2(o[1] + 0.12, o[2] + 0.12, t.x - 0.24, t.y - 0.24), Objetos.cor(int(o[4])) if Objetos.cat.objetos[o[0]].get("cat", "") != "jardim" else Color("5d8a4c"))
		for a in p.paredes: if Planta._f(a[2]) == 0: for t in Lote.tracos(a[0], a[1], a[2]): draw_line(t[0], t[1], [Color("22443c"), Color("22443c"), Color("d8a23f"), Color("7fb4c4"), Color("22443c"), Color("8a6a48"), Color("d8a23f"), Color("8d8a80")][int(a[3])], 0.26 if a[3] < 5 else 0.14)
