extends Parte
## Laços: o par, os parentes e a árvore genealógica. Também põe o romance no menu de quem pode.
const MENORES := ["bebe", "crianca", "adolescente"]
const PARENTES := Criacao.PARENTES
const ESTADOS := {"namoro": "Namorando", "noivado": "Noivado com", "casamento": "Casamento com"}

func _init() -> void: aba = "Laços"; sistema = "lacos"; ordem = 22
func _meus() -> Dictionary: var s: Variant = eu.get("sis", {}).get(sistema); return s if s else {"arvore": [], "par": null, "outros": {}, "sair": false, "amor": {}}
func chave() -> Variant: return [_meus(), jogo.parte("filhos").meus(), gente.size(), voce]

## O que alguém é da pessoa no controle, ou "".
func laco(id: int) -> String:
	var s := _meus()
	for q in s.arvore: if int(q.id) == id: return q.e if q.e and id != voce else ""
	return s.outros.get(str(id), "")

func painel(p: VBoxContainer) -> void:
	var s := _meus(); p.add_child(ui.rot("Laços", 17, Tela.TINTA, true))
	if s.par: par(p, ESTADOS[s.par[1]], _nome(int(s.par[0])), true)
	else: par(p, "Sem compromisso", "")
	var amor: Array = s.amor.keys(); amor.sort_custom(func(a, b): return s.amor[a] > s.amor[b])
	for k in amor.slice(0, 4): var h = ui.hor(10); p.add_child(h); var r = ui.rot(_nome(int(k)), 14); r.custom_minimum_size.x = 130; r.clip_text = true; h.add_child(r); h.add_child(ui.barra(s.amor[k], Tela.BARRO)); h.add_child(ui.rot("romance %d" % s.amor[k], 13, Tela.SUAVE))
	jogo.parte("filhos").no_painel(p)
	var fam: Array = s.arvore.filter(func(q): return int(q.id) != voce and q.e)
	p.add_child(ui.rot("Família", 15, Tela.TINTA, true))
	if not fam: p.add_child(ui.corrido("Ninguém ainda. Use + para trazer um parente, ou clique em alguém da casa para dizer o que essa pessoa é.", 350, 13))
	for q in fam.slice(0, 8): par(p, q.nome, q.e)
	for k in s.outros: par(p, _nome(int(k)), s.outros[k])
	var f = ui.flui(5); p.add_child(f); f.add_child(ui.ficha("Ver árvore genealógica", false, abrir_arvore, "", 13))
	if jogo.parte("filhos").meus().adota: f.add_child(ui.ficha("Adotar", false, jogo.parte("filhos").pedir_adocao, "Conheça crianças que esperam uma família", 13))
	if s.sair: f.add_child(ui.ficha("Sair desta casa", false, func(): ui.confirmar("Mudança", "Sua família vai para uma casa vaga e leva a parte dela do dinheiro. Móveis e carros ficam.", "Mudar", func(): enviar({"t": "sair_de_casa"})), "", 13))

func _nome(id: int) -> String:
	for q in _meus().arvore: if int(q.id) == id: return q.nome
	return gente[id].nome if gente.has(id) else "Alguém que não está aqui"

# ---------- menus ----------
## Se uma interação romântica aparece no menu, e por que ainda não dá: null para esconder, "" se dá.
func romance(g: Dictionary, c: Dictionary) -> Variant:
	var s := _meus(); var r: Dictionary = c.romance; var meu: Dictionary = gente[voce]
	if g.fase in MENORES or meu.fase in MENORES: return null
	var meu_par: int = int(s.par[0]) if s.par else 0; var estado: String = s.par[1] if meu_par == g.id else ""
	if not laco(g.id) in ["", "ex"] and not estado: return null
	if not estado in r.estado or (not estado and meu_par): return null
	if c.get("bebe") and not jogo.parte("filhos").pode_ter(g): return null
	return "romance %d" % r.min if s.amor.get(str(g.id), 0) < r.get("min", 0) else ""

func na_pessoa(g: Dictionary, l: Array) -> void:
	if g.id == voce: l.append({"nome": "Ver árvore genealógica", "faz": abrir_arvore}); return
	if jogo.parte("aba_pessoas")._da_casa(g) and not laco(g.id): l.append({"nome": "Definir parentesco", "faz": func(): _definir(g)})

func _definir(g: Dictionary) -> void:
	var nome: String = g.nome.get_slice(" ", 0); var v = ui.janela("O que %s é de %s?" % [nome, gente[voce].nome.get_slice(" ", 0)], 460); v.add_child(ui.corrido("Isso vale para sempre e aparece na árvore genealógica.", 460, 15)); var f = ui.flui(6); v.add_child(f)
	for k in possiveis(g.fase): if k != "nenhum": f.add_child(ui.ficha(PARENTES[k], false, func(): ui.fechar_janela(); enviar({"t": "parentesco", "id": g.id, "parente": k}), "", 15))

## O que alguém dessa idade pode ser de quem está no controle. O servidor confere de novo.
func possiveis(fase: String) -> Array:
	var o := Criacao.NOMES.keys(); var eu_i := o.find(gente[voce].fase); var i := o.find(fase); var r := ["nenhum"]
	if i < eu_i and not gente[voce].fase in MENORES: r.append("filho")
	r.append("irmao")
	if i > eu_i and not fase in MENORES: r.append("pai")
	if not fase in MENORES and not gente[voce].fase in MENORES and not _meus().par: r.append("par")
	return r

func recebeu(d: Variant) -> void:
	if not d.has("casou"): return
	ui.fala("", "%s e %s se casaram!" % d.nomes); var g: Variant = gente.get(int(d.casou[0]))
	if g: jogo.parte("idade").cresceu(g)

# ---------- árvore ----------
func abrir_arvore() -> void:
	var a := Arvore.new(); a.montar(self, _meus().arvore); var r := ScrollContainer.new(); r.custom_minimum_size = Vector2(900, 540); var c := CenterContainer.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.size_flags_vertical = Control.SIZE_EXPAND_FILL; c.add_child(a); r.add_child(c); ui.janela("Família de " + gente[voce].nome, 900).add_child(r)

## Uma linha por geração, casais lado a lado e traços dos pais aos filhos.
class Arvore extends Control:
	const LARG := 122.0; const ALT := 178.0
	var gente := {}; var lugar := {}
	func montar(parte: Parte, lista: Array) -> void:
		for q in lista: gente[int(q.id)] = q
		var ger := {}; var fila := [int(lista[0].id)] if lista else []; if fila: ger[fila[0]] = 0
		while fila:                                      # a geração de cada um, a partir de quem está no controle
			var i: int = fila.pop_front(); var viz := {}
			for p in gente[i].pais: viz[int(p)] = -1
			if gente[i].par: viz[int(gente[i].par[0])] = 0
			for k in gente:
				if k != i and gente[k].pais.any(func(p): return int(p) == i): viz[k] = 1
				elif k != i and gente[k].pais.any(func(p): return p in gente[i].pais): viz[k] = 0
			for k in viz: if gente.has(k) and not ger.has(k): ger[k] = ger[i] + viz[k]; fila.append(k)
		var linhas := {}; for i in gente: var g: int = ger.get(i, 0); linhas[g] = linhas.get(g, []) + [i]
		var gs := linhas.keys(); gs.sort(); var maior := 1; for g in gs: maior = maxi(maior, linhas[g].size())
		for y in gs.size():
			var l: Array = linhas[gs[y]]; var peso := {}
			for i in l: var ps: Array = gente[i].pais.filter(func(p): return lugar.has(int(p))); peso[i] = ps.reduce(func(s, p): return s + lugar[int(p)].x, 0.0) / ps.size() if ps else 1e6 + i
			l.sort_custom(func(a, b): return peso[a] < peso[b]); var ordem_ := []
			for i in l:
				if i in ordem_: continue
				ordem_.append(i); var par_: int = int(gente[i].par[0]) if gente[i].par else 0
				if par_ in l and not par_ in ordem_: ordem_.append(par_)
			for x in ordem_.size(): lugar[ordem_[x]] = Vector2((x + (maior - ordem_.size()) / 2.0 + 0.5) * LARG, y * ALT + 50)
		custom_minimum_size = Vector2(maior * LARG, gs.size() * ALT - 30); var familia: Script = parte.jogo.parte("familia").get_script()
		for i in lugar:
			var q: Dictionary = gente[i]; var g: Variant = parte.gente.get(i); var no: Control
			if g and get_child_count() < 40: no = familia.Retrato.new().montar(parte.ui, g, 0); no.tooltip_text = q.nome; no.meu = i == parte.voce; no.humor = 100.0
			else: no = parte.ui.cartao(8, 16); no.custom_minimum_size = Vector2(84, 98); var n: Label = parte.ui.rot(q.nome.get_slice(" ", 0), 13, Tela.TINTA, true); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; no.add_child(n)
			no.mouse_filter = Control.MOUSE_FILTER_PASS; no.position = lugar[i] - Vector2(42, 49); add_child(no)
			var e: Label = parte.ui.rot(q.e if q.e else "", 13, Tela.SUAVE); e.position = lugar[i] + Vector2(-60, 50); e.size = Vector2(120, 18); e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; add_child(e)
	func _draw() -> void:
		var cor := Color("b9ab8b"); var irmaos := {}
		for i in gente:
			var q: Dictionary = gente[i]
			if q.par and int(q.par[0]) > i and lugar.has(int(q.par[0])): draw_line(lugar[i], lugar[int(q.par[0])], Tela.BARRO if q.par[1] == "casamento" else Tela.MOSTARDA, 3.0, true)
			if q.pais: irmaos[str(q.pais)] = irmaos.get(str(q.pais), []) + [i]
		for k in irmaos:
			var fs: Array = irmaos[k]; var ps: Array = gente[fs[0]].pais.map(func(p): return int(p)).filter(func(p): return lugar.has(p)); var topo: float = lugar[fs[0]].y - 62
			var xs: Array = fs.map(func(f): return lugar[f].x)
			if ps: var m := Vector2(ps.reduce(func(s, p): return s + lugar[p].x, 0.0) / ps.size(), lugar[ps[0]].y); xs.append(m.x); draw_line(m if ps.size() > 1 else m + Vector2(0, 68), Vector2(m.x, topo), cor, 2.0, true)
			elif fs.size() < 2: continue
			draw_line(Vector2(xs.min(), topo), Vector2(xs.max(), topo), cor, 2.0, true)
			for f in fs: draw_line(Vector2(lugar[f].x, topo), lugar[f] - Vector2(0, 49), cor, 2.0, true)
