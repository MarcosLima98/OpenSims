extends Node
## Passeio automático pelo jogo, usado nos testes: cada roteiro clica, espera, confere e fotografa.
var j: Node; var erros := 0

func _ready() -> void: j = get_parent(); await get_tree().process_frame; await call(OS.get_environment("ROTEIRO")); print("ROTEIRO fim, erros: ", erros); j.rede.fechar(); j._parar_servidor(); OS.delay_msec(300); OS.kill(OS.get_process_id())

func foto(n: String, quadros := 4) -> void:
	for i in quadros: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(OS.get_environment("FOTO") + "/" + n + ".png"); print("FOTO ", n, " tri ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " desenhos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
func ate(cond: Callable, seg := 20.0) -> bool:
	var t := Time.get_ticks_msec()
	while not cond.call(): await get_tree().process_frame; if Time.get_ticks_msec() - t > seg * 1000: return false
	return true
func ok(n: String, v: bool) -> void: print("OK     " if v else "FALHOU ", n); erros += 0 if v else 1
func ver(x: float, z: float, d: float, i := 0.7, g := 0.45, y := 0.8) -> void: j.seguir = false; j.foco = Vector3(x, y, z); j.dist = d; j.incl = i; j.giro = g
func meu() -> Morador: return j.gente[j.voce].no

func entrar_nova() -> void:
	j._quer("abrir", false); ok("tela de criação", await ate(func(): return j.ui.tela_cria != null, 30))
	j.rede.enviar({"t": "criar", "nome": "Marisol", "ap": {"base": 0, "corpo": 0, "cabelo": 7, "roupa": 2, "acess": 1, "pele": "#b98058", "corcabelo": "#4a2b1b", "corroupa": "#3f7467", "corbaixo": "#5f638f"}, "tracos": ["criativo", "sociavel"]})
	ok("entrou na cidade", await ate(func(): return j.na_cidade, 30))

func passeio() -> void:
	await foto("r0", 6); var t := Time.get_ticks_msec(); j._quer("abrir", false); await ate(func(): return j.ui.tela_cria != null or j.na_cidade, 30); print("abriu em ms ", Time.get_ticks_msec() - t); if j.ui.tela_cria: await foto("r1", 5)
	if not j.na_cidade: j.rede.enviar({"t": "criar", "nome": "Marisol", "ap": {"base": 0, "corpo": 0, "cabelo": 7, "roupa": 2, "acess": 1, "pele": "#b98058", "corcabelo": "#4a2b1b", "corroupa": "#3f7467", "corbaixo": "#5f638f"}, "tracos": ["criativo", "sociavel"]})
	t = Time.get_ticks_msec(); await ate(func(): return j.na_cidade, 30); print("montou em ms ", Time.get_ticks_msec() - t); await foto("r2", 8); ver(80, 50, 70, 0.75); await foto("r3", 6)
	ver(51, 16, 17, 0.6); await foto("r4", 6)

func entrar() -> void: j._quer("abrir", false); ok("entrou na cidade", await ate(func(): return j.na_cidade, 60)); await get_tree().create_timer(1.0).timeout

func acao(tipo: String, ac: String) -> Dictionary:
	var c: Vector3 = meu().position; var m = {}; var md := INF
	for o in j.cidade.todos(): if o.tipo == tipo and (o.no.position - c).length() < md: md = (o.no.position - c).length(); m = o
	j.rede.enviar({"t": "acao", "tipo": "obj", "acao": ac, "alvo": m.id}); return m

func poses() -> void:
	await entrar(); var l: Dictionary = j.lotes[j.eu.casa]; print("casa ", l.x, ",", l.z, " norte ", l.norte)
	for q in [["cama", "cochilar", "deitar"], ["cadeira", "sentar", "sentar"], ["chuveiro", "banho", "banho"], ["geladeira", "lanche", "usar"]]:
		acao(q[0], q[1]); ok(q[1], await ate(func(): return meu().pose == q[2], 40)); await get_tree().create_timer(1.2).timeout; var p := meu().position; ver(p.x, p.z, 5.5, 0.75, 0.5, 0.7); await foto("s_" + q[0], 5)
		j.rede.enviar({"t": "cancelar", "id": j.eu.fila[0].id if j.eu.fila else 0}); await get_tree().create_timer(0.6).timeout

func medir() -> void:
	await entrar(); var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	for q in [["rua", 51, 27, 16, 0.6], ["casa", 19, 16, 13, 0.85], ["cidade", 80, 50, 70, 0.75], ["dirigindo", 80, 28, 10, 0.3]]:
		ver(q[1], q[2], q[3], q[4]); await get_tree().create_timer(2.5).timeout; var t0 := Time.get_ticks_usec(); var n := 0; var g := 0.0; var c := 0.0
		while Time.get_ticks_usec() - t0 < 3000000: await get_tree().process_frame; n += 1; g += RenderingServer.viewport_get_measured_render_time_gpu(vp); c += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		print("MEDE %-10s %.0f qps  gpu %.1f  desenho cpu %.1f  script %.1f  tri %d  chamadas %d" % [q[0], n / 3.0, g / n, c / n, Performance.get_monitor(Performance.TIME_PROCESS) * 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])

func deitada() -> void:
	await entrar(); acao("cama", "cochilar"); await ate(func(): return meu().pose == "deitar", 40); await get_tree().create_timer(0.8).timeout; var p := meu().position; print("MEDE ", p, " rot ", meu().rotation.y); ver(p.x, p.z, 5, 0.7, 0.6, 0.7); await foto("t1", 4); ver(p.x, p.z, 5, 1.4, 0.0, 0.7); await foto("t2", 4)

func painel_e_trabalho() -> void:
	await entrar(); j.rede.enviar({"t": "emprego", "op": "entrar", "carreira": "voz"}); j.rede.enviar({"t": "carro", "op": "comprar", "modelo": "andorinha", "cor": 0}); await get_tree().create_timer(1.5).timeout
	j.ui._aba("Trabalho"); await foto("u1", 6); j.ui._aba("Carros"); await foto("u2", 4); j.parte("aba_carros").loja(); await foto("u3", 8); j.ui.abrir_mapa(); await foto("u4", 6); j.ui.fechar_janela(); j.ui._aba("Carros")
	var c: Dictionary = j.carros.values().filter(func(q): return q.lote == j.eu.casa)[0]; ok("indo de carro ao trabalho", await ate(func(): return j.eu.carro != null, 60)); ver(c.x, c.z, 9, 0.35, 0.8); j.seguir = true; await get_tree().create_timer(6.0).timeout; await foto("u5", 4)
	ok("chegou e trabalha", await ate(func(): return j.eu.trab and j.eu.trab.min > 1, 90)); var p := meu().position; ver(p.x, p.z, 8, 0.7, 2.6); await get_tree().create_timer(1.0).timeout; await foto("u6", 5)

func tecla(k: Key, liga: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = liga; Input.parse_input_event(e)

func volante() -> void:
	await entrar(); j.rede.enviar({"t": "carro", "op": "comprar", "modelo": "cabrita", "cor": 2}); await get_tree().create_timer(1.0).timeout; var c: Dictionary = j.carros.values().filter(func(q): return q.lote == j.eu.casa)[0]
	j.rede.enviar({"t": "entrar_carro", "id": c.id}); ok("entrou no carro", await ate(func(): return j.motorista(), 40)); await foto("v1", 4); var z0: float = c.z
	tecla(KEY_S, true); await get_tree().create_timer(1.35).timeout; tecla(KEY_A, true); await get_tree().create_timer(1.9).timeout; tecla(KEY_S, false); tecla(KEY_A, false); tecla(KEY_SPACE, true); await get_tree().create_timer(0.8).timeout; tecla(KEY_SPACE, false); ok("saiu da vaga", absf(c.z - z0) > 3); print("MEDE pos ", c.x, " ", c.z, " rot ", c.rot); await foto("v2", 4)
	tecla(KEY_W, true); await get_tree().create_timer(0.4).timeout; var a := Vector2(c.x, c.z); await get_tree().create_timer(1.8).timeout; var v: float = c.vel; print("MEDE vel ", v, " rot ", c.rot, " andou ", a.distance_to(Vector2(c.x, c.z))); await foto("v3", 2); tecla(KEY_W, false); ok("andou para a frente", v > 3); tecla(KEY_SPACE, true); await get_tree().create_timer(1.6).timeout; tecla(KEY_SPACE, false); print("MEDE pos ", c.x, " ", c.z, " tanque ", j.eu.tanques); j.rede.enviar({"t": "sair_carro"}); ok("saiu do carro", await ate(func(): return j.eu.carro == null, 5))

func reforma() -> void:
	await entrar(); j.obra.abrir(); ok("abriu a reforma", j.obra.ativa); var l: Dictionary = j.lotes[j.eu.casa]; await foto("w1", 8); var n: int = j.cidade.lotes[l.id].objetos.size(); var norte: bool = l.norte; var din = j.eu.dinheiro
	j.obra.aba = "jardim"; j.obra.ferramenta({"f": "por", "tipo": "banco"}); var z: float = l.z + (14.0 if norte else 1.0); j.obra.g = Vector2(l.x + 5.0, z + 0.5); await foto("w2", 4); j.obra.soltar(Vector2.ZERO); ok("comprou um banco", await ate(func(): return j.cidade.lotes[l.id].objetos.size() == n + 1, 5))
	var np: int = l.paredes.size(); j.obra.aba = "estrutura"; j.obra.ferramenta({"f": "parede"}); j.obra.g = Vector2(l.x + 1, z - 1); j.obra.apertar(); j.obra.g = Vector2(l.x + 1, z + 1); j.obra.soltar(Vector2.ZERO); ok("ergueu parede", await ate(func(): return j.lotes[l.id].paredes.size() == np + 2, 5))
	j.obra.ferramenta({"f": "pintar", "cor": 3}); var a: Array = l.paredes[0]; j.obra.g = Vector2(a[1] + (0.5 if a[0] == "h" else 0.0), a[2] + (0.5 if a[0] == "v" else 0.0)); j.obra.apertar(); await foto("w3", 4); j.obra.soltar(Vector2.ZERO); ok("pintou", await ate(func(): return j.lotes[l.id].paredes.any(func(p): return p[0] == a[0] and p[1] == a[1] and p[2] == a[2] and p[4] == 3), 5))
	j.obra.aba = "pisos"; j.obra.ferramenta({"f": "piso", "piso": "pedra"}); var npi: int = l.pisos.size(); j.obra.g = Vector2(l.x + 9.5, z + 0.5); j.obra.apertar(); j.obra.g = Vector2(l.x + 11.5, z + 1.5); j.obra.soltar(Vector2.ZERO); ok("colocou piso", await ate(func(): return j.lotes[l.id].pisos.size() > npi, 5)); await foto("w4", 5)
	var npi2: int = j.lotes[l.id].pisos.size(); atalho(KEY_Z); ok("desfez o piso", await ate(func(): return j.lotes[l.id].pisos.size() == npi, 5)); atalho(KEY_Y); ok("refez o piso", await ate(func(): return j.lotes[l.id].pisos.size() == npi2, 5))
	for i in 4: atalho(KEY_Z); await get_tree().create_timer(0.4).timeout
	ok("desfez tudo", j.lotes[l.id].paredes.size() == np and j.lotes[l.id].pisos.size() == npi and j.cidade.lotes[l.id].objetos.size() == n); ok("dinheiro voltou", j.eu.dinheiro == din); await foto("w5", 5); j.obra.fechar()
func prontas() -> void:
	await entrar(); j.obra.abrir(); j.obra.aba = "plantas"; j.obra.pintar(); await foto("p1", 6); var l: Dictionary = j.lotes[j.eu.casa]; var pl: Parte = j.parte("plantas"); var n: int = j.cidade.lotes[l.id].objetos.size()
	var z: int = l.z + (12 if l.norte else 2); j.obra.ferramenta({"f": "copiar", "dono": pl}); j.obra.g = Vector2(l.x + 1.5, z + 0.5); j.obra.apertar(); j.obra.g = Vector2(l.x + 2.5, z + 1.5); await foto("p2", 3); j.obra.soltar(Vector2.ZERO); ok("copiou", not pl.mao.is_empty())
	j.obra.g = Vector2(l.x + 6.0, l.z + (15.0 if l.norte else 1.0)); if pl.mao: tecla_unica(KEY_R); await foto("p3", 4); j.obra.apertar(); j.obra.soltar(Vector2.ZERO); ok("colou", await ate(func(): return j.cidade.lotes[l.id].objetos.size() == n + 2, 5)); await foto("p6", 3); atalho(KEY_Z); ok("desfez a cópia", await ate(func(): return j.cidade.lotes[l.id].objetos.size() == n, 5))
	var nome := "Teste %d" % randi(); Planta.guardar(pl._casa_atual(), nome); var minha: Array = Planta.todas().filter(func(p): return p.nome == nome); ok("guardou a casa", minha.size() == 1 and minha[0].objetos.size() == n)
	var pr: Dictionary = Planta.todas().filter(func(p): return p.nome == "Quintal")[0]; pl.ver(pr); await foto("p4", 4); ui_fecha(); pl.trocar(pr); ok("trocou de casa", await ate(func(): return j.cidade.lotes[l.id].objetos.size() == pr.objetos.size(), 6)); await foto("p5", 10)
	pl.trocar(minha[0]); ok("voltou à casa guardada", await ate(func(): return j.cidade.lotes[l.id].objetos.size() == n, 6)); DirAccess.remove_absolute(ProjectSettings.globalize_path(minha[0].arq)); atalho(KEY_Z); ok("desfez a troca", await ate(func(): return j.cidade.lotes[l.id].objetos.size() == pr.objetos.size(), 6)); j.obra.fechar()
func cuidados() -> void:
	await entrar(); j.ui._aba("Casa"); var l: Dictionary = j.lotes[j.eu.casa]; var os: Dictionary = j.cidade.lotes[l.id].objetos; await ate(func(): return j.eu.sis.contas != null, 3); await foto("k1", 8)
	ok("veio com fogo, sujeira e defeito", ["fogo", "sujeira"].all(func(t): return os.values().any(func(o): return o.tipo == t)) and os.values().any(func(o): return o.est == "quebrado"))
	var alvo := func(t: String) -> Dictionary: var r := os.values().filter(func(o): return o.tipo == t); return r[0] if r else {}
	var f: Dictionary = alvo.call("fogo"); ver(f.x - 2.0, f.z - 0.5, 9, 0.85); await get_tree().create_timer(1.0).timeout; await foto("k2", 6); j.seguir = false
	j.rede.enviar({"t": "pagar_conta"}); ok("pagou a conta", await ate(func(): return j.eu.sis.contas.divida == 0 and not j.eu.sis.contas.cortada, 5)); j.rede.enviar({"t": "faxina"}); ok("chamou a faxina", await ate(func(): return j.eu.sis.limpeza.vindo, 5))
	for i in 12:
		f = alvo.call("fogo"); if f.is_empty(): break
		var fid: int = f.id; j.rede.enviar({"t": "acao", "tipo": "obj", "acao": "apagar", "alvo": fid}); await ate(func(): return not os.has(fid), 12)
	ok("apagou o fogo", await ate(func(): return alvo.call("fogo").is_empty() and not j.eu.sis.perigos.fogo, 4))
	ok("faxina limpou", await ate(func(): return alvo.call("sujeira").is_empty(), 30)); var q: Array = os.values().filter(func(o): return o.est == "quebrado"); var i: int = q[0].id; j.rede.enviar({"t": "acao", "tipo": "obj", "acao": "reparar", "alvo": i}); ok("consertou", await ate(func(): return os[i].est == "", 60)); await foto("k3", 6)
func quintal() -> void:
	await entrar(); j.obra.abrir(); var l: Dictionary = j.lotes[j.eu.casa]; var n: int = l.paredes.size(); var z: float = l.z + (12.0 if l.norte else 1.0)
	j.obra.aba = "estrutura"; j.obra.ferramenta({"f": "cerca"}); await foto("q1", 4)
	var risca := func(f: Dictionary, a: Vector2, b: Vector2) -> void: j.obra.ferramenta(f); j.obra.g = a; j.obra.apertar(); j.obra.g = b; j.obra.soltar(Vector2.ZERO)
	risca.call({"f": "cerca", "cor": 0}, Vector2(l.x + 7, z - 0), Vector2(l.x + 14, z)); risca.call({"f": "cerca", "cor": 0}, Vector2(l.x + 7, z), Vector2(l.x + 7, z + 3)); risca.call({"f": "mureta", "cor": 0}, Vector2(l.x + 7, z + 3), Vector2(l.x + 14, z + 3)); ok("cercou", await ate(func(): return j.lotes[l.id].paredes.size() == n + 17, 6))
	risca.call({"f": "portao"}, Vector2(l.x + 7.05, z + 1.5), Vector2(l.x + 7.05, z + 1.5)); ok("abriu o portão", await ate(func(): return j.lotes[l.id].paredes.any(func(p): return p[3] == 6), 5))
	var np: int = j.lotes[l.id].pisos.size(); var px: int = l.x + 5; var pz: int = l.z + (0 if l.norte else 13)      # o fundo do lote é livre
	risca.call({"f": "piso", "piso": "piscina"}, Vector2(px + 0.5, pz + 0.5), Vector2(px + 3.5, pz + 2.5)); ok("fez a piscina", await ate(func(): return j.lotes[l.id].pisos.size() > np, 5)); j.obra.fechar(); ver(px + 2, pz + 1.5, 10, 0.7, 2.9 if l.norte else 0.3); await get_tree().create_timer(1.5).timeout; await foto("q2", 8)
	j.rede.enviar({"t": "nadar", "x": px + 1, "z": pz + 1}); ok("nadou", await ate(func(): return j.gente[j.voce].no.pose == "nadar", 25)); j.seguir = true; j.dist = 6; j.incl = 0.6; await get_tree().create_timer(2.5).timeout; await foto("q3", 6); await get_tree().create_timer(3.0).timeout; await foto("q4", 6)
func cores() -> void:
	await entrar(); j.obra.abrir(); var l: Dictionary = j.lotes[j.eu.casa]; var os: Dictionary = j.cidade.lotes[l.id].objetos; var grana: float = j.eu.dinheiro
	var alvo := func(t: String) -> Dictionary:
		for o in os.values(): if o.tipo == t: return o
		return {}
	var muda := func(t: String, v: int) -> void: var o: Dictionary = alvo.call(t); j.obra.cor = o.cor; j.obra.ferramenta({"f": "acabar", "tipo": t, "id": o.id}); j.obra._acabar(v); ok("mudou " + t, await ate(func(): return alvo.call(t).get("cor") == v, 5))
	j.seguir = false; ver(l.x + 6, l.z + 8, 9, 0.8, 0.3); await foto("m1", 6)
	await muda.call("sofa", 7 + 400 + 3000); await foto("m2", 6); await muda.call("cama", 6 + 200 + 1000); await muda.call("mesa", 500); await muda.call("geladeira", 9 + 20000); await muda.call("luminaria", 11 + 30000); await foto("m3", 8)
	ver(alvo.call("sofa").x + 1, alvo.call("sofa").z + 0.5, 4.5, 0.6, 1.2); await foto("m4", 8); ok("foi de graça", j.eu.dinheiro == grana); j.rede.enviar({"t": "desfazer"}); ok("desfez", await ate(func(): return alvo.call("luminaria").cor == 0, 5))
func cidades() -> void:
	var c: Parte = j.parte("cidades"); await foto("c1", 6); await entrar(); j._voltar(); await get_tree().process_frame; c.abrir(); await get_tree().process_frame; var l: Array = c.pedir(["listar"]).ok; ok("listou a cidade", l.size() == 1 and l[0].gente.size() == 1); var velha: String = c.atual
	c._faz(["criar", "Praia do Sossego"], func(id): c.escolher(id, "Praia do Sossego")); ok("criou e escolheu", c.atual.begins_with("praia-do-sossego-")); await foto("c2", 6)
	c._faz(["duplicar", velha]); ok("duplicou", c.pedir(["listar"]).ok.size() == 3); c.copias({"id": velha, "nome": "Minha cidade"}); await foto("c3", 6); ok("tem cópia de segurança", c.pedir(["copias", velha]).ok.size() >= 1)
	j.ui.fechar_janela(); await entrar_nova(); ok("está na cidade nova", j.lugar == "cidade:" + c.atual and j.minuto < 600); ok("não mexe com a cidade aberta", c.pedir(["apagar", velha]).has("erro")); await foto("c4", 6)
func andares() -> void:
	await entrar(); j.obra.abrir(); var l: Dictionary = j.lotes[j.eu.casa]; var L: Lote = j.cidade.lotes[l.id]; var A: Parte = j.parte("andares"); var F := Lote.FAIXA
	var z: float = l.z + (4 if l.norte else 5); var gira := 0.3 if l.norte else 2.9; var qs := L.cobertos.keys(); var pisa := func(q: Vector2i, piso: String) -> void: j.obra.ferramenta({"f": "piso", "piso": piso}); j.obra.g = Vector2(q) + Vector2(0.5, 0.5); j.obra.apertar(); j.obra.soltar(Vector2.ZERO)
	var a := Vector2i(99999, 99999); var b := Vector2i(-1, -1)
	for q: Vector2i in qs: a = a.min(q); b = b.max(q)
	A.mudar(1); await get_tree().create_timer(0.3).timeout; ok("vê o andar de cima", j.andar_visto == 1)
	j.obra.ferramenta({"f": "piso", "piso": "madeira"}); j.obra.g = Vector2(a) + Vector2(0.5, 0.5); j.obra.apertar(); j.obra.g = Vector2(b) + Vector2(0.5, 0.5); j.obra.soltar(Vector2.ZERO); ok("fez o piso de cima", await ate(func(): return L.nivel(1).dados.pisos.size() == qs.size(), 6))
	var risca := func(f: String, p: Vector2, q: Vector2) -> void: j.obra.ferramenta({"f": f, "cor": 0}); j.obra.g = p; j.obra.apertar(); j.obra.g = q; j.obra.soltar(Vector2.ZERO)
	var c := Vector2(b) + Vector2.ONE; var v := Vector2(a); risca.call("parede", v, Vector2(c.x, v.y)); risca.call("parede", v, Vector2(v.x, c.y)); risca.call("parede", c, Vector2(c.x, v.y)); risca.call("parede", c, Vector2(v.x, c.y)); ok("fechou em cima", await ate(func(): return L.nivel(1).cobertos.size() == qs.size(), 6))
	for u in [Vector2(v.x + 2.5, c.y), Vector2(v.x + 5.5, c.y), Vector2(v.x, v.y + 3.5)]: j.obra.ferramenta({"f": "janela"}); j.obra.g = u; j.obra.apertar(); j.obra.soltar(Vector2.ZERO)
	A.mudar(-1); await get_tree().create_timer(0.3).timeout; var e := Vector2i(a.x + 2, a.y + 2); var cabe := false
	for x in range(a.x, b.x): for y in range(a.y + 1, b.y - 3): if not cabe: j.obra.f = {"f": "por", "tipo": "escada"}; j.obra.rot = 0; if j.obra._cabe(Vector2i(x, y)) and not l.paredes.any(func(w): return w[0] == "h" and w[1] == x and w[2] >= y and w[2] <= y + 4): e = Vector2i(x, y); cabe = true
	j.obra.ferramenta({"f": "por", "tipo": "escada"}); j.obra.rot = 0; j.obra.g = Vector2(e.x + 0.5, e.y + 2); j.obra.soltar(Vector2.ZERO); ok("pôs a escada", await ate(func(): return not L.nivel(1).furos.is_empty(), 6)); ver(e.x + 2, e.y + 3, 11, 0.75, gira); await foto("a1", 10)
	A.mudar(1); await get_tree().create_timer(0.2).timeout; j.obra.ferramenta({"f": "por", "tipo": "cama_casal"}); j.obra.rot = 0; j.obra.g = Vector2(b.x - 0.0, b.y - 0.0); j.obra.soltar(Vector2.ZERO); ok("cama em cima", await ate(func(): return L.nivel(1).objetos.size() == 1, 6)); j.obra.ferramenta({}); await foto("a2", 10); j.obra.fechar()
	j.por_fora = true; ver(l.x + 7, l.z + 8, 26, 0.35, gira, 2.5); await foto("a3", 14); j.por_fora = false
	var cama: Dictionary = L.nivel(1).objetos.values()[0]; j.rede.enviar({"t": "acao", "tipo": "obj", "acao": "cochilar", "alvo": cama.id}); j.seguir = true; j.dist = 9; j.incl = 0.7
	ok("na escada", await ate(func(): return meu().position.y > 1.2 and meu().position.y < 2.0, 45)); await foto("a4", 1); ok("deitou em cima", await ate(func(): return meu().pose == "deitar" and meu().andar == 1, 20)); await get_tree().create_timer(1.0).timeout; await foto("a5", 6)
func porao() -> void:
	await entrar(); j.obra.abrir(); var l: Dictionary = j.lotes[j.eu.casa]; var L: Lote = j.cidade.lotes[l.id]; var A: Parte = j.parte("andares"); A.mudar(-1); await get_tree().create_timer(0.3).timeout
	var o := Vector2(l.x + 4, l.z + (0 if l.norte else 9)); j.obra.ferramenta({"f": "piso", "piso": "ladrilho"}); j.obra.g = o + Vector2(0.5, 0.5); j.obra.apertar(); j.obra.g = o + Vector2(6.5, 5.5); j.obra.soltar(Vector2.ZERO); ok("cavou", await ate(func(): return L.nivel(-1).dados.pisos.size() == 42, 6))
	j.obra.ferramenta({"f": "por", "tipo": "escada"}); j.obra.rot = 1; j.obra.g = o + Vector2(3, 0.5 if l.norte else 5.5); j.obra.soltar(Vector2.ZERO); ok("escada do porão", await ate(func(): return L.nivel(-1).objetos.size() == 1, 6)); j.obra.ferramenta({"f": "por", "tipo": "saco"}); j.obra.g = o + Vector2(5.5, 3.5); j.obra.soltar(Vector2.ZERO); ok("saco de treino", await ate(func(): return L.nivel(-1).objetos.size() == 2, 6)); j.obra.ferramenta({}); ver(o.x + 3.5, o.y + 3, 12, 0.85, 0.3); await foto("s1", 10)
	A.mudar(1); await get_tree().create_timer(0.3).timeout; j.obra.fechar(); ver(o.x + 3, o.y + 1, 9, 0.8, 2.9 if l.norte else 0.3); await foto("s2", 10); var s: Dictionary = L.nivel(-1).objetos.values().filter(func(q): return q.tipo == "saco")[0]
	j.rede.enviar({"t": "acao", "tipo": "obj", "acao": "treinar", "alvo": s.id}); j.seguir = true; j.dist = 8; ok("treinou no porão", await ate(func(): return meu().pose == "treinar" and meu().andar == -1, 45)); await get_tree().create_timer(1.0).timeout; await foto("s3", 8)
func telhado() -> void:
	await entrar(); j.obra.abrir(); var l: Dictionary = j.lotes[j.eu.casa]; var L: Lote = j.cidade.lotes[l.id]; var P: Parte = j.parte("telhado"); var gira := 0.5 if l.norte else 2.7; j.obra.aba = "telhado"; j.obra.ferramenta({}); ver(l.x + 7, l.z + 8, 24, 0.6, gira, 2.0); await get_tree().create_timer(0.4).timeout; await foto("t1", 10)
	P._por(0, "quatro"); ok("quatro águas", await ate(func(): return L.dados.telhado[0] == "quatro", 5)); P._por(1, 3); await ate(func(): return L.dados.telhado[1] == 3, 5); await foto("t2", 10)
	P._por(0, "lado"); await ate(func(): return L.dados.telhado[0] == "lado", 5); P._por(2, 2); ok("alto", await ate(func(): return L.dados.telhado[2] == 2, 5)); await foto("t3", 10)
	var a := Vector2i(99999, 99999); var b := Vector2i(-1, -1)
	for q: Vector2i in L.cobertos: a = a.min(q); b = b.max(q)
	b += Vector2i.ONE; var z0 := a.y if not l.norte else b.y; var s := -1 if not l.norte else 1; j.rede.enviar({"t": "construir", "op": "paredes", "tipo": 1, "cor": 0, "lista": [["v", a.x + 4, mini(z0, z0 + s)], ["v", a.x + 4, mini(z0 + s, z0 + 2 * s)], ["v", b.x, mini(z0, z0 + s)], ["v", b.x, mini(z0 + s, z0 + 2 * s)]] + range(a.x + 4, b.x).map(func(x): return ["h", x, z0 + 2 * s])})
	await get_tree().create_timer(0.6).timeout; P._por(0, "quatro"); await get_tree().create_timer(0.4).timeout; P._por(2, 1); await get_tree().create_timer(0.6).timeout; ok("casa em L", L.cobertos.size() > (b.x - a.x) * (b.y - a.y)); await foto("t4", 10)
	j.rede.enviar({"t": "construir", "op": "pisos", "tipo": "madeira", "lista": range((b.x - a.x - 4) * 5).map(func(i): return [a.x + 4 + i % (b.x - a.x - 4), a.y + 1 + i / (b.x - a.x - 4) + 1000])}); await get_tree().create_timer(0.5).timeout
	j.rede.enviar({"t": "construir", "op": "paredes", "tipo": 1, "cor": 0, "lista": range(a.x + 4, b.x).map(func(x): return ["h", x, a.y + 1001]) + range(a.x + 4, b.x).map(func(x): return ["h", x, a.y + 1006]) + range(5).map(func(i): return ["v", a.x + 4, a.y + 1001 + i]) + range(5).map(func(i): return ["v", b.x, a.y + 1001 + i])}); await get_tree().create_timer(0.6).timeout; ok("sobrado", L.nivel(1).cobertos.size() == (b.x - a.x - 4) * 5); await foto("t5", 10); j.obra.fechar(); await foto("t6", 4)
func curvas() -> void:
	await entrar(); j.obra.abrir(); var l: Dictionary = j.lotes[j.eu.casa]; var L: Lote = j.cidade.lotes[l.id]; var x: int = l.x; var z: int = l.z; var gira := 0.5
	var ps := []; for i in 8: ps.append(["h", 3 + i, 3, 3 if i in [2, 5] else 1, 0]); ps.append(["v", 3, 3 + i, 1, 0])
	for i in 5: ps.append(["v", 11, 3 + i, 3 if i == 2 else 1, 0]); ps.append(["h", 3 + i, 11, 2 if i == 3 else 1, 0])
	ps.append(["c30", 8, 8, 3, 0]); var qs := []; for a in 8: for b in 8: qs.append([3 + a, 3 + b, "madeira"])
	j.rede.enviar({"t": "colar", "x": 0, "z": 0, "limpar": true, "planta": {"paredes": ps, "pisos": qs, "objetos": [["sofa", 4, 4, 0, 1], ["mesa", 6, 6, 0, 0]]}}); ok("casa com canto redondo", await ate(func(): return L.cobertos.size() == 63 or L.cobertos.size() == 64, 8)); ver(x + 7, z + 7, 15, 0.8, gira); await foto("k1", 12)
	var risca := func(f: String, p: Vector2, q: Vector2, r := 0) -> void: j.obra.ferramenta({"f": f, "cor": 2}); j.obra.rot = r; j.obra.g = p + Vector2(x, z); j.obra.apertar(); j.obra.g = q + Vector2(x, z)
	risca.call("parede", Vector2(3, 8), Vector2(6, 11)); await foto("k2", 4); j.obra.soltar(Vector2.ZERO); ok("parede na diagonal", await ate(func(): return L.corte.size() == 5 + 3, 5))
	risca.call("curva", Vector2(11, 2), Vector2(13, 4)); await foto("k3", 4); j.obra.ferramenta({"f": "mureta", "cor": 1}); risca.call("mureta", Vector2(1, 11), Vector2(3, 13)); j.obra.soltar(Vector2.ZERO); risca.call("cerca", Vector2(3, 13), Vector2(5, 15)); j.obra.soltar(Vector2.ZERO)
	j.rede.enviar({"t": "construir", "op": "paredes", "tipo": 5, "cor": 0, "lista": [["c41", x + 13, z + 11]]}); await get_tree().create_timer(0.6).timeout; j.obra.ferramenta({}); await foto("k4", 10); j.obra.g = Vector2(x + 10.2, z + 10.2); ok("acha a curva", j.obra._perto(j.obra.g)[0] == "c30"); j.obra.fechar()
	var P := Planta.casa(L); ok("gira a planta", Planta.girar(Planta.girar(Planta.girar(Planta.girar(P)))).paredes.map(str).all(func(w): return w in P.paredes.map(str))); j.por_fora = true; ver(x + 7, z + 8, 20, 0.45, gira, 2.0); await foto("k5", 12); ver(x + 7, z + 8, 20, 0.35, gira + 0.8, 2.0); await foto("k6", 12)
## Prova do pacote pronto: abre como quem clica, sem precisar de placa de vídeo.
func pacote() -> void:
	print("PYTHON ", j.programa_py, " RAIZ ", j.raiz_py); await get_tree().create_timer(1.0).timeout; j._quer("abrir", false); ok("abriu a cidade", await ate(func(): return j.rede.ligado and not j.cat.is_empty(), 60)); await get_tree().create_timer(2.0).timeout
	var c: Dictionary = j.parte("cidades").pedir(["listar"]); print("MEDE cidades ", c); ok("lista as cidades", c.get("ok") is Array and not c.ok.any(func(q): return q.id == "fichas")); ok("lê endereço de amigo", j._saida(["-c", "from opensim import ler_endereco; print(ler_endereco('10.0.0.5') or '')"])[1].contains("10.0.0.5"))
	ok("achou as casas prontas", Planta.todas().size() >= 3); ok("achou as partes", j.partes.size() >= 8)
func ui_fecha() -> void: j.ui.fechar_janela()
func tecla_unica(k: Key) -> void: for ap in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = ap; Input.parse_input_event(e)
func atalho(k: Key) -> void:
	for ap in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.ctrl_pressed = true; e.pressed = ap; Input.parse_input_event(e)

func noite() -> void: await entrar(); await get_tree().create_timer(1.5).timeout; await foto("x1", 6); var l: Dictionary = j.lotes[j.eu.casa]; ver(l.x + 7, l.z + 8, 14, 0.8); await get_tree().create_timer(1.2).timeout; await foto("x2", 5); ver(80, 28, 30, 0.35, 1.1); await get_tree().create_timer(1.2).timeout; await foto("x3", 5)

func visita() -> void:
	j._quer("visitar", "127.0.0.1:8471"); ok("abriu a cidade do amigo", await ate(func(): return j.ui.tela_cria != null or j.na_cidade, 60)); ok("recebeu os mods dela", j.cat.objetos.has("festa_junina:fogueira"))
	j.rede.enviar({"t": "criar", "nome": "Marcela", "ap": Interface.sortear(1), "tracos": ["criativo", "sociavel"]}); ok("entrou", await ate(func(): return j.na_cidade, 60)); ok("viu a amiga", await ate(func(): return j.gente.values().any(func(g): return g.nome == "Bia"), 10))
	ok("ouviu a amiga", await ate(func(): return j.ui.falas.get_children().any(func(l): return "oi" in l.text), 15)); var l: Dictionary = j.lotes[j.eu.casa]; var z: float = l.z + (14.0 if l.norte else 0.0); j.obra.abrir()
	for q in [["festa_junina:mastro", 1, 0], ["festa_junina:fogueira", 3, 0], ["festa_junina:barraca", 9, 0]]: j.rede.enviar({"t": "construir", "op": "comprar", "tipo": q[0], "x": l.x + q[1], "z": int(z), "rot": 0 if l.norte else 2, "cor": 0}); await get_tree().create_timer(0.4).timeout
	ok("montou móveis do mod", j.cidade.lotes[l.id].objetos.values().any(func(o): return o.tipo == "festa_junina:fogueira")); j.obra.fechar(); ver(l.x + 6, z + 1, 11, 0.6, 0.4 if l.norte else 2.8); await foto("y1", 8); var b: Dictionary = j.gente.values().filter(func(g): return g.nome == "Bia")[0]; ver(b.no.position.x, b.no.position.z, 7, 0.4); await get_tree().create_timer(1.0).timeout; await foto("y2", 4)

func lugares() -> void:
	await entrar()
	for q in [["garagem", 107, 14], ["teatro", 123, 14], ["radio", 107, 41], ["clinica", 35, 83], ["biblioteca", 51, 57], ["mercado", 107, 57], ["parque", 51, 82], ["cooperativa", 51, 40]]: ver(q[1], q[2], 13.5, 0.85, 0.4 if q[0] in ["garagem", "teatro", "biblioteca", "mercado"] else 2.75); await get_tree().create_timer(1.3).timeout; await foto("z_" + q[0], 3)

func estante() -> void:
	await entrar(); ver(51, 53, 6, 0.55, 0.35); await get_tree().create_timer(1.3).timeout; await foto("e1", 4)

## Abre uma cópia da cidade salva de verdade, com a ficha guardada no computador.
func salva() -> void:
	j._quer("abrir", false); ok("abriu a cidade salva", await ate(func(): return j.na_cidade, 60)); print("MEDE pessoa ", j.gente[j.voce].nome, " casa ", j.eu.casa, " dinheiro ", j.eu.dinheiro, " minuto ", j.minuto); await get_tree().create_timer(1.5).timeout; j._trocar_aparencia(); await foto("f1", 8); j._quer("aparencia", meu().ap.merged({"base": 1}, true)); ok("mudou a aparência", await ate(func(): return meu().ap.base == 1, 5)); await get_tree().create_timer(1.0).timeout; await foto("f2", 4)

func clique(p: Vector2) -> void:
	for liga in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = liga; e.position = p; e.global_position = p; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
func apertar(t: String) -> bool:
	for b in j.ui.raiz.find_children("*", "Button", true, false): if b.text.begins_with(t) and b.is_visible_in_tree() and not b.disabled: await clique(b.get_global_rect().get_center() * get_viewport().get_screen_transform().get_scale()); return true
	return false

## Abre a ficha de alguém novo na família e espera ela aparecer. O botão anda quando chega um retrato, então tenta de novo.
func nova_ficha() -> void:
	for k in 4:
		await apertar("+"); if await ate(func(): return j.ui.tela_cria != null, 3): return

## Só com o mouse e o teclado: abre a cidade, escolhe ações, compra carro e fecha.
func cliques() -> void:
	await get_tree().create_timer(1.0).timeout; ok("botão jogar", await apertar("Jogar na minha")); ok("entrou", await ate(func(): return j.na_cidade, 60)); await get_tree().create_timer(1.0).timeout; var l: Dictionary = j.lotes[j.eu.casa]; ver(l.x + 7, l.z + 8, 13, 1.0); await get_tree().create_timer(1.5).timeout
	var g: Dictionary = j.cidade.lotes[l.id].objetos.values().filter(func(o): return o.tipo == "geladeira")[0]; await clique(j.cam.unproject_position(g.no.position + Vector3(0, 1.2, 0)) * get_viewport().get_screen_transform().get_scale()); ok("menu da geladeira", j.ui.menu != null); await get_tree().create_timer(0.3).timeout; await foto("c1", 2); ok("escolheu lanche", await apertar("Fazer um lanche")); ok("foi para a fila", await ate(func(): return j.eu.fila.any(func(t): return "lanche" in t.nome), 5))
	ok("aba Carros", await apertar("Carros")); await get_tree().create_timer(0.3).timeout; ok("abriu a loja", await apertar("Ver carros")); await get_tree().create_timer(1.0).timeout; ok("comprou", await apertar("Comprar")); ok("carro na vaga", await ate(func(): return j.carros.values().any(func(c): return c.lote == j.eu.casa), 5))
	ok("aba Trabalho", await apertar("Trabalho")); await get_tree().create_timer(0.3).timeout; ok("entrou na carreira", await apertar("Entrar")); ok("tem emprego", await ate(func(): return j.eu.trab != null, 5)); var z: Dictionary = j.gente.values().filter(func(q): return q.npc)[0]; ver(z.no.position.x, z.no.position.z, 7, 0.8); await get_tree().create_timer(0.6).timeout; await clique(j.cam.unproject_position(z.no.position + Vector3(0, 1.0, 0)) * get_viewport().get_screen_transform().get_scale()); ok("menu de pessoa", j.ui.menu != null); await foto("c2", 2); j.ui.fechar()
	j._notification(NOTIFICATION_WM_CLOSE_REQUEST); await get_tree().create_timer(2.0).timeout

## A família: traz uma pessoa nova pela tela de criação, troca de controle e confere que quem ficou vive sozinho.
func familia() -> void:
	await entrar(); var parte: Node = j.parte("familia"); var primeira: int = j.voce; ok("um retrato", await ate(func(): return parte.retratos.size() == 1, 5)); await foto("g1", 20)
	ok("botão de trazer alguém", await apertar("+")); ok("abriu a criação", j.ui.tela_cria != null); await foto("g2", 20)
	(j.ui.tela_cria.find_children("*", "LineEdit", true, false)[0] as LineEdit).text = "Rubens"; for t in ["Criativo", "Puxa-assunto"]: await apertar(t)
	await apertar("Trazer para casa"); ok("chegou", await ate(func(): return parte.retratos.size() == 2, 8)); ok("fechou a criação", j.ui.tela_cria == null and j.previa == null); await get_tree().create_timer(1.0).timeout; await foto("g3", 20)
	var outra: int = parte.retratos.keys().filter(func(i): return i != primeira)[0]; await clique(parte.retratos[outra].get_global_rect().get_center() * get_viewport().get_screen_transform().get_scale()); ok("trocou com um clique", await ate(func(): return j.voce == outra, 5)); ok("nome no painel", j.ui.nome.text == "Rubens")
	var de: Vector3 = meu().position; j.rede.enviar({"t": "andar", "x": floori(de.x) + 3, "z": floori(de.z)}); ok("Rubens andou", await ate(func(): return meu().position.distance_to(de) > 2, 8)); await foto("g4", 10)
	ok("a outra vive sozinha", await ate(func(): return j.eu.sis.familia.gente.any(func(m): return int(m.id) == primeira and m.faz != ""), 25)); await foto("g5", 10)
	tecla(KEY_1, true); tecla(KEY_1, false); ok("voltou com a tecla 1", await ate(func(): return j.voce == primeira, 5))

## Precisa de testes/queda.py rodando: cai, volta sozinho, e depois entra de novo por um código, como em outro computador.
func conexao(q: String) -> void: var f := FileAccess.open(OS.get_environment("QUEDA"), FileAccess.WRITE); f.store_string(q); f.close()
func queda() -> void:
	conexao("boa"); j._quer("visitar", "127.0.0.1:8472"); ok("abriu a cidade", await ate(func(): return j.ui.tela_cria != null, 60)); await foto("q1", 5)
	j.rede.enviar({"t": "criar", "nome": "Marisol", "ap": Interface.sortear(0), "tracos": ["criativo", "sociavel"]}); ok("entrou", await ate(func(): return j.na_cidade, 60)); await get_tree().create_timer(1.0).timeout
	var eu_era: int = j.voce; var objetos: int = j.cidade.de_objeto.size(); var pessoas: int = j.gente.size(); j.giro = 1.2; j.seguir = false; j.foco.x += 4.0; var olhar: Vector3 = j.foco
	for q in ["cortada", "muda"]:
		conexao(q); ok(q + ": percebeu a queda", await ate(func(): return j.caido, 15)); await get_tree().create_timer(3.0).timeout; ok(q + ": continua na cidade", j.na_cidade and j.caido); await foto("q2_" + q, 3)
		conexao("boa"); var t := Time.get_ticks_msec(); ok(q + ": voltou sozinho", await ate(func(): return not j.caido, 25)); print("MEDE voltou em ms ", Time.get_ticks_msec() - t)
		ok(q + ": tudo no lugar", j.na_cidade and j.voce == eu_era and j.cidade.de_objeto.size() == objetos and j.gente.size() == pessoas and j.foco == olhar); await get_tree().create_timer(0.6).timeout
		var x: float = meu().position.x; j.rede.enviar({"t": "andar", "x": int(x) + 4, "z": 27}); ok(q + ": obedece depois de voltar", await ate(func(): return absf(meu().position.x - x) > 0.5, 15))
	await foto("q3", 3); j.ui.abrir_ajuda(); await get_tree().process_frame; ok("pediu o código", await apertar("Usar em outro")); ok("recebeu o código", await ate(func(): return j.eu.sis.get("mudanca") != null, 5)); await foto("q4", 4); var codigo: String = j.eu.sis.mudanca.codigo
	j._quer("voltar", null); await get_tree().create_timer(1.5).timeout; j._quer("visitar", "127.0.0.1:8472"); ok("computador novo pede para criar", await ate(func(): return j.ui.tela_cria != null, 60)); await get_tree().create_timer(0.3).timeout
	ok("botão já moro aqui", await apertar("Já moro")); await get_tree().process_frame; var e: LineEdit = j.ui.modal.find_children("*", "LineEdit", true, false)[0]; e.text = "aaaa-aaaa"; await apertar("Entrar"); ok("recusou código errado", await ate(func(): return "não vale" in j.parte("conexao").erro_codigo.text, 5)); await foto("q5", 4)
	e.text = codigo.to_lower(); await apertar("Entrar"); ok("entrou com o código", await ate(func(): return j.na_cidade, 60)); ok("é o mesmo personagem", j.voce == eu_era); await get_tree().create_timer(1.0).timeout; await foto("q6", 4)
func relevo() -> void:
	await entrar(); j.obra.abrir(); var l: Dictionary = j.lotes[j.eu.casa]; var L: Lote = j.cidade.lotes[l.id]; var x: int = l.x; var z: int = l.z; var gira := 0.5
	var ps := []; for i in 6: ps.append(["h", 1 + i, 1, 1, 0]); ps.append(["h", 1 + i, 7, 2 if i == 2 else 1, 0]); ps.append(["v", 1, 1 + i, 1, 0]); ps.append(["v", 7, 1 + i, 3 if i == 3 else 1, 0])
	j.rede.enviar({"t": "colar", "x": 0, "z": 0, "limpar": true, "planta": {"paredes": ps, "pisos": [], "objetos": [["ipe", 10, 12, 0, 0], ["arbusto", 9, 5, 0, 0]]}}); ok("quintal livre", await ate(func(): return L.objetos.size() == 2, 8)); j.obra.aba = "relevo"; j.obra.pintar()
	var usa := func(f: String, a: Vector2, b: Vector2) -> void: j.obra.ferramenta({"f": f, "dono": j.parte("relevo")}); j.obra.g = a + Vector2(x, z); j.obra.apertar(); j.obra.g = b + Vector2(x, z); j.obra.soltar(Vector2.ZERO); await get_tree().create_timer(0.35).timeout
	for i in 6: await usa.call("subir", Vector2(9.5, 11.5), Vector2(11.5, 13.5))
	for i in 5: await usa.call("descer", Vector2(3.5, 11.5), Vector2(4.5, 12.5))
	ok("morro", L.canto(x + 11, z + 13) == 1.5); ok("baixada", L.canto(x + 4, z + 12) == -1.25); ok("árvore subiu", L.objetos.values().any(func(o): return o.tipo == "ipe" and o.no.position.y > 1.2))
	ver(x + 7, z + 10, 17, 0.6, gira); await get_tree().process_frame; await get_tree().process_frame; var alvo := Vector3(x + 10.4, L.morro(x + 10.4, z + 11.7), z + 11.7); var c: Vector2 = j._chao(j.cam.unproject_position(alvo)); ok("acha o ponto no morro", c.distance_to(Vector2(alvo.x, alvo.z)) < 0.1)
	j.obra.ferramenta({"f": "subir", "dono": j.parte("relevo")}); j.obra.g = Vector2(x + 9.5, z + 10.5); j.obra.apertar(); j.obra.g = Vector2(x + 12.5, z + 13.5); await foto("v1", 12); j.obra.ini = Vector2.INF; j.obra.fechar()
	j.por_fora = true; ver(x + 7, z + 9, 17, 0.3, gira, 1.0); await foto("v2", 14); ver(x + 8, z + 11, 12, 0.25, gira + 1.4, 0.8); await foto("v3", 10); j.por_fora = false
	j.rede.enviar({"t": "andar", "x": x + 11, "z": z + 13}); ok("subiu o morro", await ate(func(): return meu().position.y > 1.1, 45)); await get_tree().create_timer(0.8).timeout; ver(x + 11, z + 13, 7, 0.35, gira, 2.0); await foto("v4", 8)
	j.rede.enviar({"t": "andar", "x": x + 4, "z": z + 12}); ok("desceu na baixada", await ate(func(): return meu().position.y < -0.9, 30)); await get_tree().create_timer(0.8).timeout; ver(x + 5, z + 12, 8, 0.6, gira, 0.0); await foto("v5", 8)
	var P := Planta.casa(L); ok("a planta leva o terreno", P.relevo.size() == L.relevo.size() and Planta.girar(Planta.girar(P)).relevo.map(str).size() == P.relevo.size())
	j.rede.enviar({"t": "colar", "x": 0, "z": 0, "limpar": true, "planta": {"paredes": P.paredes if l.norte else Planta.girar(Planta.girar(P)).paredes, "pisos": [], "objetos": []}}); ok("volta a ser plano", await ate(func(): return L.relevo.is_empty() and L.malha_relevo == null and not j.cidade.tem_relevo, 8)); await foto("v6", 8)

## Fotos de todas as idades lado a lado, paradas, andando, sentadas e deitadas.
func idades() -> void:
	await entrar(); var c: Vector3 = meu().position; var ns := []; var n := 0
	for q in [["bebe", 0], ["crianca", 0], ["crianca", 1], ["adolescente", 0], ["adolescente", 1], ["jovem", 0], ["adulto", 1], ["idoso", 0], ["idoso", 1]]:
		var m := Morador.new(); j.add_child(m); m.fase = q[0]; m.vestir({"base": q[1], "corpo": 1, "cabelo": n % 8, "roupa": n % 6, "acess": 0, "pele": "#b98058", "corcabelo": "#4a2b1b", "corroupa": "#3f7467", "corbaixo": "#5f638f"}); m.position = c + Vector3((n - 4) * 0.85, 0, 0); ns.append(m); n += 1; print("MEDE ", q, " escala ", m.escala)
	ver(c.x, c.z, 8.5, 0.1, 0.0, 0.9); await foto("i1", 30)
	for p in [["andar", "i2"], ["sentar", "i3"], ["deitar", "i4"], ["conversar", "i5"]]:
		for i in ns.size(): ns[i].posicao([0, c.x + (i - 4) * 0.85, 0.0 if p[0] in ["andar", "conversar"] else 0.5, c.z, 0.0, p[0], "", 0, 0, 0])
		for k in 40:
			for m in ns: m.passo(0.016, j.cidade.altura, false)
			await get_tree().process_frame
		await foto(p[1], 1)
	ver(c.x - 2.5, c.z, 3.4, 0.05, 0.0, 0.9); await foto("i6", 4); ver(c.x + 2.8, c.z, 2.6, 0.05, 0.0, 1.35); await foto("i7", 4)

## Traz um bebê, cuida dele, comemora aniversários e muda a velocidade do tempo.
func fases() -> void:
	await entrar(); var primeira: int = j.voce; ok("começa jovem", j.gente[primeira].fase == "jovem")
	await nova_ficha(); (j.ui.tela_cria.find_children("*", "LineEdit", true, false)[0] as LineEdit).text = "Bento"; await apertar("Bebê"); ok("prévia virou bebê", j.previa.fase == "bebe" and j.previa.escala < 0.7); await foto("f1", 20)
	for t in ["Criativo", "Puxa-assunto"]: await apertar(t)
	await apertar("Trazer para casa"); ok("bebê chegou", await ate(func(): return j.gente.values().any(func(g): return g.fase == "bebe"), 8)); await get_tree().create_timer(1.0).timeout; await foto("f2", 20)
	var bebe: Dictionary = j.gente.values().filter(func(g): return g.fase == "bebe")[0]; var itens := []; for p in j.partes: p.na_pessoa(bebe, itens)
	var nomes: Array = itens.map(func(i): return i.nome); ok("menu do bebê", "Dar comida" in nomes and "Comemorar aniversário" in nomes and not "Pedir desculpas" in nomes and not "Fofocar da vizinhança" in nomes); print("MEDE menu ", nomes)
	j.rede.enviar({"t": "acao", "tipo": "social", "acao": "ninar", "alvo": bebe.id}); ok("ninando", await ate(func(): return meu().pose == "conversar", 10)); await foto("f3", 10)
	await apertar("Idades"); await foto("f4", 10); await apertar("Lento"); ok("ritmo lento", await ate(func(): return j.eu.sis.idade.ritmo == "lento", 5))
	for f in ["crianca", "adolescente", "jovem"]:
		j.rede.enviar({"t": "aniversario", "id": bebe.id}); ok("virou " + f, await ate(func(): return bebe.fase == f and bebe.no.fase == f, 5)); await get_tree().create_timer(0.35).timeout; await foto("f5" + f, 2)

## Animações: ninguém desliza nem teleporta ao sentar, os pés tocam o chão e a mão alcança a panela.
func animar() -> void:
	await entrar(); var m := meu()
	await get_tree().create_timer(1.5).timeout; ok("animador ligado", m.vida.active); await ate(func(): return m.vida.gesto == "" and m.vida.andando < 0.05, 20); await get_tree().create_timer(0.8).timeout; var h: float = minf(m.vida.onde.foot_l.y, m.vida.onde.foot_r.y) - m.vida.chao; ok("pés no chão", absf(h - m.vida.tornozelo) < 0.02); print("MEDE tornozelo ", h, " de ", m.vida.tornozelo, " gesto ", m.vida.gesto)
	acao("cadeira", "sentar"); var salto := 0.0; var antes := m.position; var senta := false; var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 40000 and not (m.pose == "sentar" and m.etapa == "" and senta):
		await get_tree().process_frame; senta = senta or m.etapa == "senta"; salto = maxf(salto, m.position.distance_to(antes) / maxf(get_process_delta_time(), 0.008)); antes = m.position
	ok("sentou com transição", senta and m.atual == "Sitting_Idle" or m.atual == "Sitting_Enter"); ok("sem teleporte ao sentar", salto < 8.0); print("MEDE maior velocidade ", salto); ver(m.position.x, m.position.z, 5.0, 0.4, m.rotation.y + 0.7, 0.8); await foto("n1", 20)
	j.rede.enviar({"t": "cancelar", "id": j.eu.fila[0].id if j.eu.fila else 0}); ok("levantou", await ate(func(): return m.pose != "sentar" and m.etapa == "", 6))
	acao("fogao", "cozinhar"); ok("cozinhando", await ate(func(): return m.vida.gesto == "cozinha", 40)); await get_tree().create_timer(2.0).timeout
	var mao: Vector3 = m.vida.onde.hand_r; var d: float = mao.distance_to(m.objetos_mao.panela.global_position); ok("mão na panela", d < 0.32); print("MEDE mão a ", d); ver(m.position.x, m.position.z, 4.5, 0.5, m.rotation.y + 1.9, 0.9); await foto("n2", 20)

## Dois jogadores na mesma cidade, cada um com o seu jogo: testes/dois.sh abre os dois. Um puxa conversa e os dois conferem o que veem.
func dois() -> void:
	var eu_sou := OS.get_environment("NOME"); var puxa := eu_sou == "Marisol"; if puxa: j._quer("abrir", false)
	else: j._quer("visitar", "127.0.0.1:" + OS.get_environment("CIDADE"))
	await ate(func(): return j.ui.tela_cria != null or j.na_cidade, 60)
	j.rede.enviar({"t": "criar", "nome": eu_sou, "ap": Interface.sortear(0 if puxa else 1), "tracos": ["criativo", "sociavel"] if puxa else ["sossegado", "guloso"]}); ok(eu_sou + " entrou", await ate(func(): return j.na_cidade, 60))
	var par := "Rubens" if puxa else "Marisol"; ok("viu " + par, await ate(func(): return j.gente.values().any(func(g): return g.nome == par), 90)); var b: Morador = j.gente.values().filter(func(g): return g.nome == par)[0].no; var a := meu()
	ok("sabe os traços de " + par, b.tracos == (["sossegado", "guloso"] if puxa else ["criativo", "sociavel"])); await get_tree().create_timer(2.0).timeout
	if puxa: j.rede.enviar({"t": "acao", "tipo": "social", "acao": "conversar", "alvo": j.gente.values().filter(func(g): return g.nome == par)[0].id})
	var salto := 0.0; var pa := a.position; var pb := b.position; var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 75000 and not (a.pose == "conversar" and b.pose == "conversar"):
		await get_tree().process_frame; var dt := maxf(get_process_delta_time(), 0.016); salto = maxf(salto, maxf(a.position.distance_to(pa), b.position.distance_to(pb)) / dt); pa = a.position; pb = b.position
	ok("os dois conversando", a.pose == "conversar" and b.pose == "conversar"); ok("ninguém teleporta", salto < 8.0); print("MEDE maior velocidade ", salto)
	ver((a.position.x + b.position.x) / 2, (a.position.z + b.position.z) / 2, 5.0, 0.35, a.rotation.y + PI / 2, 0.9); var vi := {}; t = Time.get_ticks_msec(); var n := 0
	while Time.get_ticks_msec() - t < 9000:
		await get_tree().process_frame; if a.vida.gesto: vi["eu:" + a.vida.gesto] = true
		if b.vida.gesto: vi["par:" + b.vida.gesto] = true
		if Time.get_ticks_msec() - t > 1500 * (n + 1) and n < 3: n += 1; if DisplayServer.get_name() != "headless": await foto("d%d" % n, 1)
	print("MEDE distância ", a.position.distance_to(b.position), " gestos ", vi.keys()); ok("os dois fazem gestos", vi.keys().any(func(k): return k.begins_with("eu:")) and vi.keys().any(func(k): return k.begins_with("par:")))
	ok("de frente um para o outro", (a.global_basis.z).dot((b.position - a.position).normalized()) > 0.8 and (b.global_basis.z).dot((a.position - b.position).normalized()) > 0.8)
	if puxa: await ate(func(): return not j.gente.values().any(func(g): return g.nome == par), 60)      # a cidade é dela: só fecha depois que o outro sai

## Traz parentes, vê a árvore, namora, casa e se separa.
func lacos() -> void:
	await entrar(); var primeira: int = j.voce; var p: Node = j.parte("lacos")
	for q in [["Dona Cida", "Idoso", "Pai ou mãe"], ["Tina", "Criança", "Filho ou filha"], ["Davi", "Adulto", ""]]:
		await nova_ficha(); (j.ui.tela_cria.find_children("*", "LineEdit", true, false)[0] as LineEdit).text = q[0]; await apertar(q[1]); if q[2]: await apertar(q[2])
		if q[0] == "Tina": ok("criança não pode ser marido nem mãe", not "par" in p.possiveis("crianca") and not "pai" in p.possiveis("crianca")); await foto("l1", 20)
		for t in ["Criativo", "Puxa-assunto"]: await apertar(t)
		await apertar("Trazer para casa"); ok("chegou " + q[0], await ate(func(): return j.gente.values().any(func(g): return g.nome == q[0]), 8)); await get_tree().create_timer(0.6).timeout
	var ache := func(n: String) -> Dictionary: return j.gente.values().filter(func(g): return g.nome == n)[0]
	var tina: Dictionary = ache.call("Tina"); var davi: Dictionary = ache.call("Davi"); var cida: Dictionary = ache.call("Dona Cida")
	ok("parentesco certo", await ate(func(): return p.laco(tina.id).begins_with("filh") and p.laco(cida.id) in ["mãe", "pai"] and p.laco(davi.id) == "", 5))
	var menu := func(g: Dictionary) -> Array:
		var l := []; for x in j.partes: x.na_pessoa(g, l)
		return l.filter(func(i): return not i.get("nao", "")).map(func(i): return i.nome)
	ok("sem romance com criança nem com parente", not "Paquerar" in menu.call(tina) and not "Paquerar" in menu.call(cida) and "Paquerar" in menu.call(davi)); ok("beijo ainda não", not "Beijar" in menu.call(davi))
	var faz := func(a: String, g: Dictionary, cond: Callable) -> bool:
		for n in 14:
			if cond.call(): return true
			if j.eu.fila.is_empty(): j.rede.enviar({"t": "acao", "tipo": "social", "acao": a, "alvo": g.id})
			await ate(func(): return not j.eu.fila.is_empty(), 1.0); await ate(func(): return j.eu.fila.is_empty() or cond.call(), 14.0)
		return cond.call()
	ok("paquera rende romance", await faz.call("paquerar", davi, func(): return j.eu.sis.lacos.amor.get(str(davi.id), 0) > 5)); await apertar("Laços"); await foto("l2", 10); p.abrir_arvore(); await foto("l3", 25); j.ui.fechar_janela()
	j.rede.enviar({"t": "parentesco", "id": davi.id, "parente": "par"}); ok("casados", await ate(func(): return p.laco(davi.id) in ["marido", "esposa"], 5)); await get_tree().create_timer(0.5).timeout; p.abrir_arvore(); await foto("l4", 25); j.ui.fechar_janela(); j.rede.enviar({"t": "controlar", "id": tina.id}); ok("a filha vê a avó", await ate(func(): return j.voce == tina.id and p.laco(cida.id) in ["avó", "avô"] and p.laco(davi.id) in ["madrasta", "padrasto"], 5)); await foto("l5", 10)

## Tela inicial e criação de personagem: fotografa e mede.
func inicio() -> void:
	var t0 := Time.get_ticks_msec(); var c := CenaInicial.new().montar(); print("MEDE montar cena ms ", Time.get_ticks_msec() - t0); c.free()
	for q in 3:
		j.qualidade = q; j._qualidade(); await get_tree().create_timer(0.8).timeout; var n := Engine.get_frames_drawn(); var t := Time.get_ticks_msec(); await get_tree().create_timer(3.0).timeout
		print("MEDE inicio qualidade ", q, " qps ", snappedf((Engine.get_frames_drawn() - n) * 1000.0 / (Time.get_ticks_msec() - t), 0.1), " tri ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " desenhos ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		await foto("inicio%d" % q, 3)
	j._quer("abrir", false); ok("abriu a cidade", await ate(func(): return j.ui.tela_cria != null or j.na_cidade, 30))
	if not j.na_cidade:
		var bt: Array = j.ui.tela_cria.find_children("*", "Button", true, false).filter(func(b): return b.text == "Outro rosto"); var jeito := func() -> Array: var r: MeshInstance3D = j.previa.malhas.rosto; return Rosto.FEICOES.map(func(f): return r.get_blend_shape_value(r.find_blend_shape_by_name(f)))
		var era: Array = jeito.call(); if bt: bt[0].pressed.emit()
		await get_tree().create_timer(0.3).timeout; ok("Outro rosto muda as feições", bt.size() == 1 and jeito.call() != era)
		await foto("criacao", 6); j._voltar(""); ok("voltou da criação sem deixar ninguém parado", j.previa == null and j.cenario.turma.all(func(n): return n.visible)); await foto("volta", 4)
		j._quer("abrir", false); await ate(func(): return j.ui.tela_cria != null, 30); j.rede.enviar({"t": "criar", "nome": "Jurema Teste", "ap": {"base": 0, "corpo": 0, "cabelo": 7, "roupa": 2, "acess": 1, "pele": "#b98058", "corcabelo": "#4a2b1b", "corroupa": "#3f7467", "corbaixo": "#5f638f"}, "tracos": ["criativo", "sociavel"]})
	ok("entrou na cidade", await ate(func(): return j.na_cidade, 30)); ok("a cena inicial saiu", j.cenario == null); await foto("cidade", 6)
	j._voltar(""); await get_tree().create_timer(1.0).timeout; ok("a cena inicial voltou", j.cenario != null and not j.na_cidade)

## Rostos de perto: todos os tons de pele, cabelos e idades, sérios e sorrindo, em duas luzes.
func rostos() -> void:
	j.ui.visible = false; j.qualidade = 2; j._qualidade(); j.cenario.turma.map(func(n): n.visible = false); j.cenario.set_process(false); j.cenario.bola.visible = false
	var peles := ["#f0cdb0", "#e0ab82", "#b98058", "#8d5a3b", "#6b4028", "#44291d"]; var fios := ["#1f1917", "#4a2b1b", "#8a5a30", "#d0a050", "#a03c22", "#2e1a12"]; var fila := []
	for k in 16:
		var i := k % 8; var ap := {"rosto": k * 631 + 5, "base": (k + k / 8) % 2, "corpo": k % 3, "cabelo": i, "roupa": [0, 2, 3, 5][k % 4], "acess": [0, 0, 1, 3][k % 4] if k < 8 else 0, "pele": peles[k % 6], "corcabelo": fios[(k * 5 + 1) % 6], "corroupa": ["#d8a23f", "#3f7467", "#b9603f", "#66688f"][k % 4], "corbaixo": "#39424f", "fase": ["jovem", "jovem", "adulto", "jovem", "idoso", "jovem", "jovem", "adolescente"][i] if k < 8 else "jovem"}
		var m := Morador.new(); j.cenario.add_child(m); m.vestir(ap); m.position = Vector3(-1.05 + i * 0.4, 0.13, 2.3 if k < 8 else 40.0); m.rotation.y = 0.15 - i * 0.05; m.tocar("Idle", 0); m.anim.seek(k * 0.3, true); m.anim.pause(); fila.append(m)
		m.position.y += 1.62 - (m.position.y + m.esq.get_bone_global_pose(m.esq.find_bone("Head")).origin.y)
	for q in [["dia", 11.0], ["tarde", 17.0]]:
		for g in 2:
			for k in 16: fila[k].position.z = 2.3 if k / 8 == g else 40.0
			for riso in 2:
				for m in fila: for p in ["rosto", "olhos", "cilios", "sobrancelha", "dentes"]: var i: MeshInstance3D = m.malhas[p]; var b := i.find_blend_shape_by_name("sorrir"); if b >= 0: i.set_blend_shape_value(b, riso)
				if riso and q[0] == "tarde": continue
				j.minuto = q[1] * 60; j.foco = Vector3(0.35, 1.6, 2.3); j.giro = 0.0; j.incl = 0.02; j.dist = 2.1; await get_tree().create_timer(0.5).timeout; await foto("ro_%s%d%s" % [q[0], g, "s" if riso else ""], 4)
	for k in 16:
		var f: String = ["crianca", "bebe", "crianca", "adolescente", "adolescente", "idoso", "idoso", "adulto"][k % 8]; var m: Morador = fila[k]; m.position.z = 2.3 if k < 8 else 40.0
		if k < 8: m.vestir(m.ap.merged({"fase": f, "cabelo": [0, 6, 1, 7, 2, 3, 0, 4][k], "base": k % 2}, true)); m.position.y = 1.62 - m.esq.get_bone_global_rest(m.esq.find_bone("Head")).origin.y; m.tocar("Idle", 0); m.anim.pause()
	j.minuto = 660; await get_tree().create_timer(0.6).timeout; await foto("ro_idades", 4)
	for m in fila: for p in ["rosto", "olhos", "cilios", "sobrancelha", "dentes"]: var i: MeshInstance3D = m.malhas[p]; var b := i.find_blend_shape_by_name("piscar"); if b >= 0: i.set_blend_shape_value(b, 1.0)
	await foto("ro_pisca", 4)
	for g in 2:                                    # só as feições mudam
		for k in 16:
			var m: Morador = fila[k]; m.position.z = 2.3 if k < 8 else 40.0
			if k < 8: m.vestir({"base": g, "corpo": 1, "cabelo": [4, 0][g], "roupa": 0, "acess": 0, "pele": "#b98058", "corcabelo": "#2e1a12", "corroupa": "#3f7467", "corbaixo": "#39424f", "fase": "jovem", "rosto": 100 + k * 77}); m.position.y = 1.62 - m.esq.get_bone_global_rest(m.esq.find_bone("Head")).origin.y; m.tocar("Idle", 0); m.anim.seek(0.1, true); m.anim.pause()
		await get_tree().create_timer(0.4).timeout; await foto("ro_feicoes%d" % g, 4)

## A barriga da gravidez, a adoção, o nome do bebê e o rosto que os filhos puxam. A gravidez inteira está em testes/test_filhos.py.
func filhos() -> void:
	await entrar(); var p: Node = j.parte("filhos"); await nova_ficha(); (j.ui.tela_cria.find_children("*", "LineEdit", true, false)[0] as LineEdit).text = "Davi"
	for t in ["Adulto", "Marido", "Criativo", "Puxa-assunto"]: await apertar(t)
	await apertar("Trazer para casa"); ok("chegou o par", await ate(func(): return j.eu.sis.lacos.par != null, 8)); await get_tree().create_timer(0.6).timeout
	var eu_: Morador = meu(); var v0: float = eu_.malhas.cima_2.mesh.get_aabb().size.z
	p._barrigas({str(j.voce): 3})
	ok("a barriga cresce", eu_.malhas.cima_2.mesh.get_aabb().size.z > v0 + 0.03); p._barrigas({str(j.voce): 0}); ok("e volta", absf(eu_.malhas.cima_2.mesh.get_aabb().size.z - v0) < 0.001)
	await apertar("Laços"); await apertar("Adotar"); ok("abriu a adoção", await ate(func(): return j.ui.modal != null, 15)); await foto("b4", 25); (j.ui.modal.find_children("*", "Button", true, false).filter(func(b): return b.text == "Adotar")[0] as Button).pressed.emit(); ok("nome do bebê adotado", await ate(func(): return j.gente.values().any(func(g): return g.fase == "bebe") and j.ui.modal != null, 6))
	(j.ui.modal.find_children("*", "LineEdit", true, false)[0] as LineEdit).text = "Zezé"; await foto("b5", 25); await apertar("Escolher"); ok("ganhou o nome", await ate(func(): return j.gente.values().any(func(g): return g.nome == "Zezé") and j.parte("familia").faixa.find_children("*", "Label", true, false).any(func(l): return l.text == "Zezé"), 5)); await get_tree().create_timer(0.5).timeout; await foto("b6", 6)
	var bebe: Dictionary = j.gente.values().filter(func(g): return g.nome == "Zezé")[0]; ok("é filho dos dois", await ate(func(): return j.parte("lacos").laco(bebe.id).begins_with("filh"), 5))
	var pai: Morador = j.gente.values().filter(func(g): return g.nome == "Davi")[0].no; var c: Vector3 = eu_.position; var x := 0
	for q in [[eu_.ap, "adulto"], [{"genes": 1}, "crianca"], [{"genes": 1}, "jovem"], [pai.ap, "adulto"]]:
		var a: Dictionary = q[0]; if a.has("genes") and a.genes is int: a = pai.ap.duplicate(); a.erase("fase"); a.genes = range(11).map(func(k): return int(eu_.ap.get("rosto", "Marisol".hash() % 10000)) if k % 2 else int(pai.ap.rosto)); a.pele = "#" + Color(eu_.ap.pele).lerp(Color(pai.ap.pele), 0.5).to_html(false); a.corcabelo = eu_.ap.corcabelo; a.base = 0
		var m := Morador.new(); j.add_child(m); m.fase = q[1]; m.nome = "Marisol"; m.vestir(a.merged({"cabelo": 3, "roupa": 0, "acess": 0}, true)); m.position = c + Vector3((x - 1.5) * 0.6, 0, 3); x += 1
	ver(c.x, c.z + 3, 2.2, 0.02, 0.0, 1.35); await foto("b7", 10)
	for r in 6:                                          # a barriga em cada roupa, de lado
		for s in 4: var m := Morador.new(); j.add_child(m); m.nome = "Marisol"; m.barriga = s; m.vestir(eu_.ap.merged({"roupa": r, "acess": 0, "corpo": r % 3}, true)); m.position = c + Vector3((s - 1.5) * 0.62 + (r % 3 - 1) * 2.7, 30, 6.0 + (0.0 if r < 3 else 20.0)); m.rotation.y = 1.25
	for q in 2: j.ui.hud.visible = false; ver(c.x, c.z + 6 + q * 20, 6.6, 0.03, 0.0, 30.95); await foto("b%d" % (8 + q), 8)

## A gravidez inteira pelo jogo: pede no menu da pessoa, vê a barriga crescer, o parto e o nome. testes/rapido encurta a espera.
func gravidez() -> void:
	await entrar(); var p: Node = j.parte("filhos"); await nova_ficha(); (j.ui.tela_cria.find_children("*", "LineEdit", true, false)[0] as LineEdit).text = "Davi"
	for t in ["Adulto", "Marido", "Criativo", "Puxa-assunto"]: await apertar(t)
	await apertar("Trazer para casa"); ok("chegou o par", await ate(func(): return j.eu.sis.lacos.par != null, 8)); await get_tree().create_timer(0.8).timeout; await apertar("Laços")
	var davi: Dictionary = j.gente.values().filter(func(g): return g.nome == "Davi")[0]; var pediu := false
	for k in 5:                                          # o par anda: mira de novo se o clique errar
		ver(davi.no.position.x, davi.no.position.z, 6, 0.5, 0.45, 1.0); await get_tree().create_timer(0.5).timeout
		await clique(j.cam.unproject_position(davi.no.position + Vector3(0, 1.1, 0)) * get_viewport().get_screen_transform().get_scale()); await get_tree().create_timer(0.3).timeout; if j.ui.menu: await foto("v1", 2)
		pediu = await apertar("Ter um bebê"); if pediu: break
		j.ui.fechar()
	ok("pediu pelo menu", pediu); ok("bebê a caminho", await ate(func(): return not p.meus().espera.is_empty(), 30)); await foto("v2", 10)
	var eu_: Morador = meu(); var tamanhos := []; var fim := Time.get_ticks_msec() + 60000
	while p.meus().filhos.is_empty() and Time.get_ticks_msec() < fim:
		if eu_.barriga > 0 and not eu_.barriga in tamanhos: tamanhos.append(eu_.barriga); ver(eu_.position.x, eu_.position.z, 3.4, 0.05, eu_.rotation.y + 1.2, 1.0); await foto("v%d" % (2 + eu_.barriga), 6)
		await get_tree().process_frame
	ok("a barriga cresceu em três vezes", tamanhos == [1, 2, 3]); ok("nasceu", not p.meus().filhos.is_empty()); ok("abriu a escolha do nome", await ate(func(): return j.ui.modal != null, 15)); ok("diz de quem puxou", j.ui.modal.find_children("*", "Label", true, false).any(func(l): return l.text == "Cor do cabelo")); ok("nasceu ao lado", j.gente.values().filter(func(g): return g.fase == "bebe")[0].no.position.distance_to(eu_.position) > 0.6); ok("a barriga voltou", await ate(func(): return eu_.barriga == 0, 3)); await foto("v6", 25)
	(j.ui.modal.find_children("*", "LineEdit", true, false)[0] as LineEdit).text = "Zezé"; await apertar("Escolher"); ok("ganhou o nome", await ate(func(): return j.gente.values().any(func(g): return g.nome == "Zezé"), 5)); j.ui.fechar_janela()
	var bebe: Dictionary = j.gente.values().filter(func(g): return g.nome == "Zezé")[0]; ok("é filho dos dois", bebe.fase == "bebe" and await ate(func(): return j.parte("lacos").laco(bebe.id).begins_with("filh"), 5))
	await apertar("Puxou a quem?"); ok("mostra a herança", await ate(func(): return j.ui.modal != null, 5)); await foto("v7", 15); j.ui.fechar_janela(); ver(bebe.no.position.x, bebe.no.position.z, 4.0, 0.3, 0.45, 0.6); await foto("v8", 10)

## O dia a dia dos vizinhos: de manhã, cuidam da frente de casa; no começo da noite, fazem uma roda.
func vizinhos() -> void:
	await entrar(); j.ui.visible = false; var manha: bool = j.minuto / 60 < 12; var vivos := func() -> Array: return j.gente.values().filter(func(g): return g.npc and g.no.icone in (["🧹", "💧", "☕"] if manha else ["💬", "🎵"]) and g.no.pose != "andar")
	var grupo := func() -> Array:
		var r := []; for a in vivos.call(): var p: Array = j.gente.values().filter(func(g): return g.npc and g.no.pose != "andar" and g.no.position.distance_to(a.no.position) < 3.2); if p.size() > r.size(): r = p
		return r
	ok("vizinhos na rotina", await ate(func(): return vivos.call().size() >= 2 if manha else grupo.call().size() >= 3, 80)); var n := 0
	for g in (vivos.call() if manha else [grupo.call()[0]] if grupo.call() else []):
		var c: Vector3 = g.no.position; if not manha: c = grupo.call().reduce(func(s, x): return s + x.no.position, Vector3.ZERO) / grupo.call().size()
		print("VIZINHO ", g.nome, " ", g.no.pose, " ", g.no.icone, " ", c); ver(c.x, c.z, 6.0, 0.3, 0.5, 1.0); await get_tree().create_timer(1.5).timeout; await foto("viz_%s%d" % ["m" if manha else "n", n], 4); n += 1; if n == 3: break
