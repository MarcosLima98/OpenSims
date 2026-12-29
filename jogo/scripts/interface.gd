class_name Interface extends Tela
## Todas as telas do jogo: início, criação, painéis do personagem, trabalho, carros, mapa, reforma e conversa.
signal quer(acao: String, dados: Variant)
const DIAS := ["seg", "ter", "qua", "qui", "sex", "sáb", "dom"]
const PELES := ["f2cdaa", "dba77f", "b98058", "8d5a3b", "5f3b28", "432a1f"]; const CABS := ["1f1917", "4a2b1b", "8a5a30", "cfa866", "a5432f", "cfc9c0"]; const PANOS := ["b9553a", "3f7467", "d8a23f", "5f638f", "7f9550", "b86a80", "efe4cd", "39424f"]
var cat := {}; var eu = {}; var gente = {}; var carros = {}; var lotes = {}; var voce = 0; var aba = ""
var hud := Control.new(); var painel: PanelContainer; var painel_v: VBoxContainer; var abas = {}; var falas: VBoxContainer; var fala_rol: ScrollContainer; var fala_campo: LineEdit; var avisos: VBoxContainer; var volante: PanelContainer; var vel: Label; var tanque: ProgressBar; var volante_dica: Label; var bt_sair: Button; var bt_abast: Button; var obra: PanelContainer; var convite: PanelContainer; var tela_ini: Control; var tela_cria: Control; var bt_fora: Button; var bt_som: Button; var chave = ""

func montar() -> void:
	hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; raiz.add_child(hud); hud.visible = false
	var esq = vert(10); hud.add_child(esq); esq.position = Vector2(20, 20); esq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c = cartao(12); esq.add_child(c); var v = vert(0); c.add_child(v); v.add_child(texto(nome, 22, TINTA, true)); v.add_child(texto(humor, 14, SUAVE)); var f = hor(4); v.add_child(f)
	for k in NEC: var q = Folha.new(); q.rotulo = NEC[k]; q.fonte = fonte; f.add_child(q); folhas[k] = q
	var ab = hor(5); v.add_child(ab); for n in ["Planos", "Pessoas", "Saberes", "Trabalho", "Carros"]: var b = ficha(n, false, func(): _aba(n), "", 13); abas[n] = b; ab.add_child(b)
	painel = cartao(12); painel.visible = false; esq.add_child(painel); painel_v = vert(7); painel.add_child(rolagem(painel_v, Vector2(358, 330)))
	var dir = vert(10); hud.add_child(dir); prender(dir, Control.PRESET_TOP_RIGHT, -20, 20); dir.mouse_filter = Control.MOUSE_FILTER_IGNORE; var d = cartao(12); d.size_flags_horizontal = Control.SIZE_SHRINK_END; dir.add_child(d); var h = hor(14); d.add_child(h); arco = Arco.new(); arco.tela = self; h.add_child(arco)
	var vh = vert(-4); h.add_child(vh); vh.add_child(texto(hora, 22, TINTA, true)); vh.add_child(texto(dia, 13, SUAVE)); var sep = ColorRect.new(); sep.color = Color("e0d3b6"); sep.custom_minimum_size.x = 2; h.add_child(sep); var vd = vert(-4); h.add_child(vd); vd.add_child(texto(dinheiro, 22, BARRO, true)); vd.add_child(rot("pitangas", 13, SUAVE))
	var bs = hor(6); bs.alignment = BoxContainer.ALIGNMENT_END; dir.add_child(bs)
	bs.add_child(botao("Mapa")); bs.get_child(0).pressed.connect(abrir_mapa); bt_fora = botao("Ver por fora"); bs.add_child(bt_fora); bt_fora.pressed.connect(func(): quer.emit("fora", null)); bt_som = botao("Som: sim"); bs.add_child(bt_som); bt_som.pressed.connect(func(): quer.emit("som", null)); var aj = botao("Menu"); bs.add_child(aj); aj.pressed.connect(abrir_ajuda); var rf = botao("Reformar", true); bs.add_child(rf); rf.pressed.connect(func(): quer.emit("reformar", null))
	fila.add_theme_constant_override("separation", 10); hud.add_child(fila); prender(fila, Control.PRESET_CENTER_BOTTOM, 0, -24)
	var ch = cartao(10, 16); hud.add_child(ch); prender(ch, Control.PRESET_BOTTOM_RIGHT, -20, -20); var cv = vert(6); ch.add_child(cv); falas = vert(2); fala_rol = rolagem(falas, Vector2(290, 104)); cv.add_child(fala_rol); fala_campo = campo("Falar com a cidade (Enter)", 200); fala_campo.add_theme_font_size_override("font_size", 14); cv.add_child(fala_campo)
	fala_campo.text_submitted.connect(func(t: String): if t.strip_edges(): quer.emit("enviar", {"t": "chat", "texto": t}); fala_campo.clear(); fala_campo.release_focus())
	_montar_volante(); avisos = vert(8); avisos.alignment = BoxContainer.ALIGNMENT_BEGIN; raiz.add_child(avisos); prender(avisos, Control.PRESET_CENTER_TOP, 0, 26); avisos.mouse_filter = Control.MOUSE_FILTER_IGNORE

# ---------- início ----------
func inicio(erro := "") -> void:
	hud.visible = false; fechar_janela(); fechar(); if tela_cria: tela_cria.queue_free(); tela_cria = null
	if tela_ini: tela_ini.queue_free()
	tela_ini = cartao(28, 26); raiz.add_child(tela_ini); prender(tela_ini, Control.PRESET_CENTER_LEFT, 70, 0); var v = vert(12); v.custom_minimum_size.x = 380; tela_ini.add_child(v)
	v.add_child(rot("OpenSim", 52, BARRO, true)); v.add_child(corrido("Uma cidade para viver do seu jeito, dividida com gente de verdade.", 380, 16)); var bs = []
	bs.append(forte_botao("Jogar na minha cidade", func(): _ocupar(bs, "Abrindo a cidade..."); quer.emit("abrir", false))); bs.append(ficha("Jogar e receber amigos", false, func(): _ocupar(bs, "Abrindo a cidade para os amigos..."); quer.emit("abrir", true), "", 16))
	for b in bs: v.add_child(b)
	v.add_child(rot("Ou entre na cidade de alguém:", 15)); var h = hor(); v.add_child(h); var e = campo("Endereço, como 192.168.0.10"); e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(e); var ir = func(): if e.text.strip_edges(): _ocupar(bs, "Procurando a cidade..."); quer.emit("visitar", e.text)
	var en = ficha("Entrar", false, ir, "", 16); h.add_child(en); bs.append(en); e.text_submitted.connect(func(_t): ir.call()); var h2 = hor(); v.add_child(h2); h2.add_child(ficha("Mods", false, func(): quer.emit("mods", null), "", 15)); h2.add_child(ficha("Sair", false, func(): quer.emit("sair_do_jogo", null), "", 15))
	var l = corrido(erro, 380, 15, BARRO); l.name = "estado"; v.add_child(l)

func _ocupar(bs: Array, t: String) -> void:
	for b in bs: b.disabled = true;
	var l: Label = tela_ini.find_child("estado", true, false); l.text = t; l.add_theme_color_override("font_color", SUAVE)

func janela_mods(lista: Array, aviso := "") -> void:
	var v = janela("Mods", 640); v.add_child(corrido("Mods são só dados: móveis, ações, carros, pisos e carreiras. Eles não rodam código no seu computador. Quem entrar na sua cidade usa os mods dela, sem instalar nada.", 640)); var l = vert(10); v.add_child(rolagem(l, Vector2(640, 260)))
	for i in lista:
		var h = hor(12); l.add_child(h); var b = ficha("Ligado" if i.ligado else "Desligado", i.ligado, func(): quer.emit("ligar_mod", [i.id, not i.ligado])); b.custom_minimum_size.x = 96; b.disabled = i.erro != ""; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(b); var t = vert(0); h.add_child(t); t.add_child(rot(i.nome + (" " + i.versao if i.versao else "") + (", de " + i.autor if i.autor else ""), 16, TINTA, true)); t.add_child(corrido("Não dá para usar. " + i.erro if i.erro else i.descricao, 500, 14, BARRO if i.erro else SUAVE))
	if aviso: v.add_child(corrido(aviso, 640, 15, BARRO))
	var h = hor(); v.add_child(h); h.add_child(ficha("Instalar de um .zip", false, func(): quer.emit("instalar_mod", null))); h.add_child(ficha("Abrir a pasta de mods", false, func(): quer.emit("pasta_mods", null)))

# ---------- criação ----------
func criacao(ap: Dictionary, nome_fixo := "") -> void:
	if tela_ini: tela_ini.queue_free(); tela_ini = null
	if tela_cria: tela_cria.queue_free()
	hud.visible = false; tela_cria = cartao(20, 24); raiz.add_child(tela_cria); tela_cria.position = Vector2(24, 24); var v = vert(9); v.custom_minimum_size.x = 430; tela_cria.add_child(v); var tracos = []; var opcoes = vert(8); var en = campo("Nome", 24)
	v.add_child(rot("Quem vai morar aqui?" if not nome_fixo else "A aparência de " + nome_fixo, 26, BARRO, true)); if not nome_fixo: v.add_child(en)
	v.add_child(opcoes); var desenha = func(eu_: Callable):
		for c in opcoes.get_children(): c.queue_free()
		var linha = func(t: String, ch: String, vs: Array, cor: bool):
			var h = hor(8); opcoes.add_child(h); var r = rot(t, 14, TINTA, true); r.custom_minimum_size.x = 78; h.add_child(r); var fl = flui(5); fl.custom_minimum_size.x = 340; h.add_child(fl)
			for i in vs.size():
				var val: Variant = "#" + vs[i] if cor else i
				var muda = func(): ap[ch] = val; quer.emit("previa", ap); eu_.call(eu_)
				fl.add_child(bolinha(Color(vs[i]), ap.get(ch) == val, muda) if cor else ficha(vs[i], int(ap.get(ch, 0)) == i, muda, "", 13))
		linha.call("Corpo", "base", ["Feminino", "Masculino"], false); linha.call("Porte", "corpo", Morador.CORPOS, false); linha.call("Pele", "pele", PELES, true); linha.call("Cabelo", "cabelo", Morador.CABELOS, false); linha.call("Cor", "corcabelo", CABS, true); linha.call("Acessório", "acess", Morador.ACESSORIOS, false); linha.call("Roupa", "roupa", Morador.ROUPAS, false); linha.call("Em cima", "corroupa", PANOS, true); linha.call("Embaixo", "corbaixo", PANOS, true)
	desenha.call(desenha); var err = corrido("", 430, 14, BARRO); err.name = "erro"
	if not nome_fixo:
		v.add_child(rot("Jeito de ser (escolha dois)", 14, TINTA, true)); var ft = flui(5); ft.custom_minimum_size.x = 430; v.add_child(ft); var dt = func(eu_: Callable):
			for c in ft.get_children(): c.queue_free()
			for k in cat.tracos: ft.add_child(ficha(cat.tracos[k].nome, k in tracos, func(): _traco(tracos, k); eu_.call(eu_), cat.tracos[k].desc, 13))
		dt.call(dt)
	v.add_child(err); var h = hor(); v.add_child(h); h.add_child(ficha("Sortear", false, func(): ap.merge(sortear(int(ap.get("base", 0))), true); quer.emit("previa", ap); desenha.call(desenha), "", 15)); h.add_child(mola())
	h.add_child(forte_botao("Mudar para a cidade" if not nome_fixo else "Pronto", func():
		if nome_fixo: quer.emit("aparencia", ap)
		elif en.text.strip_edges().length() < 2: err.text = "Escolha um nome com pelo menos 2 letras."
		elif tracos.size() != 2: err.text = "Escolha dois jeitos de ser."
		else: quer.emit("enviar", {"t": "criar", "nome": en.text, "ap": ap, "tracos": tracos})))

func _traco(t: Array, k: String) -> void:
	if k in t: t.erase(k)
	else: t.append(k)
	if t.size() > 2: t.pop_front()

func erro_criacao(t: String) -> bool:
	if tela_cria: (tela_cria.find_child("erro", true, false) as Label).text = t; return true
	return false

static func sortear(base := -1) -> Dictionary: return {"base": base if base >= 0 else randi() % 2, "corpo": randi() % 3, "cabelo": randi() % 8, "roupa": randi() % 6, "acess": [0, 0, 1, 2, 3].pick_random(), "pele": "#" + PELES.pick_random(), "corcabelo": "#" + CABS.pick_random(), "corroupa": "#" + PANOS.pick_random(), "corbaixo": "#" + PANOS.pick_random()}

func entrar() -> void:
	for t in [tela_ini, tela_cria]: if t: t.queue_free()
	tela_ini = null; tela_cria = null; hud.visible = true

# ---------- avisos e conversa ----------
func aviso(t: String) -> void:
	var c = PanelContainer.new(); c.add_theme_stylebox_override("panel", caixa(14, TINTA, 9)); c.add_child(rot(t, 15, PAPEL)); c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; avisos.add_child(c); c.modulate.a = 0; var w = create_tween(); w.tween_property(c, "modulate:a", 1.0, 0.18); w.tween_interval(4.2); w.tween_property(c, "modulate:a", 0.0, 0.3); w.tween_callback(c.queue_free)
	while avisos.get_child_count() > 3: var x = avisos.get_child(0); avisos.remove_child(x); x.queue_free()

func fala(quem: String, t: String) -> void:
	falas.add_child(corrido((quem + ": " if quem else "") + t, 276, 14, TINTA if quem else SUAVE)); if falas.get_child_count() > 60: falas.get_child(0).queue_free()
	await get_tree().process_frame; await get_tree().process_frame; fala_rol.scroll_vertical = 1 << 20

func pedir_resposta(c: Variant) -> void:
	if convite: convite.queue_free(); convite = null
	if c == null: return
	convite = cartao(16); raiz.add_child(convite); prender(convite, Control.PRESET_CENTER_TOP, 0, 130); var v = vert(10); convite.add_child(v); v.add_child(rot("%s quer: %s" % [c.de, str(c.nome).to_lower()], 17, TINTA, true)); var h = hor(); h.alignment = BoxContainer.ALIGNMENT_END; v.add_child(h)
	for q in [["Agora não", false], ["Aceitar", true]]: h.add_child(ficha(q[0], q[1], func(): quer.emit("enviar", {"t": "resposta", "sim": q[1]}); pedir_resposta(null), "", 15))

# ---------- painel do personagem ----------
func _aba(n: String) -> void: aba = "" if aba == n else n; chave = ""; painel.visible = aba != ""; _pintar_abas(); atualizar_eu(eu)
func _pintar_abas() -> void: for n in abas: for e in ["normal", "hover"]: var s: StyleBoxFlat = abas[n].get_theme_stylebox(e).duplicate(); s.bg_color = JADE if n == aba else Color("ece1c8") if e == "normal" else Color("e0d2b2"); abas[n].add_theme_stylebox_override(e, s); abas[n].add_theme_color_override("font_color", PAPEL if n == aba else TINTA); abas[n].add_theme_color_override("font_hover_color", PAPEL if n == aba else TINTA)

static func humor_de(h: float) -> String: return "Radiante" if h >= 78 else "De bem com a vida" if h >= 60 else "Mais ou menos" if h >= 42 else "Para baixo" if h >= 24 else "Precisando de cuidados"
func relogio(m: float) -> void: minuto = m; hora.text = "%02d:%02d" % [int(m / 60) % 24, int(m) % 60 / 10 * 10]; dia.text = "Dia %d, %s" % [int(m / 1440) + 1, DIAS[int(m / 1440) % 7]]

func atualizar_eu(d: Dictionary) -> void:
	eu = d; if not d: return
	humor.text = humor_de(d.humor); for k in folhas: folhas[k].valor = d.nec[k] / 100.0
	dinheiro.text = milhar(d.dinheiro); var ks = [d.fila.map(func(t): return t.id)]
	if fila.get_meta("k", []) != ks:
		fila.set_meta("k", ks); for f in fila.get_children(): f.queue_free()
		for i in d.fila.size(): var t: Dictionary = d.fila[i]; var b = botao(t.nome, i == 0); b.tooltip_text = "Clique para cancelar"; b.pressed.connect(func(): quer.emit("enviar", {"t": "cancelar", "id": t.id})); fila.add_child(b)
	if aba == "" or not cat: return
	var ch = aba + str([d.planos, d.trab, d.tanques, d.rel, d.casa, d.fila.size()] if aba != "Saberes" else [d.hab]) + str(gente.size()) + str(carros.values().map(func(c): return [c.id, c.cor, c.lote]) if aba == "Carros" else "")
	if ch == chave: return
	chave = ch; for c in painel_v.get_children(): c.queue_free()
	match aba:
		"Planos": _p_planos()
		"Pessoas": _p_pessoas()
		"Saberes": _p_saberes()
		"Trabalho": _p_trabalho()
		"Carros": _p_carros()

static func milhar(v: float) -> String:
	var s = str(int(v))
	var r = ""
	for i in s.length(): r += s[i]; if (s.length() - i - 1) % 3 == 0 and i < s.length() - 1: r += ".";
	return r
func _par(a: String, b: String, ok := false) -> void: var h = hor(); painel_v.add_child(h); h.add_child(rot(a, 15, JADE if ok else TINTA)); h.add_child(mola()); h.add_child(rot(b, 13, SUAVE))
func _p_planos() -> void:
	painel_v.add_child(rot("Planos de hoje", 17, TINTA, true))
	for q in eu.planos: var a: Dictionary = cat.acoes.get(q.acao, cat.sociais.get(q.acao, {"nome": q.acao})); _par(a.nome, ("encomenda, " if q.get("trab", false) else "") + ("feito" if q.feito >= q.meta else "%d de %d, vale %d" % [q.feito, q.meta, q.premio]), q.feito >= q.meta)
func _laco(r: float) -> String: return "rixa" if r < -20 else "conhecidos" if r < 15 else "colegas" if r < 40 else "amigos" if r < 70 else "grandes amigos"
func _p_pessoas() -> void:
	var l = gente.values().filter(func(m): return m.id != voce); l.sort_custom(func(a, b): return eu.rel.get(str(a.id), 0) > eu.rel.get(str(b.id), 0)); painel_v.add_child(rot("Quem está na cidade", 17, TINTA, true))
	for m in l: var r: float = eu.rel.get(str(m.id), 0); _par(m.nome + ("" if m.npc else "  (jogador)"), "%s, %d" % [_laco(r), r])
func _p_saberes() -> void:
	painel_v.add_child(rot("O que você sabe fazer", 17, TINTA, true))
	for k in cat.habilidades: var v: float = eu.hab[k]; var h = hor(10); painel_v.add_child(h); var r = rot(cat.habilidades[k].nome, 15); r.custom_minimum_size.x = 110; h.add_child(r); h.add_child(barra(100.0 if v >= 10 else fmod(v, 1.0) * 100, JADE)); h.add_child(rot("nível %d" % int(v), 13, SUAVE))
func _emp(d: Dictionary) -> Callable: return func(): d["t"] = "emprego"; quer.emit("enviar", d)
func _p_trabalho() -> void:
	var t: Variant = eu.trab
	if t == null:
		painel_v.add_child(corrido("Escolha uma carreira. Dá para trocar quando quiser.", 340))
		for k in cat.carreiras: var c: Dictionary = cat.carreiras[k]; painel_v.add_child(risco()); var h = hor(); painel_v.add_child(h); h.add_child(rot(c.nome, 16, TINTA, true)); h.add_child(mola()); h.add_child(ficha("Entrar", false, _emp({"op": "entrar", "carreira": k}))); painel_v.add_child(corrido("%s Das %dh às %dh, %d por hora. Usa %s." % [c.desc, c.turno[0], c.turno[1], c.niveis[0].hora, cat.habilidades[c.hab].nome], 340, 13))
		return
	var c: Dictionary = cat.carreiras[t.c]; painel_v.add_child(rot(t.cargo, 19, TINTA, true)); painel_v.add_child(corrido("%s, das %dh às %dh, folga %s. %d por hora." % [c.ramos[t.r].nome if t.r else c.nome, c.turno[0], c.turno[1], " e ".join(c.folgas.map(func(q): return DIAS[int(q)])) if c.folgas else "nenhuma", t.hora], 340))
	var h = hor(10); painel_v.add_child(h); h.add_child(rot("Reconhecimento", 14)); h.add_child(barra(t.p)); h.add_child(rot("%d%%" % int(t.p), 13, SUAVE))
	if t.escolher:
		painel_v.add_child(rot("Escolha seu caminho nesta carreira:", 14, BARRO, true)); for k in c.ramos: var q = hor(); painel_v.add_child(q); var v = vert(0); q.add_child(v); v.add_child(rot(c.ramos[k].nome, 15, TINTA, true)); v.add_child(corrido(c.ramos[k].desc, 250, 13)); q.add_child(mola()); q.add_child(ficha("Seguir", true, _emp({"op": "ramo", "v": k})))
	elif t.prox != null: painel_v.add_child(corrido("Próximo cargo: %s. %s." % [t.prox.nome, "Habilidade pronta" if eu.hab[c.hab] >= t.prox.pede else "Pede %s %d (você tem %d)" % [cat.habilidades[c.hab].nome, t.prox.pede, int(eu.hab[c.hab])]], 340, 14))
	elif t.topo: painel_v.add_child(corrido("Você chegou ao topo da carreira!", 340))
	var f = flui(); painel_v.add_child(f); for k in cat.ritmos: f.add_child(ficha(cat.ritmos[k].nome, t.ritmo == k, _emp({"op": "ritmo", "v": k}), cat.ritmos[k].desc))
	var g = flui(); painel_v.add_child(g); g.add_child(ficha("Ir trabalhar", false, _emp({"op": "ir"}))); g.add_child(ficha("Vai sozinho: " + ("sim" if t.auto else "não"), false, _emp({"op": "auto", "v": not t.auto}))); g.add_child(ficha("Sair do emprego", false, func(): confirmar("Sair do emprego?", "Você deixa o cargo de %s. Se voltar um dia, recomeça um nível abaixo." % t.cargo, "Sair do emprego", _emp({"op": "sair"}))))
func _p_carros() -> void:
	if eu.casa == null: painel_v.add_child(corrido("Para ter um carro é preciso ter casa com vaga.", 340)); return
	var meus = carros.values().filter(func(c): return c.lote == eu.casa)
	for c in meus:
		var d: Dictionary = cat.carros[c.modelo]; var tq: float = eu.tanques.get(str(c.id), 100); var op = func(x: Dictionary): return func(): x.merge({"t": "carro", "id": c.id}); quer.emit("enviar", x)
		painel_v.add_child(rot(d.nome, 18, TINTA, true)); var h = hor(10); painel_v.add_child(h); h.add_child(rot("Tanque", 14)); h.add_child(barra(tq)); h.add_child(rot("%d%%" % tq, 13, SUAVE)); var f = flui(); painel_v.add_child(f)
		f.add_child(ficha("Dirigir", true, func(): quer.emit("enviar", {"t": "entrar_carro", "id": c.id}))); f.add_child(ficha("Mostrar", false, func(): quer.emit("mostrar", c))); f.add_child(ficha("Abastecer", false, op.call({"op": "abastecer"}))); f.add_child(ficha("Trazer (15)", false, op.call({"op": "guincho"}), "Leva o carro para a vaga de casa")); f.add_child(ficha("Pintar", false, func(): janela_pintar(c))); f.add_child(ficha("Vender", false, func(): confirmar("Vender %s?" % d.nome, "Você recebe %d pitangas e não dá para desfazer." % int(d.preco * 0.6), "Vender", op.call({"op": "vender"})))); painel_v.add_child(risco())
	if meus.size() < 2: painel_v.add_child(forte_botao("Ver carros à venda", loja))

func confirmar(titulo: String, t: String, sim: String, faz: Callable) -> void: var v = janela(titulo, 420); v.add_child(corrido(t, 420, 16)); var h = hor(); h.alignment = BoxContainer.ALIGNMENT_END; v.add_child(h); h.add_child(forte_botao(sim, func(): fechar_janela(); faz.call()))

## Miniatura 3D de um carro dentro de um cartão.
func _foto_carro(k: String, cor: int, tam := Vector2(250, 140)) -> SubViewportContainer:
	var s = SubViewportContainer.new(); s.custom_minimum_size = tam; s.stretch = true; var p = SubViewport.new(); p.own_world_3d = true; p.size = tam; p.render_target_update_mode = SubViewport.UPDATE_ONCE; p.msaa_3d = Viewport.MSAA_4X; s.add_child(p); var n = Node3D.new(); p.add_child(n); var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("d5e0d6"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("f3ead8"); e.environment.ambient_light_energy = 0.75; e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; n.add_child(e)
	var l = DirectionalLight3D.new(); l.rotation_degrees = Vector3(-48, 28, 0); l.light_energy = 1.6; l.shadow_enabled = true; n.add_child(l); var c = Camera3D.new(); n.add_child(c); c.fov = 30; c.position = Vector3(4.2, 2.2, 5.8); c.look_at_from_position(c.position, Vector3(0, 0.55, 0)); var chao = Malha.new(); chao.quad("piso:cfc8b4", Vector3(-20, 0, -20), Vector3(20, 0, -20), Vector3(20, 0, 20), Vector3(-20, 0, 20), Vector3.UP); n.add_child(chao.no("chao")); n.add_child(Carro.new().do_catalogo(cat.carros[k], Color(cat.pinturas[cor]))); return s

func loja() -> void:
	var v = janela("Garagem Pé na Tábua", 850); v.add_child(corrido("Você tem %s pitangas. Entregamos na vaga ao lado da sua casa." % milhar(eu.dinheiro), 850)); var g = GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 14); g.add_theme_constant_override("v_separation", 14); v.add_child(rolagem(g, Vector2(850, 560))); var ks = cat.carros.keys(); ks.sort_custom(func(a, b): return cat.carros[a].preco < cat.carros[b].preco)
	for n in ks.size():
		var k: String = ks[n]; var d: Dictionary = cat.carros[k]; var est = {"cor": n % cat.pinturas.size()}; var c = PanelContainer.new(); c.add_theme_stylebox_override("panel", _fundo()); g.add_child(c); var q = vert(6); c.add_child(q); var foto = vert(0); q.add_child(foto); var cores = hor(5)
		var pinta = func(eu_: Callable):
			for x in foto.get_children() + cores.get_children(): x.queue_free()
			foto.add_child(_foto_carro(k, est.cor)); for i in cat.pinturas.size(): cores.add_child(bolinha(Color(cat.pinturas[i]), i == est.cor, func(): est.cor = i; eu_.call(eu_), 22))
		pinta.call(pinta); var h = hor(); q.add_child(h); h.add_child(rot(d.nome, 18, TINTA, true)); h.add_child(mola()); h.add_child(rot(milhar(d.preco), 17, BARRO, true)); q.add_child(corrido("%s %d lugares." % [d.desc, d.lugares], 245, 13)); q.add_child(cores)
		for m in [["Velocidade", d.vmax / 15.0], ["Arranque", d.acel / 7.5], ["Economia", (1.7 - d.get("gasto", 1.0)) * 0.9], ["Na grama", d.get("grama", 0.5)]]: var z = hor(); q.add_child(z); var r = rot(m[0], 13, SUAVE); r.custom_minimum_size.x = 76; z.add_child(r); z.add_child(barra(m[1] * 100, JADE))
		var falta: float = d.preco - eu.dinheiro; var b = forte_botao("Faltam " + milhar(falta) if falta > 0 else "Comprar", func(): quer.emit("enviar", {"t": "carro", "op": "comprar", "modelo": k, "cor": est.cor}); fechar_janela()); b.disabled = falta > 0; q.add_child(b)
func _fundo() -> StyleBoxFlat: var s = caixa(16, Color("f1e7d0"), 10); s.shadow_size = 0; return s
func janela_pintar(c: Dictionary) -> void:
	var v = janela("Pintar " + cat.carros[c.modelo].nome, 380); var est = {"cor": int(c.cor)}; var foto = vert(0); v.add_child(foto); var cores = hor(6); v.add_child(cores)
	var pinta = func(eu_: Callable):
		for x in foto.get_children() + cores.get_children(): x.queue_free()
		foto.add_child(_foto_carro(c.modelo, est.cor, Vector2(380, 210))); for i in cat.pinturas.size(): cores.add_child(bolinha(Color(cat.pinturas[i]), i == est.cor, func(): est.cor = i; eu_.call(eu_), 32))
	pinta.call(pinta); v.add_child(forte_botao("Pintar por 60", func(): quer.emit("enviar", {"t": "carro", "op": "pintar", "id": c.id, "cor": est.cor}); fechar_janela()))

# ---------- mapa ----------
class Mapa extends Control:
	var ui: Interface; var perto = -1
	const CORES := {"praca": "d8a23f", "cooperativa": "7fa08f", "garagem": "c97a55", "teatro": "b86a80", "radio": "6d86a5", "clinica": "8fb7b5", "biblioteca": "b98f5c", "mercado": "d9925f", "parque": "86a860"}
	func _process(_d: float) -> void: queue_redraw()
	func _draw() -> void:
		var M: Dictionary = ui.cat.mapa; var k: float = size.x / M.larg; draw_style_box(ui._raio(Color("b9c79a"), 14), Rect2(Vector2.ZERO, size))
		for l in [[3.0, Color("e2d6bc")], [2.0, Color("7f7b76")]]:
			for v in M.avenidas: draw_rect(Rect2((v - l[0]) * k, M.ruas[0] * k, l[0] * 2 * k, (M.ruas[-1] - M.ruas[0]) * k), l[1])
			for r in M.ruas: draw_rect(Rect2(0, (r - l[0]) * k, size.x, l[0] * 2 * k), l[1])
		for r in M.ruas: draw_string(ui.forte, Vector2(size.x * 0.36, r * k + 5), M.nomes.get(str(int(r)), ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f7efdd"))
		for l in ui.lotes.values():
			var meu: bool = l.id == ui.eu.casa; var c = Color("b9553a") if meu else Color(CORES.get(l.lugar, "d8a23f")) if l.lugar else Color("cfd8b4") if l.vago else Color("f3e8d0"); var q = Rect2((l.x + 0.4) * k, (l.z + 0.4) * k, 13.2 * k, 15.2 * k)
			var s = ui._raio(c, 8); if perto == int(l.id): s.set_border_width_all(3); s.border_color = Color("22443c")
			draw_style_box(s, q); var ls = [""]
			for p in str(l.nome).split(" "):
				if ls[-1].length() + p.length() > 10 and ls[-1]: ls.append(p)
				else: ls[-1] = (ls[-1] + " " + p).strip_edges()
			for i in ls.size(): draw_string(ui.forte if meu or l.lugar else ui.fonte, q.position + Vector2(0, q.size.y / 2 + 5 + (i - (ls.size() - 1) / 2.0) * 16), ls[i], HORIZONTAL_ALIGNMENT_CENTER, q.size.x, 12, Color("fbf5e8") if meu else Color("22443c"))
		for c in ui.carros.values(): draw_set_transform(Vector2(c.x, c.z) * k, -c.rot); draw_style_box(ui._raio(Color(ui.cat.pinturas[int(c.cor)]), 3), Rect2(-5, -10, 10, 20)); draw_set_transform(Vector2.ZERO)
		for m in ui.gente.values(): var e: bool = m.id == ui.voce; var p = Vector2(m.no.position.x, m.no.position.z) * k; draw_circle(p, 9 if e else 6, Color("fbf5e8"), true, -1, true); draw_circle(p, 6.5 if e else 4, Color("b9553a") if e else Color("22443c") if m.npc else Color("4a6a9a"), true, -1, true)
	func _gui_input(ev: InputEvent) -> void:
		if not ev is InputEventMouse: return
		var q: Vector2 = ev.position / size.x * ui.cat.mapa.larg; perto = -1; for l in ui.lotes.values(): if Rect2(l.x, l.z, 14, 16).has_point(q): perto = int(l.id)
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and perto >= 0: var l: Dictionary = ui.lotes[perto]; ui.fechar_janela(); ui.quer.emit("ir_lote", l)
func _raio(c: Color, r: int) -> StyleBoxFlat: var s = StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.corner_detail = 6; return s
func abrir_mapa() -> void: var v = janela("Mapa da cidade", 960); var m = Mapa.new(); m.ui = self; m.custom_minimum_size = Vector2(960, 600); v.add_child(m); v.add_child(rot("Clique em um lugar para ir até lá. Se o carro estiver por perto, você vai de carro.", 14, SUAVE))

func abrir_ajuda() -> void:
	var v = janela("Menu", 620); var g = GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 18); v.add_child(g)
	for q in [["Clique", "em um objeto, pessoa, carro ou no chão para escolher o que fazer"], ["Botão direito", "gira a vista. A roda aproxima"], ["W A S D, Q E", "movem e giram a vista. No carro, W A S D dirigem"], ["Espaço, H, X", "no carro: frear, buzinar e sair"], ["F, M, Tab", "seguir seu personagem, mapa, ver a casa por fora"], ["R, C, Esc", "na reforma: gira o móvel, troca a cor, larga a ferramenta"], ["F11", "tela cheia"]]: g.add_child(rot(q[0], 15, TINTA, true)); g.add_child(corrido(q[1], 450, 15))
	if cat.get("mods"): v.add_child(corrido("Mods desta cidade: " + ", ".join(cat.mods.map(func(m): return m.nome)) + ".", 620))
	var f = flui(); v.add_child(f); f.add_child(ficha("Mudar aparência", false, func(): fechar_janela(); quer.emit("trocar_aparencia", null))); f.add_child(ficha("Fiquei preso", false, func(): fechar_janela(); quer.emit("enviar", {"t": "destravar"}))); f.add_child(ficha("Vontade própria: " + ("sim" if eu.get("autonomia") else "não"), false, func(): quer.emit("enviar", {"t": "autonomia", "v": not eu.autonomia}); fechar_janela()))
	if eu.get("casa") != null: var l: Dictionary = lotes[int(eu.casa)]; f.add_child(ficha("Visitas: " + ("podem entrar" if l.aberta else "não"), false, func(): quer.emit("enviar", {"t": "casa_aberta", "v": not l.aberta}); fechar_janela()))
	f.add_child(ficha("Qualidade: " + quer_qualidade, false, func(): quer.emit("qualidade", null); abrir_ajuda())); f.add_child(ficha("Sair da cidade", false, func(): fechar_janela(); quer.emit("voltar", null)))
var quer_qualidade := "média"

# ---------- volante ----------
func _montar_volante() -> void:
	volante = cartao(12); hud.add_child(volante); prender(volante, Control.PRESET_CENTER_BOTTOM, 0, -20); volante.visible = false; var h = hor(16); volante.add_child(h); var v = vert(-6); h.add_child(v); vel = rot("0", 34, TINTA, true); vel.custom_minimum_size.x = 66; vel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(vel); var k = rot("km/h", 13, SUAVE); k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(k)
	var m = vert(4); h.add_child(m); tanque = barra(100, JADE, 190); m.add_child(rot("Combustível", 13, SUAVE)); m.add_child(tanque); volante_dica = rot("", 13, SUAVE); m.add_child(volante_dica); bt_abast = ficha("Abastecer", false, func(): quer.emit("abastecer", null)); h.add_child(bt_abast); h.add_child(ficha("Buzinar", false, func(): quer.emit("enviar", {"t": "buzina"}))); bt_sair = forte_botao("Sair do carro", func(): quer.emit("enviar", {"t": "sair_carro"})); h.add_child(bt_sair)
	for b in h.get_children(): b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
