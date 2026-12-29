class_name Obra extends Node3D
## Reforma: comprar, mover, girar e vender móveis; erguer, abrir, derrubar e pintar paredes; trocar pisos.
var jogo: Node; var ui: Interface; var ativa = false; var aba = "descanso"; var f = {}; var rot = 0; var cor = 0; var g = Vector2.INF; var ini = Vector2.INF; var pega = []; var fantasma: Node3D; var chave = ""; var marcas = MultiMeshInstance3D.new(); var itens: HBoxContainer; var dica: Label; var abas_h: HBoxContainer; var fotos = {}; var paleta: HBoxContainer

func _ready() -> void:
	var mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = BoxMesh.new(); marcas.multimesh = mm; var m = StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; marcas.material_override = m; marcas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(marcas)

## A minha casa, só com as paredes e os pisos do andar que está sendo visto.
func lote() -> Dictionary:
	var d: Dictionary = jogo.lotes.get(int(jogo.eu.casa), {}) if jogo.eu.get("casa") != null else {}; if not d: return d
	if not is_same(d, _bruto) or _qual != jogo.andar_visto: _bruto = d; _qual = jogo.andar_visto; _meu = Lote.do_andar(d, _qual)
	return _meu
var _bruto := {}; var _qual := 0; var _meu := {}
## Soma o andar no z de cada item [.., x, z], para enviar.
func _subir(l: Array, i: int) -> Array: return l.map(func(a): var b: Array = a.duplicate(); b[i] += jogo.andar_visto * Lote.FAIXA; return b)

func abrir() -> void:
	if not lote(): return ui.aviso("Você ainda não tem casa para reformar.")
	if jogo.eu.carro: return ui.aviso("Saia do carro para reformar.")
	ativa = true; f = {}; ui.fila.visible = false; var c = ui.cartao(12); ui.obra = c; ui.hud.add_child(c); ui.prender(c, Control.PRESET_CENTER_BOTTOM, -30, -20); var v = ui.vert(8); c.add_child(v); abas_h = ui.hor(5); v.add_child(abas_h); itens = ui.hor(7); itens.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var r = ScrollContainer.new(); r.custom_minimum_size = Vector2(880, 122); r.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; r.add_child(itens); v.add_child(r); paleta = ui.hor(5); v.add_child(paleta); dica = ui.rot("", 14, Tela.SUAVE); v.add_child(dica); var l = lote(); jogo.foco = Vector3(l.x + 7, 0.5, l.z + 8); jogo.seguir = false; jogo.dist = clampf(jogo.dist, 12, 20); jogo.incl = maxf(jogo.incl, 0.9); pintar()

func fechar() -> void:
	if not ativa: return
	ativa = false; f = {}; ui.fila.visible = true; if ui.obra: ui.obra.queue_free(); ui.obra = null
	_fantasma(""); marcas.multimesh.instance_count = 0; _esconder(0); for p in jogo.partes: p.obra_fechou()

func ferramenta(x: Dictionary) -> void:
	if x.has("agora"): x.agora.call(); return
	_esconder(0)
	f = x
	ini = Vector2.INF
	pega = []
	if x.has("mover"): _esconder(x.mover)
	pintar()
var escondido := 0
func _esconder(id: int) -> void:
	for i in [escondido, id]: var o: Dictionary = jogo.cidade.achar(i) if i else {}; if o: o.no.visible = i != id or id == 0
	escondido = id

func pintar() -> void:
	var cat: Dictionary = jogo.cat; for c in abas_h.get_children() + itens.get_children() + paleta.get_children(): c.queue_free()
	var abas: Dictionary = cat.categorias.merged({"estrutura": "Paredes", "pisos": "Pisos"}); for p in jogo.partes: if p.aba_obra: abas[str(p.name)] = p.aba_obra
	for k in abas: abas_h.add_child(ui.ficha(abas[k], k == aba, func(): aba = k; ferramenta({})))
	jogo.parte("reforma").botoes(abas_h); abas_h.add_child(ui.ficha("Concluir", false, func(): fechar()))
	var item = func(nome: String, preco: Variant, liga: bool, vis: Control, x: Dictionary):
		var b = Button.new(); b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(98, 112); b.pressed.connect(func(): ferramenta({} if liga else x)); for e in ["normal", "hover", "pressed"]: var s = ui._fundo(); s.bg_color = Color("cfe0cf") if liga else Color("f1e7d0") if e == "normal" else Color("e8dabb"); s.set_border_width_all(3 if liga else 0); s.border_color = Tela.JADE; b.add_theme_stylebox_override(e, s)
		var v = ui.vert(0); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.offset_left = 4; v.offset_right = -4; v.offset_top = 4; v.offset_bottom = -4; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(v); vis.mouse_filter = Control.MOUSE_FILTER_IGNORE; vis.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(vis)
		var l = ui.rot(nome, 12, Tela.TINTA, true); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.clip_text = true; v.add_child(l); if preco != null: var p = ui.rot(str(preco), 12, Tela.BARRO); p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(p)
		itens.add_child(b)
	var am = func(c: Color) -> Control: var p = Panel.new(); p.custom_minimum_size = Vector2(52, 52); p.add_theme_stylebox_override("panel", ui._raio(c, 10)); return p
	var P: Dictionary = cat.precos; dica.text = "Clique em um móvel da sua casa para mover, girar ou vender."
	if aba == "estrutura":
		for q in [["Parede", "parede", P.parede, Color(cat.tintas[0])], ["Curva", "curva", P.parede, Color(cat.tintas[0]).darkened(0.12)], ["Porta", "porta", P.porta, Tela.JADE], ["Janela", "janela", P.janela, Color("a9c9ce")], ["Cerca", "cerca", P.cerca, Color("a98a5f")], ["Portão", "portao", P.portao, Color("8a6a48")], ["Mureta", "mureta", P.mureta, Color("b8b2a5")], ["Derrubar", "derrubar", null, Tela.BARRO]]: item.call(q[0], q[2], f.get("f") == q[1], am.call(q[3]), {"f": q[1]})
		for k in cat.objetos: if cat.objetos[k].get("cat", "") == "estrutura": item.call(cat.objetos[k].nome, cat.objetos[k].preco, f.get("tipo", "") == k and not f.has("mover"), _foto(k), {"f": "por", "tipo": k})
		for i in cat.tintas.size(): item.call("Pintar", P.pintura, f.get("f") == "pintar" and f.cor == i, am.call(Color(cat.tintas[i])), {"f": "pintar", "cor": i})
		dica.text = {"parede": "Arraste para erguer paredes, retas ou na diagonal.", "curva": "Arraste de uma ponta à outra da curva. R vira para o outro lado.", "porta": "Clique em uma parede para abrir uma porta.", "janela": "Clique em uma parede para abrir uma janela.", "cerca": "Arraste para cercar, em linha reta ou na diagonal.", "portao": "Clique em uma cerca ou mureta para abrir um portão.", "mureta": "Arraste para fazer uma mureta, reta ou na diagonal.", "derrubar": "Clique ou arraste sobre as paredes para derrubar.", "pintar": "Clique ou arraste sobre as paredes para pintar."}.get(f.get("f", ""), "O telhado aparece sozinho sobre cômodos fechados.")
	elif aba == "pisos":
		for k in cat.pisos: item.call(cat.pisos[k].nome, cat.pisos[k].get("preco", P.piso), f.get("piso", "") == k, am.call(Color(cat.pisos[k].cor)), {"f": "piso", "piso": k})
		item.call("Tirar piso", null, f.get("f") == "piso" and f.piso == "", am.call(Color("7f9a4c")), {"f": "piso", "piso": ""}); dica.text = "Arraste para cobrir uma área."
	elif not aba in cat.categorias: dica.text = jogo.parte(aba).obra_itens(item)
	else:
		for k in cat.objetos: var o: Dictionary = cat.objetos[k]; if o.get("cat", "") == aba and not o.get("publico", false): item.call(o.nome, o.preco, f.get("tipo", "") == k and not f.has("mover"), _foto(k), {"f": "por", "tipo": k})
		if f.get("f") == "por": dica.text = "Clique para colocar. R gira, C troca a cor, Esc larga."
	if f.get("tipo", "") == "escada" and f.f == "por": dica.text = "Clique para colocar a escada, que sobe para o andar de cima. R gira, Esc larga."
	if f.get("f") == "acabar": dica.text = "Escolha a cor e o material. É de graça, e a mudança aparece na hora."
	_paleta()

## Cores e materiais do móvel que está na mão ou escolhido.
func _paleta() -> void:
	paleta.visible = f.has("tipo") and not f.has("mover") and not f.get("tipo", "") == ""; if not paleta.visible: return
	var c: Dictionary = jogo.cat.objetos[f.tipo]; var ac: Dictionary = jogo.cat.acabamentos; var pode: Array = c.get("acaba", ["cor"] if c.has("modelo") else [])
	if f.f == "por" and pode.is_empty(): cor = 0
	for q in ["cor", "madeira", "pano", "metal"]:
		if not q in pode: cor = Objetos.com(cor, q, 0) if q != "cor" else cor; continue
		if q != pode[0]: paleta.add_child(VSeparator.new())
		var lista: Array = ac[q]
		for i in lista.size():
			var novo := Objetos.com(cor, q, i); var b: Control = ui.bolinha(Color(lista[i] if q == "cor" else lista[i].cor), Objetos.parte(cor, q) == i, func(): _acabar(novo))
			b.tooltip_text = {"cor": "Cor", "madeira": "Madeira: ", "pano": "Tecido: ", "metal": "Metal: "}[q] + ("" if q == "cor" else str(lista[i].nome)); paleta.add_child(b)
func _acabar(novo: int) -> void:
	cor = novo; chave = "?"; if f.f == "acabar": jogo.rede.enviar({"t": "construir", "op": "acabar", "id": f.id, "cor": cor})
	pintar()

func _foto(k: String) -> Control:
	var t = TextureRect.new(); t.custom_minimum_size = Vector2(66, 60); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if not fotos.has(k):
		var p = SubViewport.new(); p.own_world_3d = true; p.transparent_bg = true; p.size = Vector2i(132, 120); p.render_target_update_mode = SubViewport.UPDATE_ONCE; p.msaa_3d = Viewport.MSAA_4X; add_child(p); var o: Dictionary = jogo.cat.objetos[k]; var n = Objetos.criar(k, 0, "maduro" if k == "canteiro" else ""); p.add_child(n); var m = maxf(o.w, maxf(o.d, o.h))
		var c = Camera3D.new(); p.add_child(c); c.fov = 28; c.look_at_from_position(Vector3(m * 1.3, o.h * 0.45 + m * 1.1, m * 2.1), Vector3(0, o.h * 0.45, 0)); var l = DirectionalLight3D.new(); l.rotation_degrees = Vector3(-45, 30, 0); l.light_energy = 1.5; p.add_child(l); var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("f3ead8"); e.environment.ambient_light_energy = 0.9; e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; p.add_child(e); fotos[k] = p.get_texture()
	t.texture = fotos[k]; return t

# ---------- geometria das ferramentas ----------
func _perto(p: Vector2) -> Array:
	for w in lote().paredes: if Lote.torta(w[0]) and Lote.distancia(w[0], w[1], w[2], p) < 0.35: return [w[0], w[1], w[2]]
	var fx = p.x - floorf(p.x); var fz = p.y - floorf(p.y); return ["v", roundi(p.x), floori(p.y)] if minf(fx, 1 - fx) < minf(fz, 1 - fz) else ["h", floori(p.x), roundi(p.y)]
func _tem(a: Array) -> bool: return lote().paredes.any(func(p): return p[0] == a[0] and p[1] == a[1] and p[2] == a[2])
func _no_lote(a: Array) -> bool:
	var l = lote(); if Lote.torta(a[0]): return Lote.celulas(a[0], a[1], a[2]).all(func(q): return q.x >= l.x and q.y >= l.z and q.x < l.x + 14 and q.y < l.z + 16)
	return a[1] >= l.x and a[2] >= l.z and a[1] <= l.x + 14 - (1 if a[0] == "h" else 0) and a[2] <= l.z + 16 - (1 if a[0] == "v" else 0)
func _arestas() -> Array:
	var r = []; var q: String = f.f; if q == "acabar": return []
	if q in ["parede", "cerca", "mureta"]:
		if ini == Vector2.INF: return []
		var a = ini.round(); var b = g.round()
		var d: Vector2 = (b - a).abs()
		if minf(d.x, d.y) > 0.6 * maxf(d.x, d.y):            # perto de 45 graus: parede na diagonal
			var s: Vector2 = (b - a).sign()
			for i in int(minf(d.x, d.y)): r.append(["d" if s.x == s.y else "e", int(a.x + s.x * i) - (1 if s.x < 0 else 0), int(a.y + s.y * i) - (1 if s.y < 0 else 0)])
		elif d.x >= d.y: for x in range(int(minf(a.x, b.x)), int(maxf(a.x, b.x))): r.append(["h", x, int(a.y)])
		else: for z in range(int(minf(a.y, b.y)), int(maxf(a.y, b.y))): r.append(["v", int(a.x), z])
	elif q == "curva":
		if ini == Vector2.INF: return []
		var a: Vector2 = ini.round(); var d: Vector2 = g - a; var n := clampi(roundi(maxf(absf(d.x), absf(d.y))), 2, 6); if maxf(absf(d.x), absf(d.y)) < 1.0: return []
		var s := Vector2(-1 if d.x < 0 else 1, -1 if d.y < 0 else 1); var c := a + Vector2(0, s.y * n) if rot % 2 == 0 else a + Vector2(s.x * n, 0)
		var k := Vector2i(Vector2(s.x, -s.y) if rot % 2 == 0 else Vector2(-s.x, s.y)); r = [["c%d%d" % [n, Lote.SINAIS.find(k)], int(c.x), int(c.y)]]
	elif ini != Vector2.INF and q in ["derrubar", "pintar"]:
		var a = _perto(g)
		if _tem(a) and not a in pega: pega.append(a)
		r = pega
	else: var a = _perto(g); if lote().paredes.any(func(p): return p[0] == a[0] and p[1] == a[1] and p[2] == a[2] and (p[3] >= 5) == (q == "portao")) and not (Lote.torta(a[0]) and q != "janela"): r = [a]
	return r.filter(_no_lote).slice(0, 64)
static func marcas_de(a: Array) -> Array: return Lote.tracos(a[0], a[1], a[2]).map(func(t): var d: Vector2 = t[1] - t[0]; var m: Vector2 = (t[0] + t[1]) / 2; return Transform3D(Basis(Vector3.UP, -d.angle()) * Basis.IDENTITY.scaled(Vector3(d.length(), 1.4, 0.24)), Vector3(m.x, 0.7, m.y)))
func _quadrados() -> Array:
	var l = lote(); var a = (ini if ini != Vector2.INF else g).floor(); var b = g.floor(); var r = []
	for x in range(maxi(l.x, int(minf(a.x, b.x))), mini(l.x + 13, int(maxf(a.x, b.x))) + 1): for z in range(maxi(l.z, int(minf(a.y, b.y))), mini(l.z + 15, int(maxf(a.y, b.y))) + 1): r.append([x, z])
	return r
func _morro(x: float, z: float) -> float: return jogo.cidade.lotes[int(lote().id)].morro(x, z) if jogo.andar_visto == 0 else 0.0
func _canto() -> Vector2i: var t = Objetos.tamanho(f.tipo, rot); return Vector2i(roundi(g.x - t.x / 2), roundi(g.y - t.y / 2))
func _cabe(c: Vector2i) -> bool:
	var l = lote(); var t = Objetos.tamanho(f.tipo, rot); var passa: bool = jogo.cat.objetos[f.tipo].get("passa", false); if c.x < l.x or c.y < l.z or c.x + t.x > l.x + 14 or c.y + t.y > l.z + 16: return false
	var n: Lote = jogo.cidade.lotes[int(l.id)].nivel(jogo.andar_visto); for x in int(t.x): for y in int(t.y): if n.furos.has(c + Vector2i(x, y)): return false
	if n.relevo and not jogo.cat.objetos[f.tipo].get("ladeira", false): for x in int(t.x) + 1: for y in int(t.y) + 1: if n.canto(c.x + x, c.y + y) != n.canto(c.x, c.y): return false
	for o in n.objetos.values(): if o.id != f.get("mover", 0) and jogo.cat.objetos[o.tipo].get("passa", false) == passa: var q = Objetos.tamanho(o.tipo, o.rot); if c.x < o.x + q.x and c.x + t.x > o.x and c.y < o.z + q.y and c.y + t.y > o.z: return false
	return not l.paredes.any(func(p): return Lote.celulas(p[0], p[1], p[2]).any(func(q): return q.x >= c.x and q.y >= c.y and q.x < c.x + t.x and q.y < c.y + t.y) if Lote.torta(p[0]) else (p[1] > c.x and p[1] < c.x + t.x and p[2] >= c.y and p[2] < c.y + t.y) if p[0] == "v" else (p[2] > c.y and p[2] < c.y + t.y and p[1] >= c.x and p[1] < c.x + t.x))

func _fantasma(k: String) -> void:
	if k == chave: return
	chave = k; if fantasma: fantasma.queue_free(); fantasma = null
	if k: fantasma = Objetos.criar(f.tipo, cor if not f.has("mover") else f.cor, "vazio" if f.tipo == "canteiro" else ""); add_child(fantasma)

func _process(_dt: float) -> void:
	if not ativa: return
	position.y = jogo.andar_visto * Lote.PE
	var mm = marcas.multimesh; var ts = []; var m: StandardMaterial3D = marcas.material_override; m.albedo_color = Color(0.4, 0.75, 0.45, 0.45)
	if f and g != Vector2.INF:
		if f.has("dono"): _fantasma(""); ts = f.dono.obra_marcas(m)
		elif f.f == "por":
			_fantasma("%s|%d|%s" % [f.tipo, cor, f.get("mover", 0)]); var c = _canto(); var t = Objetos.tamanho(f.tipo, rot); fantasma.transform = Objetos.lugar(f.tipo, c.x, c.y, rot); var sobe := _morro(c.x + t.x / 2, c.y + t.y / 2); fantasma.position.y = 0.06 + sobe; var ok = _cabe(c); if not ok: m.albedo_color = Color(0.85, 0.25, 0.18, 0.5)
			ts.append(Transform3D(Basis.IDENTITY.scaled(Vector3(t.x, 0.02, t.y)), Vector3(c.x + t.x / 2, 0.075 + sobe, c.y + t.y / 2)))
		else:
			_fantasma("")
			if f.f == "piso": for q in _quadrados(): ts.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.96, 0.03, 0.96)), Vector3(q[0] + 0.5, 0.08, q[1] + 0.5)))
			else:
				if f.f == "derrubar": m.albedo_color = Color(0.85, 0.25, 0.18, 0.55)
				for a in _arestas(): ts.append_array(marcas_de(a))
				if f.f in ["parede", "curva", "cerca", "mureta"]: ts.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.2, 0.7, 0.2)), Vector3(roundf(g.x), 0.35, roundf(g.y))))
	else: _fantasma("")
	mm.instance_count = ts.size(); for i in ts.size(): mm.set_instance_transform(i, ts[i])

func apertar() -> void: ini = g; pega = []
func soltar(px: Vector2) -> void:
	if not f or f.f == "acabar": return _escolher(px)
	if g == Vector2.INF: return
	if f.has("dono"): f.dono.obra_soltar(); ini = Vector2.INF; pega = []; return
	match f.f:
		"por":
			var c = _canto(); if not _cabe(c): jogo.som("nao"); return
			var d = {"t": "construir", "op": "mover" if f.has("mover") else "comprar", "tipo": f.tipo, "x": c.x, "z": c.y, "andar": jogo.andar_visto, "rot": rot, "cor": cor}; if f.has("mover"): d["id"] = f.mover
			jogo.rede.enviar(d); jogo.som("por"); if f.has("mover"): ferramenta({})
		"piso": var l = _quadrados(); if l: jogo.rede.enviar({"t": "construir", "op": "pisos", "tipo": f.piso if f.piso else null, "lista": _subir(l, 1)}); jogo.som("por")
		_: var l = _arestas(); if l: jogo.rede.enviar({"t": "construir", "op": "paredes", "tipo": {"parede": 1, "curva": 1, "porta": 2, "janela": 3, "derrubar": 0, "pintar": 4, "cerca": 5, "portao": 6, "mureta": 7}[f.f], "cor": f.get("cor", 0), "lista": _subir(l, 2)}); jogo.som("por")
	ini = Vector2.INF; pega = []
func _escolher(px: Vector2) -> void:
	var o: Dictionary = jogo.objeto_em(px, true); if not o: return
	if jogo.cat.objetos[o.tipo].get("solto", false): ui.aviso("Feche a reforma e clique para cuidar disso."); return
	var c: Dictionary = jogo.cat.objetos[o.tipo]; var op = func(d: Dictionary): jogo.rede.enviar(d.merged({"t": "construir", "id": o.id}))
	ui.abrir(px, c.nome, [{"nome": "Mover", "faz": func(): rot = o.rot; ferramenta({"f": "por", "tipo": o.tipo, "mover": o.id, "cor": o.cor})}, {"nome": "Girar", "faz": func(): op.call({"op": "mover", "x": o.x, "z": o.z, "rot": (o.rot + 1) % 4})}, {"nome": "Cor e material", "faz": func(): cor = o.cor; ferramenta({"f": "acabar", "tipo": o.tipo, "id": o.id})}, {"nome": "Vender", "nota": "+%d" % roundi(c.preco * 0.7), "faz": func(): op.call({"op": "vender"})}])
func tecla(k: Key) -> void:
	if k == KEY_R: rot = (rot + 1) % 4
	elif k == KEY_C and not f.has("mover"): cor = Objetos.com(cor, "cor", (cor % 100 + 1) % jogo.cat.acabamentos.cor.size()); chave = "?"; pintar()
	elif k == KEY_ESCAPE:
		if f: ferramenta({})
		else: fechar()
