class_name Interface extends Tela
## Todas as telas do jogo: início, criação, painéis do personagem, trabalho, carros, mapa, reforma e conversa.
signal quer(acao: String, dados: Variant)
const DIAS := ["seg", "ter", "qua", "qui", "sex", "sáb", "dom"]
const PELES := ["f2cdaa", "dba77f", "b98058", "8d5a3b", "5f3b28", "432a1f"]; const CABS := ["1f1917", "4a2b1b", "8a5a30", "cfa866", "a5432f", "cfc9c0"]; const PANOS := ["b9553a", "3f7467", "d8a23f", "5f638f", "7f9550", "b86a80", "efe4cd", "39424f"]
var partes: Array[Parte] = []; var cat := {}; var eu = {}; var gente = {}; var carros = {}; var lotes = {}; var voce = 0; var aba = ""
var hud := Control.new(); var painel: PanelContainer; var painel_v: VBoxContainer; var abas = {}; var falas: VBoxContainer; var fala_rol: ScrollContainer; var fala_campo: LineEdit; var avisos: VBoxContainer; var volante: PanelContainer; var vel: Label; var tanque: ProgressBar; var volante_dica: Label; var bt_sair: Button; var bt_abast: Button; var obra: PanelContainer; var convite: PanelContainer; var tela_ini: Control; var tela_cria: Control; var bt_fora: Button; var bt_som: Button; var chave = ""

func montar() -> void:
	hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; raiz.add_child(hud); hud.visible = false
	var esq = vert(10); hud.add_child(esq); esq.position = Vector2(20, 20); esq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c = cartao(12); esq.add_child(c); var v = vert(0); c.add_child(v); v.add_child(texto(nome, 22, TINTA, true)); v.add_child(texto(humor, 14, SUAVE)); var f = hor(4); v.add_child(f)
	for k in NEC: var q = Folha.new(); q.rotulo = NEC[k]; q.fonte = fonte; f.add_child(q); folhas[k] = q
	var ab = flui(5); ab.custom_minimum_size.x = 372; v.add_child(ab); for n in partes.map(func(p): return p.aba).filter(func(n): return n != ""): var b = ficha(n, false, func(): _aba(n), "", 13); abas[n] = b; ab.add_child(b)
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
	for p in partes: p.no_inicio(v)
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
func criacao(ap: Dictionary, nome_fixo := "", novo := {}) -> void: Criacao.montar(self, ap, nome_fixo, novo)
func erro_criacao(t: String) -> bool:
	if tela_cria: (tela_cria.find_child("erro", true, false) as Label).text = t; return true
	return false

static func sortear(base := -1) -> Dictionary: return {"base": base if base >= 0 else randi() % 2, "rosto": randi() % 10000, "corpo": randi() % 3, "cabelo": randi() % 8, "roupa": randi() % 6, "acess": [0, 0, 1, 2, 3].pick_random(), "pele": "#" + PELES.pick_random(), "corcabelo": "#" + CABS.pick_random(), "corroupa": "#" + PANOS.pick_random(), "corbaixo": "#" + PANOS.pick_random()}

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
	convite = cartao(16); raiz.add_child(convite); prender(convite, Control.PRESET_CENTER_TOP, 0, 130); var v = vert(10); convite.add_child(v); v.add_child(rot("%s quer: %s%s" % [c.de, str(c.nome).to_lower(), ", com " + c.para if c.has("para") else ""], 17, TINTA, true)); var h = hor(); h.alignment = BoxContainer.ALIGNMENT_END; v.add_child(h)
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
	var parte: Parte = partes.filter(func(p): return p.aba == aba)[0]; var ch = aba + str(parte.chave())
	if ch == chave: return
	chave = ch; for c in painel_v.get_children(): c.queue_free()
	parte.painel(painel_v)

static func milhar(v: float) -> String:
	var s = str(int(v))
	var r = ""
	for i in s.length(): r += s[i]; if (s.length() - i - 1) % 3 == 0 and i < s.length() - 1: r += ".";
	return r
func confirmar(titulo: String, t: String, sim: String, faz: Callable) -> void: var v = janela(titulo, 420); v.add_child(corrido(t, 420, 16)); var h = hor(); h.alignment = BoxContainer.ALIGNMENT_END; v.add_child(h); h.add_child(forte_botao(sim, func(): fechar_janela(); faz.call()))

func _fundo() -> StyleBoxFlat: var s = caixa(16, Color("f1e7d0"), 10); s.shadow_size = 0; return s
func _raio(c: Color, r: int) -> StyleBoxFlat: var s = StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.corner_detail = 6; return s
func abrir_mapa() -> void: var v = janela("Mapa da cidade", 960); var m = Mapa.new(); m.ui = self; m.custom_minimum_size = Vector2(960, 600); v.add_child(m); v.add_child(rot("Clique em um lugar para ir até lá. Se o carro estiver por perto, você vai de carro.", 14, SUAVE))

func abrir_ajuda() -> void:
	var v = janela("Menu", 620); var g = GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 18); v.add_child(g)
	for q in [["Clique", "em um objeto, pessoa, carro ou no chão para escolher o que fazer"], ["Botão direito", "gira a vista. A roda aproxima"], ["W A S D, Q E", "movem e giram a vista. No carro, W A S D dirigem"], ["Espaço, H, X", "no carro: frear, buzinar e sair"], ["F, M, Tab", "seguir seu personagem, mapa, ver a casa por fora"], ["1 a 8", "trocam quem você controla na família"], ["Page Up, Page Down", "mostram o andar de cima e o de baixo"], ["R, C, Esc", "na reforma: gira o móvel, troca a cor, larga a ferramenta"], ["F11", "tela cheia"]]: g.add_child(rot(q[0], 15, TINTA, true)); g.add_child(corrido(q[1], 450, 15))
	if cat.get("mods"): v.add_child(corrido("Mods desta cidade: " + ", ".join(cat.mods.map(func(m): return m.nome)) + ".", 620))
	var f = flui(); v.add_child(f); f.add_child(ficha("Mudar aparência", false, func(): fechar_janela(); quer.emit("trocar_aparencia", null))); f.add_child(ficha("Fiquei preso", false, func(): fechar_janela(); quer.emit("enviar", {"t": "destravar"}))); f.add_child(ficha("Vontade própria: " + ("sim" if eu.get("autonomia") else "não"), false, func(): quer.emit("enviar", {"t": "autonomia", "v": not eu.autonomia}); fechar_janela()))
	if eu.get("casa") != null: var l: Dictionary = lotes[int(eu.casa)]; f.add_child(ficha("Visitas: " + ("podem entrar" if l.aberta else "não"), false, func(): quer.emit("enviar", {"t": "casa_aberta", "v": not l.aberta}); fechar_janela()))
	f.add_child(ficha("Qualidade: " + quer_qualidade, false, func(): quer.emit("qualidade", null); abrir_ajuda())); for p in partes: p.no_menu(f)
	f.add_child(ficha("Sair da cidade", false, func(): fechar_janela(); quer.emit("voltar", null)))
var quer_qualidade := "média"

# ---------- volante ----------
func _montar_volante() -> void:
	volante = cartao(12); hud.add_child(volante); prender(volante, Control.PRESET_CENTER_BOTTOM, 0, -20); volante.visible = false; var h = hor(16); volante.add_child(h); var v = vert(-6); h.add_child(v); vel = rot("0", 34, TINTA, true); vel.custom_minimum_size.x = 66; vel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(vel); var k = rot("km/h", 13, SUAVE); k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(k)
	var m = vert(4); h.add_child(m); tanque = barra(100, JADE, 190); m.add_child(rot("Combustível", 13, SUAVE)); m.add_child(tanque); volante_dica = rot("", 13, SUAVE); m.add_child(volante_dica); bt_abast = ficha("Abastecer", false, func(): quer.emit("abastecer", null)); h.add_child(bt_abast); h.add_child(ficha("Buzinar", false, func(): quer.emit("enviar", {"t": "buzina"}))); bt_sair = forte_botao("Sair do carro", func(): quer.emit("enviar", {"t": "sair_carro"})); h.add_child(bt_sair)
	for b in h.get_children(): b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
