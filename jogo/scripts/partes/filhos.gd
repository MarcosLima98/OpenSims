extends Parte
## Filhos: a gravidez, o nascimento, a adoção e o que cada um puxou de quem. Aparece dentro da aba Laços.
var visto := {}                # id -> barriga já desenhada
func _init() -> void: sistema = "filhos"; ordem = 23
func meus() -> Dictionary: var s: Variant = eu.get("sis", {}).get(sistema); return s if s else {"espera": [], "filhos": [], "gravidas": [], "adota": false}

# ---------- aba ----------
static func criacao_de(c: float) -> String: return "muito carinho" if c >= 0.7 else "bons cuidados" if c >= 0.5 else "quer atenção" if c >= 0.35 else "sente falta"
func no_painel(p: VBoxContainer) -> void:
	var s := meus()
	for q in s.espera:
		p.add_child(ui.rot("Bebê a caminho", 15, Tela.TINTA, true)); par(p, "%s e %s" % [q.nome, q.com], "nasce hoje" if q.falta < 1 else "falta %s" % _dias(q.falta), true); p.add_child(ui.barra(q.p * 100, Tela.MOSTARDA))
	if s.filhos: p.add_child(ui.rot("Criação", 15, Tela.TINTA, true))
	for q in s.filhos:
		var h = ui.hor(8); p.add_child(h); var r = ui.rot(q.nome, 15); r.custom_minimum_size.x = 104; r.clip_text = true; h.add_child(r); h.add_child(ui.barra(q.cuidado * 100, Color.TRANSPARENT, 60)); h.add_child(ui.rot(criacao_de(q.cuidado), 13, Tela.SUAVE))
		if q.batizar: h.add_child(ui.ficha("Dar nome", false, func(): _batizar([int(q.id)]), "", 13))
		elif q.veio: h.add_child(ui.ficha("Puxou a quem?", false, func(): puxou(q), "", 13))
func _dias(d: float) -> String: var n := ceili(d); return "%d dia%s" % [n, "" if n == 1 else "s"]

func puxou(q: Dictionary) -> void:
	var v = ui.janela(q.nome + " puxou a quem?", 440); _heranca(v, q)
func _heranca(v: VBoxContainer, q: Dictionary) -> void:
	if not q.veio: return
	par(v, "Rosto", q.veio.rosto if q.veio.rosto else "dos dois, por igual"); par(v, "Cor do cabelo", q.veio.cabelo if q.veio.cabelo else "de um antepassado"); par(v, "Pele", "mistura dos dois")
	for j in q.veio.jeito: par(v, cat.tracos[j[0]].nome, j[1] if j[1] else "só seu")

# ---------- gravidez ----------
func pode_ter(g: Dictionary) -> bool:
	var meu: Dictionary = gente[voce]; var s := meus()
	if "idoso" in [g.fase, meu.fase]: return false
	var corpos := [meu, g].filter(func(x): return int(x.no.ap.get("base", 0)) == 0)
	return not corpos.is_empty() and not s.gravidas.any(func(i): return int(i) == corpos[0].id)

func entrou(dados: Variant) -> void: visto.clear(); if dados: _barrigas(dados.barriga)
func _barrigas(d: Dictionary) -> void:
	for k in d:
		var id := int(k); if not gente.has(id) or visto.get(id, 0) == int(d[k]): continue
		visto[id] = int(d[k]); var no: Morador = gente[id].no; no.barriga = int(d[k]); no.vestir(no.ap)

func recebeu(d: Variant) -> void:
	if d.has("barriga"): _barrigas(d.barriga)
	if d.has("adocao"): _adocao(d.adocao, int(d.custo))
	if not d.has("nasceu"): return
	var nomes := " e ".join(d.nomes); ui.fala("", ("%s chegou para a família de %s." if d.has("adotou") else "%s nasceu! Família de %s.") % [nomes, " e ".join(d.pais)])
	var ids: Array = d.nasceu.map(func(i): return int(i)); await get_tree().process_frame
	if gente.has(ids[0]): jogo.parte("idade").cresceu(gente[ids[0]])
	if gente.has(voce) and int(d.de) in [voce, gente[voce].dono]:
		var novos := ids.filter(func(i): return gente.has(i) and gente[i].fase == "bebe"); if not novos: return
		var fim := Time.get_ticks_msec() + 2000             # espera saber de quem puxou, para mostrar junto do nome
		while not novos.all(func(i): return meus().filhos.any(func(q): return int(q.id) == i)) and Time.get_ticks_msec() < fim: await get_tree().process_frame
		_batizar(novos)

func _batizar(ids: Array) -> void:
	var id: int = ids[0]; if not gente.has(id): return
	var g: Dictionary = gente[id]; var v = ui.janela("Que nome vai ter?", 440); var r: Control = jogo.parte("familia").get_script().Retrato.new().montar(ui, g, 0); r.humor = 100.0; r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; r.tooltip_text = g.nome; v.add_child(r)
	for q in meus().filhos: if int(q.id) == id: _heranca(v, q)
	var c: LineEdit = ui.campo("Nome", 24); c.text = g.nome; v.add_child(c); var h = ui.hor(); h.alignment = BoxContainer.ALIGNMENT_END; v.add_child(h)
	h.add_child(ui.forte_botao("Escolher este nome", func(): ui.fechar_janela(); enviar({"t": "batizar", "id": id, "nome": c.text}); if ids.size() > 1: _batizar(ids.slice(1))))

# ---------- adoção ----------
func pedir_adocao() -> void: enviar({"t": "adocao"})
func _adocao(lista: Array, custo: int) -> void:
	var v = ui.janela("Quem está esperando uma família", 620); v.add_child(ui.corrido("A adoção custa %d pitangas e vale para sempre. Amanhã aparecem outras crianças." % custo, 620, 15)); var h = ui.hor(14); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h); var ha := false
	for i in lista.size():
		var q: Variant = lista[i]; if q == null: continue
		ha = true; var c = ui.vert(5); c.custom_minimum_size.x = 185; h.add_child(c); var r: Control = jogo.parte("familia").get_script().Retrato.new().montar(ui, {"nome": q.nome, "fase": q.fase, "no": {"ap": q.ap}}, 0); r.humor = 100.0; r.tooltip_text = q.nome; r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; c.add_child(r)
		for t in [Criacao.NOMES[q.fase], ", ".join(q.tracos.map(func(t): return cat.tracos[t].nome))]: var l: Label = ui.corrido(t, 185, 14); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; c.add_child(l)
		var b: Button = ui.forte_botao("Adotar", func(): ui.fechar_janela(); enviar({"t": "adocao", "escolha": i})); b.disabled = eu.dinheiro < custo; b.tooltip_text = "Faltam pitangas" if b.disabled else ""; b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; c.add_child(b)
	if not ha: v.add_child(ui.rot("Todas as crianças de hoje já têm família.", 16))
