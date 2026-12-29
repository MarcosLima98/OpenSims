extends Node3D
## O jogo: liga a cidade do servidor às telas, à câmera, aos moradores, aos carros e aos sons.
var ui := Interface.new(); var rede = Rede.new(); var cidade: Cidade; var obra = Obra.new(); var direcao = Direcao.new(); var cam = Camera3D.new(); var sol = DirectionalLight3D.new(); var lua = DirectionalLight3D.new(); var amb = WorldEnvironment.new(); var ceu = ShaderMaterial.new()
var cat := {}; var eu = {}; var gente = {}; var carros = {}; var lotes = {}; var voce = 0; var minuto = 600.0; var lugar = "local"; var previa: Morador; var na_cidade = false; var saindo = false; var proc = 0; var saida_visita: Dictionary = {}
var foco := Vector3(51, 1, 24); var giro = 0.5; var incl = 0.62; var dist = 18.0; var seguir = true; var por_fora = false; var cam_livre = 0.0; var arrasto = Vector2.ZERO; var girando = false; var clicou = Vector2.INF
var dirigindo := false; var mandado = 0.0; var enviou = false; var qualidade = 1; var som_ligado = true; var tocadores = {}; var pisada = 0.0; var aro = MeshInstance3D.new(); var raiz_py = ""; var ajuste = ConfigFile.new(); var reapresentar = false
var partes: Array[Parte] = []; var ficha := ""; var vez := ""; var caido := false
const PORTA := 8420; const PORTA_VISITA := 8421

func _ready() -> void:
	if no_pacote: OS.set_environment("OPENSIM_PACOTE", "1")
	raiz_py = _raiz(); _preparar_python(); ajuste.load("user://ajustes.cfg"); qualidade = ajuste.get_value("video", "qualidade", 1); som_ligado = ajuste.get_value("som", "ligado", true)
	add_child(cam); cam.fov = 38; cam.near = 0.12; cam.far = 700; _luz(); _sons(); add_child(rede); partes = Parte.todas(); for p in partes: p.jogo = self; p.ui = ui; add_child(p)
	ui.partes = partes; add_child(ui); obra.jogo = self; obra.ui = ui; add_child(obra); _aro(); _qualidade()
	rede.chegou.connect(_chegou); rede.catalogo.connect(_catalogo); rede.caiu.connect(_caiu); rede.oscilou.connect(_oscilou); ui.quer.connect(_quer); ui.escolheu.connect(func(a): if a.has("faz"): a.faz.call(); som("clique"))
	get_tree().auto_accept_quit = false; _cena_inicial(); ui.inicio()
	if OS.has_environment("ROTEIRO"): add_child((load("res://scripts/roteiro.gd") as GDScript).new())

func _notification(q: int) -> void: if q == NOTIFICATION_WM_CLOSE_REQUEST: rede.fechar(); _parar_servidor(); get_tree().quit()

# ---------- luz e qualidade ----------
func _luz() -> void:
	var e = Environment.new(); var s = Sky.new(); ceu.shader = load("res://sombras/ceu.gdshader"); ceu.set_shader_parameter("ruido", Verde.ruido()); s.sky_material = ceu; s.radiance_size = Sky.RADIANCE_SIZE_128; s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	e.background_mode = Environment.BG_SKY; e.sky = s; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_sky_contribution = 0.55; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.15; e.ssao_radius = 1.2; e.ssao_intensity = 2.2; e.glow_intensity = 0.35; e.glow_bloom = 0.04; e.fog_enabled = true; e.fog_density = 0.0005; e.fog_sky_affect = 0.0; e.adjustment_enabled = true; e.adjustment_saturation = 1.12; e.adjustment_contrast = 1.06; amb.environment = e; add_child(amb)
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sol.directional_shadow_split_1 = 0.28; sol.light_angular_distance = 0.6; sol.shadow_blur = 1.2; add_child(sol); lua.light_color = Color("9fb6e0"); lua.rotation_degrees = Vector3(-52, -35, 0); lua.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(lua)

func _qualidade() -> void:
	var vp = get_viewport(); var e = amb.environment; vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR; vp.scaling_3d_scale = [0.67, 0.85, 1.0][qualidade]; vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][qualidade]; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	e.ssao_enabled = qualidade > 0; e.ssil_enabled = qualidade > 1; e.glow_enabled = qualidade > 0; sol.directional_shadow_max_distance = [34.0, 55.0, 80.0][qualidade]; RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW if qualidade < 2 else RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, 0.5, 2, 50, 300); ui.quer_qualidade = ["leve", "média", "alta"][qualidade]

func _hora() -> void:
	var h = fposmod(minuto / 60.0, 24.0); var alt = sin((h - 6) / 12 * PI); var dia = smoothstep(-0.1, 0.25, alt); var baixo = 1 - smoothstep(0.08, 0.55, alt); var e = amb.environment
	sol.rotation = Vector3(-lerpf(0.16, 1.05, clampf(alt, 0, 1)), PI * 0.21 + (h - 12) / 12 * -PI * 0.62, 0); sol.light_color = Color("fff0d8").lerp(Color("ffb070"), baixo); sol.light_energy = 1.95 * smoothstep(-0.02, 0.22, alt); sol.visible = alt > -0.02; sol.shadow_enabled = sol.visible; lua.visible = alt < 0.02; lua.shadow_enabled = lua.visible and qualidade > 0; lua.light_energy = 0.85 * smoothstep(0.02, -0.2, alt)
	e.ambient_light_color = Color("7f92c4").lerp(Color("e8dcc8"), dia); e.ambient_light_energy = lerpf(0.95, 0.85, dia); e.fog_light_color = Color("1b2438").lerp(Color("e3dcc6").lerp(Color("e8b48c"), baixo * 0.6), dia)
	ceu.set_shader_parameter("noite", 1 - dia); ceu.set_shader_parameter("zenite", Color("0a1226").lerp(Color("2a62a8"), dia)); ceu.set_shader_parameter("meio", Color("16203c").lerp(Color("80b3d6").lerp(Color("b89aa8"), baixo * 0.6), dia)); ceu.set_shader_parameter("horizonte", Color("2a3352").lerp(Color("eddec0").lerp(Color("f2a878"), baixo * 0.7), dia)); ceu.set_shader_parameter("chao", Color("10141c").lerp(Color("6b6b4c"), dia))
	if cidade: cidade.noite = 1 - dia
	for m in Materiais.noturnos: m.emission_energy_multiplier = 2.6 * (1 - dia) * m.get_meta("forca", 1.0)

# ---------- sons ----------
func _sons() -> void:
	for n in ["clique", "por", "nao", "festa", "aviso", "buzina", "batida", "motor", "passo0", "passo1", "passo2", "dia", "noite", "musica"]:
		var a = AudioStreamPlayer.new(); var s: AudioStreamWAV = load("res://arte/sons/%s.wav" % n)
		if n in ["motor", "dia", "noite", "musica"]: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = s.data.size() / 2; a.volume_db = -80
		a.stream = s; add_child(a); tocadores[n] = a
	for n in ["dia", "noite", "musica"]: tocadores[n].play()
	tocadores.passo0.volume_db = -14; tocadores.passo1.volume_db = -14; tocadores.passo2.volume_db = -14
func som(n: String) -> void: if som_ligado: tocadores[n].play()
func _misturar(dt: float) -> void:
	var n: float = cidade.noite if cidade else 0.0; var vai = func(q: String, v: float): tocadores[q].volume_db = lerpf(tocadores[q].volume_db, linear_to_db(maxf(v if som_ligado else 0.0, 0.0001)), minf(1, dt * 3))
	vai.call("dia", 0.5 * (1 - n) if na_cidade else 0.0); vai.call("noite", 0.45 * n if na_cidade else 0.0); vai.call("musica", 0.22 if na_cidade else 0.4); var c = meu_carro(); var v = absf(c.vel) if c else 0.0
	if c and not tocadores.motor.playing: tocadores.motor.play()
	elif not c and tocadores.motor.playing and tocadores.motor.volume_db < -50: tocadores.motor.stop()
	vai.call("motor", 0.3 + v * 0.03 if c else 0.0); tocadores.motor.pitch_scale = 0.75 + v * 0.13

# ---------- servidor ----------
var no_windows := OS.get_name() == "Windows"; var no_pacote := OS.has_feature("template"); var programa_py := "/usr/bin/env"; var inicio_py := PackedStringArray(); var aviso_parar := ""

## No pacote pronto, o servidor fica em recursos (Linux) ou ao lado do programa (Windows). No projeto, ao lado da pasta jogo.
func _raiz() -> String:
	var aqui := OS.get_executable_path().get_base_dir()
	for p in [aqui.path_join("recursos"), aqui]: if DirAccess.dir_exists_absolute(p.path_join("servidor")): return p
	return ProjectSettings.globalize_path("res://").path_join("..").simplify_path()

## No pacote de Linux, o Python vem junto, em recursos/python, e a pasta do jogo pode ser só de leitura.
## No Linux, o env entra na pasta do projeto e chama o python3. No Windows não há env: o Python é procurado, e a pasta vai por PYTHONPATH.
func _preparar_python() -> void:
	if no_pacote and not no_windows: programa_py = "/usr/bin/env"; inicio_py = PackedStringArray(["-C", raiz_py, raiz_py.path_join("python/bin/python3"), "-E", "-B"]); _achar_certificados(); return
	if not no_windows: inicio_py = PackedStringArray(["-C", raiz_py, "python3"]); return
	programa_py = _achar_python(); OS.set_environment("PYTHONPATH", raiz_py); OS.set_environment("PYTHONUTF8", "1")

## O Python do pacote só procura os certificados onde o Debian e o Arch guardam. Sem eles, não dá para visitar uma cidade com HTTPS.
func _achar_certificados() -> void:
	if OS.has_environment("SSL_CERT_FILE"): return
	for c in ["/etc/ssl/certs/ca-certificates.crt", "/etc/pki/tls/certs/ca-bundle.crt", "/etc/ssl/ca-bundle.pem", "/etc/ssl/cert.pem"]:
		if FileAccess.file_exists(c): OS.set_environment("SSL_CERT_FILE", c); return

func _achar_python() -> String:
	if OS.has_environment("OPENSIM_PYTHON"): return OS.get_environment("OPENSIM_PYTHON")
	var junto := raiz_py.path_join("python/python.exe"); if FileAccess.file_exists(junto): return junto
	var melhor := ""; var versao := 10
	for base: String in [OS.get_environment("LOCALAPPDATA").path_join("Programs/Python"), OS.get_environment("ProgramFiles")]:
		for d in DirAccess.get_directories_at(base):
			var v := d.trim_prefix("Python3").get_slice("-", 0).to_int() if d.begins_with("Python3") else 0; var exe := base.path_join(d).path_join("python.exe")
			if v > versao and FileAccess.file_exists(exe): melhor = exe; versao = v
	return melhor if melhor else "python.exe"

func _python(args: PackedStringArray) -> int: return OS.create_process(programa_py, inicio_py + args)
func _saida(args: PackedStringArray) -> Array: var o = []; var c = OS.execute(programa_py, inicio_py + args, o, true); return [c, str(o[0]).strip_edges() if o else ""]
func _mundo() -> String: return OS.get_environment("OPENSIM_MUNDO") if OS.has_environment("OPENSIM_MUNDO") else OS.get_data_dir().path_join("opensim/mundo.json") if no_pacote and not no_windows else raiz_py.path_join("dados/mundo.json")
## A cidade do pacote é outra, então a ficha também: usar a mesma apagaria a do personagem de quem joga pela pasta do projeto.
func _lugar_ficha() -> String: return "pacote" if no_pacote and lugar == "local" else lugar
func _porta() -> int: return int(OS.get_environment("OPENSIM_PORTA")) if OS.has_environment("OPENSIM_PORTA") else PORTA

func _porta_em_uso(p: int) -> bool: var t = TCPServer.new(); var e = t.listen(p, "127.0.0.1"); t.stop(); return e != OK

func _abrir(rede_: bool) -> void:
	if _porta_em_uso(_porta()): return ui.inicio("A cidade já está aberta em outro lugar deste computador. Feche a outra e tente de novo.")
	var qual: Parte = parte("cidades"); saindo = false; lugar = qual.lugar(); var a = PackedStringArray(["-m", "servidor", "--porta", str(_porta()), "--mundo", qual.arquivo(), "--pai", str(OS.get_process_id())]); if rede_: a.append("--rede")
	if no_windows: aviso_parar = OS.get_user_data_dir().path_join("parar-%d" % OS.get_process_id()); DirAccess.remove_absolute(aviso_parar); a.append_array(["--parar", aviso_parar])
	proc = _python(a)
	if proc <= 0: proc = 0; aviso_parar = ""; return ui.inicio("Não encontrei o Python. Instale o 3.11 ou mais novo e tente de novo.")
	rede.abrir("http://127.0.0.1:%d" % _porta()); aberta_para_amigos = rede_
var aberta_para_amigos := false

func _visitar(t: String) -> void:
	var r = _saida(["-c", "import sys; from opensim import ler_endereco; print(ler_endereco(sys.argv[1]) or '')", t]); if r[0] != 0 or r[1] == "": return ui.inicio("Digite o endereço que seu amigo passou.")
	if _porta_em_uso(PORTA_VISITA): return ui.inicio("Você já está visitando uma cidade em outra janela.")
	saindo = false; lugar = r[1].get_slice("://", 1); aberta_para_amigos = false; saida_visita = OS.execute_with_pipe(programa_py, inicio_py + PackedStringArray(["-m", "servidor.visita", r[1], "--porta", str(PORTA_VISITA), "--pai", str(OS.get_process_id())]), false); proc = saida_visita.get("pid", 0); esperando_visita = true
var esperando_visita := false; var linha_visita = ""

func _ouvir_visita() -> void:
	var f: FileAccess = saida_visita.stdio; linha_visita += f.get_buffer(4096).get_string_from_utf8()
	if "PRONTO" in linha_visita: esperando_visita = false; linha_visita = ""; rede.abrir("http://127.0.0.1:%d" % PORTA_VISITA)
	elif "\n" in linha_visita and linha_visita.begins_with("ERRO"): var m = linha_visita.substr(5).strip_edges(); esperando_visita = false; linha_visita = ""; proc = 0; ui.inicio(m)
	elif not OS.is_process_running(proc): esperando_visita = false; linha_visita = ""; proc = 0; ui.inicio("Não consegui abrir a visita.")

func _parar_servidor() -> void:
	if not proc: return
	if not no_windows: OS.execute("kill", ["-TERM", str(proc)])
	elif aviso_parar == "": OS.kill(proc)                       # a visita não tem nada para gravar
	else:                                                       # sem sinais no Windows: um arquivo pede para gravar e sair
		var f := FileAccess.open(aviso_parar, FileAccess.WRITE); if f: f.close()
		var t := Time.get_ticks_msec()
		while OS.is_process_running(proc) and Time.get_ticks_msec() - t < 5000: OS.delay_msec(50)
		DirAccess.remove_absolute(aviso_parar); aviso_parar = ""
	proc = 0

func parte(n: String) -> Parte: return get_node(n)

func _catalogo(c: Dictionary) -> void:
	if int(c.get("protocolo", 0)) != 3: _voltar("Essa cidade usa outra versão do jogo."); return
	cat = c; ui.cat = c; if cidade: cidade.queue_free()
	var t0 := Time.get_ticks_msec(); Objetos.prontos.clear(); cidade = Cidade.new(); add_child(cidade); cidade.montar(c); direcao.cidade = cidade; print("MEDE montar cidade ms ", Time.get_ticks_msec() - t0)

func _caiu(motivo: String) -> void: if not saindo: _voltar(motivo)

## A conexão caiu e a volta está sendo tentada. Se o programa que serve a cidade parou aqui mesmo, não há para onde voltar.
func _oscilou() -> void:
	if proc and not OS.is_process_running(proc): _voltar("A conexão com a cidade caiu."); return
	if not caido: caido = true; dirigindo = false; ui.fechar(); ui.fala_campo.release_focus(); obra.fechar()
	parte("conexao").caiu()

func _voltar(erro := "") -> void:
	caido = false; vez = ""; ficha = ""; parte("conexao").voltou()
	if na_cidade: for p in partes: p.saiu()
	saindo = true; rede.fechar(); _parar_servidor(); esperando_visita = false; obra.fechar(); na_cidade = false; for g in gente.values(): g.no.queue_free()
	for c in carros.values(): c.no.queue_free()
	gente.clear(); carros.clear(); lotes.clear(); eu = {}; voce = 0; dirigindo = false; ui.volante.visible = false; ui.eu = {}; aro.visible = false; if cidade: cidade.queue_free(); cidade = null
	minuto = 10 * 60; _cena_inicial(); ui.inicio(erro)

## Vista atrás da tela inicial e da criação: uma rua calma com dois moradores.
var cenario: Node3D
func _cena_inicial() -> void:
	if cenario: return
	cenario = Node3D.new(); add_child(cenario); var chao = MeshInstance3D.new(); var pl = PlaneMesh.new(); pl.size = Vector2(500, 500); chao.mesh = pl; var mc = ShaderMaterial.new(); mc.shader = load("res://sombras/chao.gdshader"); mc.set_shader_parameter("ruido", Verde.ruido()); chao.material_override = mc; chao.position.y = -0.03; cenario.add_child(chao)
	var c = Casa.new().montar(); c.position = Vector3(-3.4, 0, -10.5); cenario.add_child(c); cenario.add_child(Rua.montar(1.4, 120)); cenario.add_child(Verde.gramado(Vector2(30, 12), func(p): return p.z < 1.35 and p.z > -3.1 and absf(p.x + 5.0) > 0.95, 24000, Vector3(0, 0, -4)))
	var m = Malha.new(); for k in 6: m.caixa("concreto", Vector3(-5.0, 0.01, -2.3 + k * 0.68), Vector3(1.7, 0.09, 0.58), 0.025); cenario.add_child(m.no())
	for q in [[3, Vector3(5.6, 0, -4.6), 6.5, Color("5d7f35"), Color.TRANSPARENT], [12, Vector3(-12.5, 0, -3.5), 6.0, Color("e3ac28"), Color("f7d667")], [8, Vector3(9, 0, -14), 7.5, Color("4f7434"), Color.TRANSPARENT]]: var t = Verde.arvore(q[0], q[2], q[3], q[4]); t.position = q[1]; cenario.add_child(t)
	for k in 6: var b = Verde.arbusto(20 + k, Vector3(1.25, 0.75, 0.8), Color("557a39"), Color("d9785a") if k % 2 else Color.TRANSPARENT); b.position = Vector3(-2.6 + k * 0.95, 0, -2.75); cenario.add_child(b)
	var p = Morador.new(); p.nome = "Lila Sampaio"; cenario.add_child(p); p.vestir({"base": 0, "corpo": 0, "cabelo": 3, "roupa": 5, "acess": 0, "pele": "#a06a48", "corcabelo": "#2e1a12", "corroupa": "#d8a23f", "corbaixo": "#3f7467"}); p.position = Vector3(1.35, 0.13, 2.4); p.rotation.y = 0.35; p.tocar("Idle_Talking", 0)
	var r = Morador.new(); r.nome = "Téo Marimbondo"; cenario.add_child(r); r.vestir({"base": 1, "corpo": 1, "cabelo": 0, "roupa": 0, "acess": 0, "pele": "#8d5a3b", "corcabelo": "#1f1917", "corroupa": "#b9553a", "corbaixo": "#39424f"}); r.position = Vector3(2.35, 0.13, 2.6); r.rotation.y = -0.75; r.tocar("Idle_FoldArms", 0)
	foco = Vector3(0.1, 1.15, 1.2); giro = 0.12; incl = 0.09; dist = 6.2

# ---------- mensagens da cidade ----------
func _chegou(t: String, a: Array) -> void:
	match t:
		"aberto":
			if na_cidade: rede.enviar({"t": "entrar", "token": ficha, "vez": vez}); return
			var f: String = OS.get_environment("OPENSIM_FICHA") if OS.has_environment("OPENSIM_FICHA") else _saida(["-m", "servidor.fichas", _lugar_ficha()])[1]
			if f and f != "nova": ficha = f; rede.enviar({"t": "entrar", "token": f})
			else: _criar()
		"sem_ficha":
			if na_cidade: _voltar("Essa cidade não tem mais o seu personagem.")
			elif not parte("conexao").erro("Essa cidade ainda não aceita códigos. Peça para atualizarem o jogo."): _criar()
		"mundo":
			if na_cidade: _voltou(a[0])
			else: _entrou(a[0])
		"erro":
			if not na_cidade and (parte("conexao").erro(a[0]) or ui.erro_criacao(a[0])): return
			_voltar(a[0])
		"aviso": ui.aviso(a[0]); som("aviso")
		"t":
			minuto = a[0]
			for c in a[2]: _pos_carro(c)
			for p in a[1]: if gente.has(p[0]): gente[p[0]].no.posicao(p)
		"eu": _eu(a[0])
		"controle": _controlar(a[0], a[1])
		"mor": var novo = not gente.has(a[0].id); _morador(a[0]); if novo and a[0].id != voce: ui.fala("", a[0].nome + " chegou.")
		"ap": if gente.has(a[0]): gente[a[0]].no.vestir(a[1])
		"saiu": if gente.has(a[0]): ui.fala("", gente[a[0]].nome + " foi embora."); gente[a[0]].no.queue_free(); gente.erase(a[0])
		"lote": _lote(a[0])
		"objs": for o in a[0]: cidade.objeto(o)
		"fora": for i in a[0]: cidade.tirar(i)
		"carro": _carro(a[0])
		"fora_carro": for i in a[0]: if carros.has(i): carros[i].no.queue_free(); carros.erase(i)
		"carro_volta": if carros.has(a[0]): var c: Dictionary = carros[a[0]]; c.merge({"x": a[1], "z": a[2], "rot": a[3], "vel": 0.0, "para": null}, true); direcao.v = 0
		"chat": ui.fala(a[1], a[2]); _balao_fala(a[0], a[2])
		"balao": if a[0] == voce: som("festa")
		"convite": ui.pedir_resposta(a[0]); if a[0] != null: som("aviso")
		"sis": for p in partes: if p.sistema == a[0]: p.recebeu(a[1])
		"buzina": if carros.has(a[0]) and Vector2(carros[a[0]].x - foco.x, carros[a[0]].z - foco.z).length() < 50: som("buzina")

func _criar() -> void:
	var ap = Interface.sortear(); if previa: previa.queue_free()
	cenario.get_children().filter(func(n): return n is Morador).map(func(n): n.visible = false); previa = Morador.new(); cenario.add_child(previa); previa.position = Vector3(1.0, 0.13, 2.9); previa.rotation.y = 0.3; previa.vestir(ap); foco = Vector3(-0.15, 1.0, 1.9); dist = 5.2; giro = 0.1; incl = 0.05; ui.criacao(ap); parte("conexao").criacao()

func _entrou(d: Dictionary) -> void:
	rede.dentro(); vez = str(d.get("vez", "")); ui.fechar_janela(); if d.get("token"): ficha = d.token; if not OS.has_environment("OPENSIM_FICHA"): _saida(["-m", "servidor.fichas", _lugar_ficha(), d.token])
	if cenario: cenario.queue_free(); cenario = null; previa = null
	voce = d.voce; ui.voce = voce; minuto = d.minuto; var t0 := Time.get_ticks_msec(); for l in d.lotes: _lote(l)
	print("MEDE lotes ms ", Time.get_ticks_msec() - t0); t0 = Time.get_ticks_msec()
	for o in d.objetos: cidade.objeto(o)
	print("MEDE objetos ms ", Time.get_ticks_msec() - t0); t0 = Time.get_ticks_msec()
	for c in d.carros: _carro(c)
	for m in d.moradores: _morador(m)
	print("MEDE carros e gente ms ", Time.get_ticks_msec() - t0)
	for p in d.pos: gente[p[0]].no.posicao(p)
	ui.gente = gente; ui.carros = carros; ui.lotes = lotes; ui.entrar(); ui.nome.text = gente[voce].nome; na_cidade = true; aro.visible = true; var e: Vector3 = gente[voce].no.para; var casa: Dictionary = lotes.get(int(d.eu.casa), {}) if d.eu.casa != null else {}; foco = e + Vector3(0, 0.9, 0); giro = PI - 0.45 if casa and not casa.norte else 0.45; incl = 0.6; dist = 16; seguir = true; for p in partes: p.entrou(d.sis.get(p.sistema))
	_eu(d.eu); ui.fala("", "Boas-vindas à cidade!" if d.eu.casa != null else "As casas estão ocupadas. Faça amizade e alguém pode convidar você para morar junto.")
	if aberta_para_amigos: var r: String = _saida(["-c", "from opensim import enderecos; print(', '.join(f'{ip} ({n})' for ip, n in enderecos()) or 'este computador está sem rede')"])[1]; ui.fala("", "Endereço para seus amigos: " + r); ui.aviso("Endereço para seus amigos: " + r)
	if not gente[voce].ap.has("base") and not OS.has_environment("ROTEIRO"): _trocar_aparencia()

func _controlar(id: int, d: Dictionary) -> void:
	for g in gente.values(): g.rotulo.outline_modulate = Color("b9553a") if g.id == id else Color("22443c")
	voce = id; ui.voce = id; ui.nome.text = gente[id].nome; ui.fechar(); dirigindo = false; enviou = false; direcao.v = 0; direcao.dir = 0; seguir = true; cam_livre = 0; _eu(d)

## A conexão voltou: refaz o que pode ter mudado e deixa a câmera e as telas como estavam.
func _voltou(d: Dictionary) -> void:
	if d.objetos.any(func(o): return not cat.objetos.has(o[1])) or d.carros.any(func(c): return not cat.carros.has(c.modelo)): _voltar("A cidade mudou enquanto você estava fora. Entre de novo."); return
	rede.dentro(); vez = str(d.get("vez", "")); minuto = d.minuto; for p in partes: p.saiu()
	for g in gente.values(): g.no.queue_free()
	for c in carros.values(): c.no.queue_free()
	gente.clear(); carros.clear(); var era: int = voce; voce = d.voce; ui.voce = voce; ui.pedir_resposta(null); var tem := {}; for o in d.objetos: tem[int(o[0])] = true
	for i in cidade.de_objeto.keys(): if not tem.has(i): cidade.tirar(i)
	for l in d.lotes: if lotes.get(int(l.id)) != l: _lote(l)
	for o in d.objetos: cidade.objeto(o)
	for c in d.carros: _carro(c)
	for m in d.moradores: _morador(m)
	for p in d.pos: gente[p[0]].no.posicao(p)
	ui.nome.text = gente[voce].nome; for p in partes: p.entrou(d.sis.get(p.sistema))
	_eu(d.eu); caido = false; parte("conexao").voltou(); ui.aviso("Você voltou para a cidade.")
	if era != voce and gente.has(era): rede.enviar({"t": "controlar", "id": era})      # estava com outra pessoa da família

func _trocar_aparencia() -> void: var ap: Dictionary = gente[voce].no.ap.duplicate(); reapresentar = true; ui.criacao(ap, gente[voce].nome); foco = gente[voce].no.position + Vector3(0, 1, 0); por_fora = true; dist = 4.5; incl = 0.12; giro = gente[voce].no.rotation.y - 0.1; seguir = false

func _lote(d: Dictionary) -> void: lotes[int(d.id)] = d; cidade.lote(d)
func _morador(d: Dictionary) -> void:
	if gente.has(d.id):
		var g: Dictionary = gente[d.id]; g.casa = d.casa
		if g.fase != d.fase: g.fase = d.fase; g.no.fase = d.fase; g.no.vestir(g.no.ap); _altura_etiqueta(g); parte("idade").cresceu(g)
		return
	var n = Morador.new(); n.id = d.id; n.nome = d.nome; n.npc = d.npc; n.fase = d.fase; add_child(n); n.vestir(d.ap); gente[d.id] = {"id": d.id, "fase": d.fase, "nome": d.nome, "npc": d.npc, "casa": d.casa, "dono": int(d.get("dono", 0)), "ap": d.ap, "no": n}; _etiqueta(gente[d.id])
func _etiqueta(g: Dictionary) -> void:
	var l = Label3D.new(); l.text = g.nome; l.font = ui.forte; l.font_size = 40; l.outline_size = 12; l.outline_modulate = Color("b9553a") if g.id == voce else Color("22443c"); l.pixel_size = 0.0024; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.position.y = 2.05; l.render_priority = 5; l.outline_render_priority = 4; g.no.add_child(l); g["rotulo"] = l
	var f = l.duplicate() as Label3D; f.text = ""; f.modulate = Color("22443c"); f.outline_modulate = Color("fbf5e8"); f.outline_size = 22; f.width = 700; f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; f.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; f.position.y = 2.2; g.no.add_child(f); g["fala"] = f; g["fala_t"] = 0.0; _altura_etiqueta(g)
func _altura_etiqueta(g: Dictionary) -> void: var t: float = 2.05 * minf(1.0, g.no.escala); g.rotulo.position.y = t; g.fala.position.y = t + 0.15
func _balao_fala(id: int, t: String) -> void: if gente.has(id): gente[id].fala.text = t; gente[id].fala_t = 6.5

func _carro(d: Dictionary) -> void:
	if carros.has(d.id):
		var v: Dictionary = carros[d.id]; if v.cor != d.cor: v.no.queue_free(); v.no = _no_carro(d)
		v.merge({"cor": d.cor, "lote": d.lote}, true); if not (dirigindo and v == meu_carro()): _rumo(v, d.x, d.z, d.rot)
	else: carros[d.id] = d.merged({"dir": 0.0, "para": null, "vel": float(d.vel)}); carros[d.id]["no"] = _no_carro(d)
func _no_carro(d: Dictionary) -> Carro: var c = Carro.new().do_catalogo(cat.carros[d.modelo], Color(cat.pinturas[d.cor])); add_child(c); c.position = Vector3(d.x, 0.02, d.z); c.rotation.y = d.rot; return c
func _rumo(c: Dictionary, x: float, z: float, r: float) -> void: var t = Time.get_ticks_msec() / 1000.0; var dt: float = t - c.get("t0", 0.0); c["de"] = [c.x, c.z, c.rot]; c["para"] = [x, z, r]; c["dur"] = clampf(dt, 0.16, 0.36) * 0.95 + 0.02 if dt < 0.42 else 0.205; c["t0"] = t
func _pos_carro(p: Array) -> void:
	if not carros.has(p[0]): return
	var c: Dictionary = carros[p[0]]; if dirigindo and c == meu_carro(): return
	if Vector2(c.x - p[1], c.z - p[2]).length() > 9: c.x = p[1]; c.z = p[2]; c.rot = p[3]
	_rumo(c, p[1], p[2], p[3]); c.vel = p[4]
var farol := SpotLight3D.new()
func _farol() -> void:
	if not farol.is_inside_tree(): farol.spot_range = 22; farol.spot_angle = 34; farol.light_color = Color("fff0cc"); farol.spot_attenuation = 0.8; add_child(farol)
	var c := meu_carro(); farol.visible = not c.is_empty() and cidade.noite > 0.1
	if farol.visible: farol.light_energy = 6.0 * cidade.noite; farol.position = Vector3(c.x + sin(c.rot) * 1.9, 0.85, c.z + cos(c.rot) * 1.9); farol.rotation = Vector3(-0.1, c.rot + PI, 0)

func meu_carro() -> Dictionary: return carros.get(eu.carro[0], {}) if eu and eu.carro else {}
func motorista() -> bool: return eu and eu.carro and eu.carro[1] == 0

func _eu(d: Dictionary) -> void:
	var antes: Variant = eu.get("carro"); eu = d; ui.atualizar_eu(d); if gente.has(voce): gente[voce].no.humor = d.humor
	for p in partes: p.eu_mudou()
	if (antes == null) != (d.carro == null):
		dirigindo = false; ui.volante.visible = d.carro != null; ui.fila.offset_top = -120 if d.carro else -24; ui.fila.offset_bottom = ui.fila.offset_top; aro.visible = d.carro == null
		if d.carro: obra.fechar(); seguir = true; dist = minf(dist, 11); incl = 0.33; cam_livre = 0; direcao.v = 0; direcao.dir = 0
		else: dist = maxf(dist, 14); incl = maxf(incl, 0.58)

# ---------- pedidos da interface ----------
func _quer(q: String, v: Variant) -> void:
	som("clique")
	match q:
		"enviar": rede.enviar(v)
		"abrir": _abrir(v)
		"visitar": _visitar(v)
		"sair_do_jogo": _notification(NOTIFICATION_WM_CLOSE_REQUEST)
		"voltar": _voltar()
		"previa":
			if previa: previa.vestir(v)
			elif gente.has(voce): gente[voce].no.vestir(v)
		"aparencia": rede.enviar({"t": "aparencia", "ap": v}); gente[voce].ap = v; ui.entrar(); por_fora = false; seguir = true; dist = 14; incl = 0.6; reapresentar = false
		"trocar_aparencia": if not meu_carro(): _trocar_aparencia()
		"fora": por_fora = not por_fora; ui.bt_fora.text = "Ver por dentro" if por_fora else "Ver por fora"
		"som": som_ligado = not som_ligado; ui.bt_som.text = "Som: sim" if som_ligado else "Som: não"; ajuste.set_value("som", "ligado", som_ligado); ajuste.save("user://ajustes.cfg")
		"qualidade": qualidade = (qualidade + 1) % 3; _qualidade(); ajuste.set_value("video", "qualidade", qualidade); ajuste.save("user://ajustes.cfg")
		"reformar":
			if obra.ativa: obra.fechar()
			else: obra.abrir()
		"mostrar": andar_visto = v.get("andar", 0); foco = Vector3(v.x, 0.8 + andar_visto * Lote.PE, v.z); seguir = false; dist = minf(dist, 14)
		"ir_lote": rede.enviar({"t": "andar", "x": v.x + (8 if v.lugar and v.baias else 7), "z": v.z + 17 if v.norte else v.z - 2}); seguir = true
		"abastecer": var c = meu_carro(); if c: rede.enviar({"t": "carro", "op": "abastecer", "id": c.id})
		"mods": _mods()
		"ligar_mod": _saida(["-m", "servidor.mods", "--ligar", v[0], "1" if v[1] else "0"]); _mods()
		"pasta_mods": var p = OS.get_environment("USERPROFILE" if no_windows else "HOME").path_join(".local/share/opensim/mods"); DirAccess.make_dir_recursive_absolute(p); OS.shell_open(p)
		"instalar_mod": DisplayServer.file_dialog_show("Escolha o .zip do mod", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(["*.zip"]), func(ok: bool, arqs: PackedStringArray, _f: int): if ok and arqs: var r = _saida(["-m", "servidor.mods", "--instalar", arqs[0]]); _mods(r[1]))
func _mods(aviso := "") -> void: var l: Variant = JSON.parse_string(_saida(["-m", "servidor.mods", "--listar"])[1]); ui.janela_mods(l if l is Array else [], aviso)

# ---------- quadro ----------
func _process(dt: float) -> void:
	if esperando_visita: _ouvir_visita()
	_hora(); _misturar(dt)
	if na_cidade: _farol()
	if na_cidade: _mover(dt); _camera(dt); cidade.visto = andar_visto; cidade.passo(dt, cam.position, foco, dist, por_fora, int(eu.casa) if obra.ativa else -1); ui.relogio(minuto)
	else: _por_camera()

func _mover(dt: float) -> void:
	var agora = Time.get_ticks_msec() / 1000.0; _dirigir(dt)
	for c in carros.values():
		if c.get("para") and not (dirigindo and c == meu_carro()): var k: float = clampf((agora - c.t0) / c.dur, 0, 1); c.x = lerpf(c.de[0], c.para[0], k); c.z = lerpf(c.de[1], c.para[1], k); c.rot = lerp_angle(c.de[2], c.para[2], k)
		c.no.position = Vector3(c.x, 0.02 + (cidade.altura(c.x, c.z) if cidade.na_rua(c.x, c.z, 3.0) else 0.0), c.z); c.no.rotation.y = c.rot; c.no.vel = c.vel; c.no.esterco(c.get("dir", 0.0)); c.no.visible = Vector2(c.x - foco.x, c.z - foco.z).length() < 130
	for g in gente.values():
		var n: Morador = g.no; var c: Dictionary = carros.get(n.carro, {}) if n.carro else {}
		if c: var a: Vector3 = c.no.assentos[mini(n.assento, c.no.assentos.size() - 1)]; n.position = c.no.position + Basis(Vector3.UP, c.rot) * Vector3(a.x, 0.09 if n.assento == 0 else 0.1, a.z + 0.42); n.rotation.y = c.rot
		var longe = Vector2(n.position.x - foco.x, n.position.z - foco.z).length(); n.visible = longe < 90 and not _escondido(n); n.passo(dt, cidade.altura.bind(n.andar), g.id == voce); g.rotulo.visible = longe < 26 and dist < 34; g.fala_t -= dt; g.fala.visible = g.fala_t > 0
	if gente.has(voce):
		var n: Morador = gente[voce].no; aro.position = Vector3(n.position.x, cidade.altura(n.position.x, n.position.z, n.andar) + 0.012, n.position.z); aro_giro += dt * 0.4; var l_aro: Lote = cidade.lote_em(n.position.x, n.position.z); aro.basis = Basis(Quaternion(Vector3.UP, l_aro.inclinacao(n.position.x, n.position.z) if l_aro and l_aro.relevo and n.andar == 0 else Vector3.UP)) * Basis(Vector3.UP, aro_giro)
		if n.pose == "andar": pisada -= dt; if pisada <= 0: pisada = 0.36; if dist < 24: som("passo%d" % (randi() % 3))
func _escondido(n: Morador) -> bool:
	var l = cidade.lote_em(n.position.x, n.position.z); if l == null: return false
	if l.aberto: return n.andar > l.visto or (l.visto < 0) != (n.andar < 0)
	var q: Lote = l if n.andar == 0 else l.andares.get(n.andar); return n.andar < 0 or q != null and not q.dentro_vis and q.cobertos.has(Vector2i(floori(n.position.x), floori(n.position.z)))

func _dirigir(dt: float) -> void:
	var c = meu_carro(); if not c: return
	var d: Dictionary = cat.carros[c.modelo]; var tq: float = eu.tanques.get(str(c.id), 100.0); var livre = not caido and not ui.modal and not ui.fala_campo.has_focus()
	if motorista() and livre:
		if not dirigindo and [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT].any(func(k): return Input.is_physical_key_pressed(k)): dirigindo = true; direcao.v = c.vel; c["para"] = null; mandado = 0
		if dirigindo:
			if direcao.passo(c, d, minf(dt, 0.05), carros.values().filter(func(o): return o != c), gente.values().map(func(g): return g.no).filter(func(n): return not n.carro).map(func(n): return n.position), tq): som("batida")
			mandado += dt; if mandado > 0.11 and (absf(direcao.v) > 0.02 or enviou): mandado = 0; enviou = absf(direcao.v) > 0.02; rede.enviar({"t": "volante", "x": snappedf(c.x, 0.001), "z": snappedf(c.z, 0.001), "rot": snappedf(c.rot, 0.001), "v": snappedf(direcao.v, 0.01)})
	elif not dirigindo: c["dir"] = 0.0
	var v = absf(c.vel); ui.vel.text = str(roundi(v * 3.6)); ui.tanque.value = tq; ui.bt_sair.disabled = v > 0.8; ui.bt_abast.visible = motorista() and tq < 90
	ui.volante_dica.text = "Você está de carona" if not motorista() else ("Tanque vazio: vai devagar" if tq <= 0 else "Tem gente na frente" if direcao.espera > 0.4 else "Espaço freia") if dirigindo else "Indo sozinho. W assume o volante" if eu.fila else "W A S D para dirigir"
	cam_livre = maxf(0, cam_livre - dt); if v > 1 and cam_livre <= 0: giro = lerp_angle(giro, c.rot + PI, minf(1, dt * 2.2))

func _camera(dt: float) -> void:
	if not ui.modal and not ui.fala_campo.has_focus() and not reapresentar:
		var k = func(a: Key) -> float: return 1.0 if Input.is_physical_key_pressed(a) else 0.0
		if not motorista():
			var d = Vector2(k.call(KEY_D) + k.call(KEY_RIGHT) - k.call(KEY_A) - k.call(KEY_LEFT), k.call(KEY_S) + k.call(KEY_DOWN) - k.call(KEY_W) - k.call(KEY_UP))
			if d: seguir = false; d = d.limit_length(1).rotated(-giro) * dt * dist * 0.75; foco.x = clampf(foco.x + d.x, 0, cidade.LARG); foco.z = clampf(foco.z + d.y, 0, cidade.PROF)
		giro += (k.call(KEY_E) - k.call(KEY_Q)) * dt * 1.6
	if seguir and gente.has(voce): var n: Vector3 = gente[voce].no.position; foco = foco.lerp(n + Vector3(0, 0.9, 0), 1 - exp(-dt * (14.0 if gente[voce].no.carro else 4.5)))
	_por_camera()
func _por_camera() -> void: var de = foco + Vector3(sin(giro) * cos(incl), sin(incl), cos(giro) * cos(incl)) * dist; cam.look_at_from_position(de, foco)

func _aro() -> void:
	var m = Malha.new()
	for i in 9: var a = i * TAU / 9; var t = Transform3D(Basis(Vector3.UP, -a + 0.35), Vector3(cos(a) * 0.46, 0.0, sin(a) * 0.46)); m.torno("luz2:7f9a4c" if i % 3 else "luz2:b9553a", [Vector2(1, 0.0), Vector2(0.75, 0.01), Vector2(0, 0.014)], t * Transform3D(Basis.IDENTITY.scaled(Vector3(0.036, 1, 0.095)), Vector3.ZERO), 14)
	aro.mesh = m.pronta(); aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; aro.visible = false; add_child(aro)

# ---------- mouse e teclado ----------
var andar_visto := 0; var aro_giro := 0.0
func _chao(px: Vector2, andar := andar_visto) -> Vector2:
	if andar == 0 and cidade.tem_relevo: var t: Vector3 = cidade.no_terreno(cam.project_ray_origin(px), cam.project_ray_normal(px)); return Vector2(t.x, t.z) if t != Vector3.INF else Vector2.INF
	var h: Variant = Plane(Vector3.UP, 0.05 + andar * Lote.PE).intersects_ray(cam.project_ray_origin(px), cam.project_ray_normal(px)); return Vector2(h.x, h.z) if h != null else Vector2.INF

func objeto_em(px: Vector2, so_meu := false) -> Dictionary: var a = _raio_objetos(px, so_meu); return a.get("obj", {})
func _raio_objetos(px: Vector2, so_meu: bool) -> Dictionary:
	var o = cam.project_ray_origin(px); var d = cam.project_ray_normal(px); var m = INF; var r = {}
	for q in cidade.lotes[int(eu.casa)].nivel(andar_visto).objetos.values() if so_meu else cidade.todos():
		var c: Dictionary = cat.objetos[q.tipo]; var a: int = q.get("andar", 0); if not q.no.is_visible_in_tree() or (not so_meu and (not c.acoes or a != andar_visto and cidade.lote_em(q.x, q.z) and cidade.lote_em(q.x, q.z).aberto)): continue
		var t = Objetos.tamanho(q.tipo, q.rot); var h: Variant = AABB(Vector3(q.x + 0.04, a * Lote.PE if a else q.no.position.y, q.z + 0.04), Vector3(t.x - 0.08, c.h, t.y - 0.08)).intersects_ray(o, d); if h != null and o.distance_to(h) < m: m = o.distance_to(h); r = {"obj": q, "d": m}
	return r

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F11: get_window().mode = Window.MODE_WINDOWED if get_window().mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	if not na_cidade or reapresentar or caido: return
	if ev is InputEventMouseMotion:
		if obra.ativa: obra.g = _chao(ev.position)
		if ev.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE): cam_livre = 3; giro -= ev.relative.x * 0.006; incl = clampf(incl + ev.relative.y * 0.005, 0.1, 1.45)
	elif ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed: dist = maxf(3.0, dist * 0.9)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed: dist = minf(75, dist * 1.1)
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			ui.fala_campo.release_focus()
			if ev.pressed: ui.fechar(); clicou = ev.position; if obra.ativa: obra.g = _chao(ev.position); obra.apertar()
			elif clicou != Vector2.INF:
				clicou = Vector2.INF
				if obra.ativa: obra.soltar(ev.position)
				else: clicar(ev.position)
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		for p in partes: if p.tecla(ev): return
		if obra.ativa and ev.keycode in [KEY_R, KEY_C, KEY_ESCAPE]: obra.tecla(ev.keycode); return
		match ev.keycode:
			KEY_TAB: _quer("fora", null)
			KEY_ESCAPE:
				if ui.menu: ui.fechar()
				elif ui.modal: ui.fechar_janela()
				else: ui.abrir_ajuda()
			KEY_F: seguir = true
			KEY_M: ui.abrir_mapa()
			KEY_X: if meu_carro(): rede.enviar({"t": "sair_carro"})
			KEY_H: if motorista(): rede.enviar({"t": "buzina"})
			KEY_ENTER, KEY_KP_ENTER: ui.fala_campo.grab_focus()

func clicar(px: Vector2) -> void:
	var o = cam.project_ray_origin(px); var d = cam.project_ray_normal(px); var a = _raio_objetos(px, false); var m: float = a.get("d", INF)
	if meu_carro() and not motorista(): return ui.abrir(px, "Você está de carona", [{"nome": "Descer quando parar", "faz": func(): rede.enviar({"t": "sair_carro"})}])
	for g in gente.values(): if g.no.visible and not g.no.carro: var h: Variant = AABB(g.no.position - Vector3(0.32, 0, 0.32), Vector3(0.64, 1.8, 0.64)).intersects_ray(o, d); if h != null and o.distance_to(h) < m: m = o.distance_to(h); a = {"mor": g}
	for c in carros.values():
		if c == meu_carro(): continue
		var i = (c.no as Node3D).global_transform.affine_inverse(); var f: Dictionary = cat.carros[c.modelo].forma; var h: Variant = AABB(Vector3(-f.larg / 2, 0.1, -f.comp / 2), Vector3(f.larg, 1.35, f.comp)).intersects_ray(i * o, i.basis * d); if h != null and o.distance_to(c.no.global_transform * h) < m: m = o.distance_to(c.no.global_transform * h); a = {"carro": c}
	if a.has("mor"): return _menu_pessoa(px, a.mor)
	if a.has("carro"): return _menu_carro(px, a.carro)
	if a.has("obj"): return _menu_objeto(px, a.obj)
	var andar := andar_visto; var g = _chao(px); var la = cidade.lote_em(g.x, g.y) if andar and g != Vector2.INF else null; if andar and (la == null or not la.aberto or not la.nivel(andar).forro_de.has(Vector2i(floori(g.x), floori(g.y)))): andar = 0; g = _chao(px, 0)
	if g == Vector2.INF or g.x < 0 or g.y < 0 or g.x >= cidade.LARG or g.y >= cidade.PROF: return
	var l = cidade.lote_em(g.x, g.y); var nome: String = l.dados.nome if l else "Gramado"; if not l and cidade.na_rua(g.x, g.y, 3.0): var r: Array = cat.mapa.ruas.duplicate(); r.sort_custom(func(p, q): return absf(p - g.y) < absf(q - g.y)); nome = cat.mapa.nomes.get(str(int(r[0])), "Rua")
	var itens = [] if andar == 0 and cidade.na_agua(g.x, g.y) else [{"nome": "Ir até aqui", "faz": func(): rede.enviar({"t": "andar", "x": floori(g.x), "z": floori(g.y) + andar * Lote.FAIXA})}]; if andar == 0: for p in partes: p.no_chao(g.x, g.y, itens)
	if itens: ui.abrir(px, nome, itens)

func _falta(c: Dictionary) -> String: return "faltam pitangas" if c.get("custo", 0) > eu.dinheiro else ""
func _menu_objeto(px: Vector2, o: Dictionary) -> void:
	var l = []
	for k in cat.objetos[o.tipo].acoes:
		var c: Dictionary = cat.acoes[k]; if c.get("estado", [""])[0] != o.est and (c.has("estado") or o.est == "quebrado"): continue
		l.append({"nome": c.nome, "nota": "rende pitangas" if c.has("paga") else "custa %d" % c.custo if c.has("custo") else "", "nao": _falta(c), "faz": func(): rede.enviar({"t": "acao", "tipo": "obj", "acao": k, "alvo": o.id})})
	for p in partes: p.no_objeto(o, l)
	var est: String = {"plantado": ", crescendo", "regado": ", crescendo rápido", "maduro": ", pronto para colher", "quebrado": ", com defeito"}.get(o.est, ""); ui.abrir(px, cat.objetos[o.tipo].nome + est, l)
func _menu_pessoa(px: Vector2, g: Dictionary) -> void:
	var l = []; for p in partes: p.na_pessoa(g, l)
	ui.abrir(px, g.nome, l)
func _menu_carro(px: Vector2, c: Dictionary) -> void:
	var l = []; for p in partes: p.no_carro(c, l)
	ui.abrir(px, cat.carros[c.modelo].nome + ("" if c.lote == eu.casa else ", " + lotes[c.lote].nome), l if l else [{"nome": "Carro parado", "nao": "não é seu", "faz": func(): pass}])
