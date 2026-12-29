class_name Morador extends Node3D
## Alguém da cidade, com a aparência escolhida e os movimentos que o servidor manda.
const CORPOS := ["Esguio", "Médio", "Robusto"]; const CABELOS := ["Curto", "Black power", "Bagunçado", "Coque", "Comprido", "Careca", "Tranças", "Rabo de cavalo"]; const ROUPAS := ["Camiseta", "Macacão", "Camisa listrada", "Jaqueta", "Social", "Suéter"]; const ACESSORIOS := ["Nada", "Óculos", "Chapéu", "Brincos"]
const BASES := {"Zuleica Prado": 0, "Téo Marimbondo": 1, "Nadir Campos": 0, "Iracy Monteiro": 0, "Dario Nogueira": 1, "Lila Sampaio": 0, "Osvaldo Reis": 1}
const POSES := {"parado": "Idle", "andar": "Walk", "usar": "Interact", "sentar": "Sitting_Idle", "deitar": "LayToIdle", "agachar": "Farm_Harvest", "dancar": "Dance", "tocar": "Tocar", "ler": "Ler", "conversar": "Idle_Talking", "digitar": "Digitar", "martelar": "Martelar", "treinar": "Punch_Jab", "pescar": "Pescar", "banho": "Banho", "dirigir": "Driving", "carona": "Sitting_Idle"}
# textura do conjunto por base e roupa: [arquivo, claridade de cima, claridade de baixo]
const CONJ := [[["female_casualsuit01", 0.31, 0.4], ["male_worksuit01", 0.95, 0.5], ["male_casualsuit03", 0.3, 0.4], ["male_casualsuit05", 0.27, 0.4], ["female_elegantsuit01", 0.3, 0.29]], [["male_casualsuit06", 0.81, 0.4], ["male_worksuit01", 0.95, 0.5], ["male_casualsuit03", 0.3, 0.4], ["male_casualsuit05", 0.27, 0.4], ["male_elegantsuit01", 0.17, 0.16]]]
const FIOS := [["short03", "afro01", "messy", "Hair_bun_brown", "long01", "", "trancas", "ponytail01"], ["short02", "afro01", "short01", "Hair_bun_brown", "long01", "", "trancas", "ponytail01"]]
var id := 0; var nome = ""; var npc = false; var casa = -1; var ap = {}; var corpo: Node3D; var anim: AnimationPlayer; var esq: Skeleton3D; var malhas = {}; var atual = ""; var pose = "parado"; var icone = ""; var carro = 0; var assento = 0
var de := Vector3.ZERO; var para = Vector3.ZERO; var rde = 0.0; var rpara = 0.0; var t0 = 0.0; var dur = 0.2; var alvo_y = 0.0; var novo = true
var pisca := 2.0; var tempo = randf() * 9; var humor = 75.0; var objetos_mao = {}

var fase := "jovem"           # idade; muda o corpo, a pele e a cor do cabelo
var escala := 1.0             # altura do quadril em relação à de um adulto
var andar := 0                 # em que andar está; 0 é o térreo

# movimento: a rede diz onde a pessoa está, e o corpo vai atrás com peso, sem teleporte
const ANDA := 0.87              # metros por segundo que o clipe Walk percorre em um adulto
const CHEGA := {"🥘": 0.48, "🥪": 0.35}      # quanto chega perto do móvel para a mão alcançar
const CORPO_TODO := ["dancar", "agachar", "treinar"]      # clipes que já mexem pernas e tronco
const COME := ["🥪", "🍛", "🍉", "🌽"]
static var relogio := -1.0       # relógio dos ensaios gravados; no jogo vale o do computador
static func agora() -> float: return relogio if relogio >= 0 else Time.get_ticks_msec() / 1000.0
static var presentes := {}       # todos que estão na cidade, para saber com quem se conversa
var vida: Animador; var rpos := Vector3.ZERO; var vel := Vector3.ZERO; var etapa := ""; var etapa_t := 0.0; var saida := Vector3.ZERO; var saida_giro := 0.0; var chega := 0.0
var foi := ""; var espera_gesto := 0.0; var olha_t := 0.0; var falando := false; var feito := 0.0

func _init() -> void: tempo = randf() * 9
func _exit_tree() -> void: if presentes.get(id) == self: presentes.erase(id)

func vestir(a: Dictionary) -> void:
	ap = a.duplicate(); if not ap.has("base"): ap["base"] = BASES.get(nome, id % 2)
	fase = ap.get("fase", fase)
	if corpo: corpo.queue_free(); objetos_mao.clear()
	malhas.clear(); atual = ""; var b = int(ap.base) if fase != "bebe" else 0; var r = int(ap.roupa) if fase != "bebe" or int(ap.roupa) != 4 else 0   # não há roupa social de bebê
	corpo = (load("res://arte/pessoas/corpo_%d%s.glb" % [b, fase if fase in ["bebe", "crianca", "adolescente", "idoso"] else str(int(ap.corpo))]) as PackedScene).instantiate(); add_child(corpo); anim = corpo.find_child("AnimationPlayer", true, false); esq = corpo.find_child("Skeleton3D", true, false); escala = esq.get_bone_global_rest(esq.find_bone("pelvis")).origin.y / 0.9; vida = Animador.new().preparar(esq, escala, id + 1)
	var mostra = ["rosto", "olhos", "cilios", "sobrancelha", "dentes", "pele_%d" % r, "cima_%d" % r, "baixo_%d" % r, "sapato_%d" % r, "cabelo_%d" % int(ap.cabelo)]
	if int(ap.get("acess", 0)) == 2: mostra.append("chapeu")
	for i: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
		var n = String(i.name)
		if not n in mostra: i.queue_free(); continue
		malhas[n] = i; i.material_override = _material(n.get_slice("_", 0), b, r)
	_acessorio()
	for n in ["Interact", "Farm_Harvest", "Punch_Jab"]: anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	tocar("Idle", 0.0)

func _fio() -> String: return ap.corcabelo if fase != "idoso" else Color(ap.corcabelo).lerp(Color("c9c5bd"), 0.8).to_html(false)
static var _mats := {}
func _material(q: String, b: int, r: int) -> Material:
	var c = ""; var v: Dictionary
	match q:
		"rosto", "pele": v = {"cor": ap.pele, "tex": ("pele_m" if b else "pele_f") + ("_madura.jpg" if fase in ["adulto", "idoso"] else ".jpg"), "mistura": 0.8}; q = "pele"
		"olhos": v = {"tex": "brown_eye.png"}
		"cilios": v = {"tex": "cilios_m.png" if b else "cilios.png", "cor": "14100e"}
		"sobrancelha": v = {"tex": "sobrancelha_m.png" if b else "sobrancelha.png", "cor": Color(_fio()).darkened(0.25).to_html(false)}
		"dentes": v = {"tex": "dentes.png", "rug": 0.25}
		"cabelo": v = {"tex": FIOS[b][int(ap.cabelo)] + ".png", "cor": _fio()}
		"chapeu": v = {"tex": "chapeu.png", "cor": "d8bd84", "pinta": true}
		"sapato": v = {"tex": "sapato_m.png", "normal": "sapato_m_n.png", "rug": 0.5} if b else {"tex": "BootsAnkle.png", "normal": "BootsAnkle-norm.png", "cor": "7d4a33", "pinta": true, "rug": 0.45}
		_:
			c = ap.corroupa if q == "cima" else ap.corbaixo
			if r == 5: v = {"tex": "shirt-knit.png", "normal": "shirt-knit-NORM.png", "cor": c, "pinta": true} if q == "cima" else {"tex": "Pants_wool.png", "cor": c, "pinta": true}
			else: var k: Array = CONJ[b][r]; v = {"tex": k[0] + "_d.png", "normal": k[0] + "_n.png", "cor": c, "pinta": true, "ref": k[1] if q == "cima" else k[2]}
	var ch = q + str(v)
	if not _mats.has(ch): _mats[ch] = Pessoa.material(q, v)
	return _mats[ch]

func _acessorio() -> void:
	var a = int(ap.get("acess", 0)); if a != 1 and a != 3: return
	var o: AABB = (malhas.olhos as MeshInstance3D).mesh.get_aabb(); var c = o.get_center(); var m = Malha.new()
	for s in [-1.0, 1.0]:
		if a == 1:
			var an = []; for k in 25: var g = k * TAU / 24; an.append(c + Vector3(s * (o.size.x / 2 - 0.013) + cos(g) * 0.025, sin(g) * 0.021, o.size.z / 2 + 0.016))
			m.tubo("preto", an, 0.0016, 6); m.tubo("preto", [c + Vector3(s * (o.size.x / 2 + 0.011), 0.004, o.size.z / 2 + 0.016), c + Vector3(s * (o.size.x / 2 + 0.024), 0.006, -0.01), c + Vector3(s * (o.size.x / 2 + 0.026), 0.0, -0.085)], 0.0015, 6)
		else: m.torno("latao", [Vector2(0, -0.011), Vector2(0.0055, -0.006), Vector2(0.0055, 0.002), Vector2(0, 0.008)], Transform3D(Basis.IDENTITY, c + Vector3(s * (o.size.x / 2 + 0.03), -0.052, -0.07)), 12)
	if a == 1: m.tubo("preto", [c + Vector3(-0.009, 0.004, o.size.z / 2 + 0.018), c + Vector3(0, 0.007, o.size.z / 2 + 0.02), c + Vector3(0.009, 0.004, o.size.z / 2 + 0.018)], 0.0016, 6)
	_prender("Head", m.no("acessorio"), Transform3D.IDENTITY)

## Prende algo a um osso usando a posição que ele teria com o corpo em repouso.
func _prender(osso: String, n: Node3D, t: Transform3D) -> Node3D:
	var b = BoneAttachment3D.new(); b.bone_name = osso; esq.add_child(b); b.add_child(n); n.transform = esq.get_bone_global_rest(esq.find_bone(osso)).affine_inverse() * t; return n

func _na_mao(p: String) -> void:
	if p == "usar": p = "cozinhar" if vida.gesto == "cozinha" else "comer" if vida.gesto == "come" or vida.gesto == "abre_geladeira" and vida.gesto_t > 1.5 else ""
	for k in objetos_mao: objetos_mao[k].visible = k == p
	if p == "cozinhar" and objetos_mao.has("panela"): objetos_mao.panela.visible = true; objetos_mao.panela.global_transform = Transform3D(Basis(Vector3.UP, rpara), Vector3(para.x + sin(rpara) * 0.9, vida.chao + 0.905, para.z + cos(rpara) * 0.9))
	if p == "cozinhar" and objetos_mao.has(p):           # a ponta da colher vai para a panela e, na hora de provar, para a boca
		var c: Node3D = objetos_mao[p]; var prova: float = smoothstep(5.5, 6.1, vida.gesto_t) * (1.0 - smoothstep(7.1, 7.8, vida.gesto_t)); var y: Vector3 = (objetos_mao.panela.global_position + Vector3(0, 0.03, 0)).lerp(olhos() + global_basis * Vector3(0, -0.1, 0.06), prova) - c.global_position
		y = y.normalized(); var x: Vector3 = y.cross(global_basis.z).normalized(); c.global_basis = Basis(x, y, x.cross(y))
	if not p in ["tocar", "ler", "pescar", "martelar", "cozinhar", "comer"] or objetos_mao.has(p): return
	var n: Node3D
	match p:
		"tocar": n = Objetos._desenhar((Objetos.pecas.violao as Array).slice(-5).map(func(o): return o.merged({"t": null}, true)), Color.WHITE); n.transform = Transform3D(Basis(Vector3(-0.35, 0.94, 0), Vector3(0, 0, 1), Vector3(-0.94, -0.35, 0)), Vector3(-0.12, 0.98, 0.2))
		"ler":
			var m = Malha.new()
			for s in [-1, 1]: m.caixa("papel", Vector3(s * 0.075, 0, 0), Vector3(0.15, 0.012, 0.21), 0.003, -1, Transform3D(Basis(Vector3.BACK, s * 0.22), Vector3.ZERO)); m.caixa("cor:b9553a", Vector3(s * 0.078, -0.01, 0), Vector3(0.158, 0.006, 0.222), 0.002, -1, Transform3D(Basis(Vector3.BACK, s * 0.22), Vector3.ZERO))
			n = m.no("livro"); n.transform = Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(0, 1.17, 0.4))
		"pescar": var m = Malha.new(); m.tubo("mad:7a4f35", [Vector3(0, 0.95, 0.3), Vector3(0, 1.4, 0.95), Vector3(0, 1.95, 1.75)], 0.012, 8); m.tubo("papel", [Vector3(0, 1.95, 1.75), Vector3(0, 0.12, 1.95)], 0.002, 4); m.torno("cor:c43d34", [Vector2(0, 0.06), Vector2(0.03, 0.1), Vector2(0, 0.14)], Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.95)), 12); n = m.no("vara")
		"cozinhar":
			var m = Malha.new(); m.torno("grafite", [Vector2(0, 0), Vector2(0.105, 0), Vector2(0.125, 0.05), Vector2(0.119, 0.05), Vector2(0.1, 0.008), Vector2(0, 0.008)], Transform3D.IDENTITY, 28); m.torno("cor:c8662f", [Vector2(0, 0.02), Vector2(0.106, 0.02), Vector2(0, 0.024)], Transform3D.IDENTITY, 24); m.tubo("nogueira", [Vector3(0.115, 0.042, -0.02), Vector3(0.19, 0.06, -0.06), Vector3(0.27, 0.07, -0.11)], 0.012, 8)
			var pan := m.no("panela"); corpo.add_child(pan); pan.top_level = true; objetos_mao["panela"] = pan
			m = Malha.new(); m.tubo("carvalho", [Vector3(0, -0.04, 0), Vector3(0, 0.2, 0)], 0.007, 8); m.torno("carvalho", [Vector2(0, 0), Vector2(0.022, 0.012), Vector2(0.024, 0.04), Vector2(0, 0.062)], Transform3D(Basis.IDENTITY.scaled(Vector3(1, 1, 0.4)), Vector3(0, 0.19, 0)), 14); _segurar(p, m.no("colher"), Transform3D(Basis(Vector3.BACK, -0.35) * Basis(Vector3.RIGHT, -0.5), Vector3(-0.03, 0.085, 0.02))); return
		"comer":
			var m = Malha.new(); m.caixa("cor:d9a35e", Vector3(0, 0.016, 0), Vector3(0.1, 0.022, 0.095), 0.01); m.caixa("folha:7db356", Vector3(0, 0.001, 0), Vector3(0.108, 0.007, 0.102), 0.003); m.caixa("cor:c43d34", Vector3(0, -0.006, 0), Vector3(0.098, 0.008, 0.092), 0.003); m.caixa("cor:d9a35e", Vector3(0, -0.021, 0), Vector3(0.1, 0.022, 0.095), 0.01); _segurar(p, m.no("sanduiche"), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-0.045, 0.12, 0.03))); return
		"martelar": var m = Malha.new(); m.caixa("carvalho", Vector3(0, 0, 0.09), Vector3(0.026, 0.026, 0.3), 0.01); m.caixa("aco", Vector3(0, 0.02, 0.23), Vector3(0.035, 0.11, 0.035), 0.008); n = m.no("martelo"); var b = BoneAttachment3D.new(); b.bone_name = "hand_r"; esq.add_child(b); b.add_child(n); n.position = Vector3(0, 0.08, 0.02); objetos_mao[p] = n; return
	corpo.add_child(n); objetos_mao[p] = n

func _segurar(p: String, n: Node3D, t: Transform3D) -> void: var b = BoneAttachment3D.new(); b.bone_name = "hand_r"; esq.add_child(b); b.add_child(n); n.transform = t; objetos_mao[p] = n

func tocar(n: String, mistura := 0.28, v := 1.0) -> void:
	if n == atual: return
	atual = n; anim.play(n, mistura if n != "LayToIdle" else 0.0, v)
	if n == "LayToIdle": anim.seek(0.0, true); anim.pause()

func posicao(p: Array) -> void:
	var c = int(p[7]); var ja := agora(); var alvo = Vector3(p[1], p[2], p[3]); var dt = ja - t0; var antes: String = pose; presentes[id] = self
	de = rpos; para = alvo; rpara = p[4]; dur = clampf(dt, 0.16, 0.36) * 0.95 + 0.02 if dt < 0.42 else 0.205; t0 = ja
	var longe: bool = de.distance_to(Vector3(alvo.x, de.y, alvo.z)) > 6; var senta: bool = p[5] == "sentar" and antes != "sentar"; var levanta: bool = p[5] != "sentar" and antes == "sentar"
	if novo or longe or c != carro or (p[5] in ["deitar", "banho"]) != (antes in ["deitar", "banho"]):
		de = alvo; rpos = alvo; position = alvo; rotation.y = rpara; vel = Vector3.ZERO; etapa = ""; chega = 0.0; if vida: vida.soltar(); vida.em_pe = 0.0 if p[5] == "sentar" else 1.0
	elif senta or levanta:
		de = alvo; rpos = alvo; saida = position; saida_giro = rotation.y; etapa_t = 0.0; etapa = "recua" if senta else "levanta"
	novo = false; andar = int(p[9]); carro = c; assento = int(p[8]); pose = p[5]; icone = p[6]

## chao(x, z) devolve a altura do piso. Carros cuidam da própria posição.
func passo(dt: float, chao: Callable, eu: bool) -> void:
	tempo += dt; var ps: String = pose if not carro else ("dirigir" if assento == 0 else "carona")
	if not carro: ps = _mover(dt, chao, ps)
	else: tocar(POSES[ps]); anim.speed_scale = 1.0
	_agir(dt, chao, ps); _na_mao(ps if not carro else "")
	pisca -= dt; if vida.piscou: vida.piscou = false; pisca = minf(pisca, 0.0) if pisca > 0.0 else pisca
	if pisca < -0.16: pisca = randf_range(1.6, 5.0)
	var boca: float = maxf(0, sin(tempo * 11) * 0.5 + sin(tempo * 17.3) * 0.4) if falando else absf(sin(tempo * 7.0)) * 0.3 if vida.mastigando else absf(sin(tempo * 13.0)) * 0.6 if vida.rindo else 0.0
	var v = {"piscar": 1.0 if pose == "deitar" else sin(clampf(-pisca / 0.16, 0, 1) * PI), "falar": boca, "sorrir": 1.0 if vida.rindo else 0.75 if pose in ["conversar", "dancar"] and icone != "😤" else clampf((humor - 45) / 60, 0, 0.5), "triste": clampf((38 - humor) / 30, 0, 0.8), "surpresa": 1.0 if vida.surpreso else 0.0}
	for n in ["rosto", "olhos", "cilios", "sobrancelha", "dentes"]:
		var i: MeshInstance3D = malhas[n]; for b in v: var j = i.find_blend_shape_by_name(b); if j >= 0: i.set_blend_shape_value(j, lerpf(i.get_blend_shape_value(j), v[b], 1.0 if b == "piscar" else minf(1, dt * 9)))

## Leva o corpo ao lugar que a rede mandou e escolhe o clipe de base. Devolve a pose que se vê.
func _mover(dt: float, chao: Callable, ps: String) -> String:
	var k = clampf((agora() - t0) / dur, 0, 1); rpos = de.lerp(para, k); var p := rpos; var f = Vector3(sin(rpara), 0, cos(rpara)); var y: float = chao.call(p.x, p.z); var giro: float = rpara; var antes_giro := rotation.y
	if pose == "deitar" or pose == "banho":
		rotation.y = lerp_angle(rotation.y, rpara, 1 - exp(-dt * 11)); vel = Vector3.ZERO; anim.speed_scale = 1.0; vida.andando = 0.0; tocar(POSES[pose])
		if pose == "deitar": position = Vector3(p.x, y + para.y + 0.1, p.z) + f * DEITA.z; position.y += DEITA.y
		else: position = Vector3(p.x, y + para.y, p.z)
		return pose
	var lugar := Vector3(p.x, 0, p.z)
	if etapa == "levanta":                               # primeiro fica de pé, depois segue
		etapa_t += dt; anim.speed_scale = 1.35; tocar("Sitting_Exit", 0.15); vida.em_pe = smoothstep(0.35, 0.75, etapa_t); position.y = lerpf(position.y, chao.call(position.x, position.z), 1 - exp(-dt * 8)); vel = Vector3.ZERO
		if etapa_t > 0.74: etapa = ""; vida.em_pe = 1.0
		return "sentar"
	if pose == "sentar":
		var s = Vector3(p.x, y + para.y - 0.46 * escala, p.z) + f * 0.42 * escala; etapa_t += dt
		if etapa == "recua":                             # vira de costas para o assento com passos curtos
			var u := smoothstep(0.0, 1.0, etapa_t / 0.7); position = Vector3(lerpf(saida.x, s.x, u), lerpf(saida.y, s.y, u), lerpf(saida.z, s.z, u)); rotation.y = lerp_angle(saida_giro, rpara, smoothstep(0.0, 1.0, etapa_t / 0.6)); vida.andando = move_toward(vida.andando, 0.0, dt * 6); anim.speed_scale = 1.0; tocar("Idle", 0.2)
			if etapa_t > 0.66: etapa = "senta"; etapa_t = 0.0
			return "parado"
		position = s; rotation.y = lerp_angle(rotation.y, rpara, 1 - exp(-dt * 11)); vida.andando = 0.0; vel = Vector3.ZERO
		if etapa == "senta":
			anim.speed_scale = 1.2; tocar("Sitting_Enter", 0.2); vida.em_pe = 1.0 - smoothstep(0.3, 0.8, etapa_t); if etapa_t > 1.05: etapa = ""
			return "sentar"
		vida.em_pe = 0.0; anim.speed_scale = 1.0; tocar("Sitting_Idle", 0.3); return "sentar"
	var farto: bool = pose == "usar" and icone == "🥪" and vida.gesto == "come"       # pegou o lanche: afasta e vira para a sala
	if farto: giro -= 2.1
	chega = move_toward(chega, CHEGA.get(icone, 0.0) if pose == "usar" and not farto else 0.0, dt * 0.8); lugar += f * chega
	# mola sem balanço: sai devagar, alcança e para com peso, e faz curva em vez de quina
	var w := 13.0; var aqui := Vector3(position.x, 0, position.z); var n := maxi(1, ceili(dt * 90)); var h := dt / n
	for i in n: vel += ((lugar - aqui) * w * w - vel * 2.0 * w) * h; aqui += vel * h
	position = Vector3(aqui.x, lerpf(position.y, y, 1 - exp(-dt * 14)), aqui.z); var v := vel.length(); vida.em_pe = move_toward(vida.em_pe, 0.0 if pose in CORPO_TODO and vida.andando < 0.5 else 1.0, dt * 4)
	if v > 0.5 and chega < 0.01: giro = atan2(vel.x, vel.z)
	rotation.y = lerp_angle(rotation.y, giro, 1 - exp(-dt * 9)); vida.curva = lerpf(vida.curva, wrapf(rotation.y - antes_giro, -PI, PI) / maxf(dt, 0.001), 1 - exp(-dt * 8))
	var anda := v > (0.3 if atual == "Walk" else 0.45); vida.andando = move_toward(vida.andando, 1.0 if anda else 0.0, dt * 5.5)
	if anda:
		var base := ANDA * escala; var ritmo := clampf(v / (base * 1.42), 0.75, 2.1); vida.passada = clampf(v / (base * ritmo), 0.5, 1.6); tocar("Walk", 0.22); anim.speed_scale = ritmo; return "andar"
	anim.speed_scale = 1.0; tocar("Idle" if pose in ["conversar", "parado", "andar"] or pose == "usar" and (icone in CHEGA or icone in COME) else POSES.get(pose, "Idle"), 0.3); return ps

## Escolhe para onde olhar e qual gesto fazer, conforme a ação e com quem se está.
func _agir(dt: float, chao: Callable, ps: String) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null; var perto: bool = visible and (cam == null or cam.global_position.distance_to(global_position) < 34.0)
	vida.active = perto and pose != "deitar" and not carro; falando = false
	if not vida.active: vida.soltar(); return
	vida.chao = chao.call(position.x, position.z); vida.peso_corpo = clampf(humor / 55.0, 0.0, 1.0)
	var o_que: String = pose + icone; if o_que != foi: foi = o_que; vida.parar(); espera_gesto = randf_range(0.1, 0.5) if pose == "conversar" else randf_range(5.0, 12.0); feito = 0.0; olha_t = 0.0
	feito += dt; espera_gesto -= dt; olha_t -= dt
	if ps == "andar":
		if vida.gesto: vida.parar()
	elif pose == "conversar":
		var par := _par(); var ouve := false
		if par:
			var inicia: bool = icone != "" if (icone == "") != (par.icone == "") else id < par.id; var vez := int(agora() / 3.4 + (id + par.id) * 0.37) % 3
			ouve = (vez == 2) == inicia; if not (icone + par.icone) in ["", "💬", "📜", "🫱"]: ouve = not inicia
			if olha_t <= 0: olha_t = randf_range(0.5, 0.9) if vida.olhar == null or randf() < 0.8 else randf_range(1.5, 3.5); vida.olhar = par.olhos() if ouve or randf() < 0.8 else par.olhos() + Vector3(randf_range(-0.55, 0.55), randf_range(-0.4, 0.4), randf_range(-0.55, 0.55))
			if vida.olhar != null and (vida.olhar as Vector3).distance_to(par.olhos()) < 0.4: vida.olhar = par.olhos()
		falando = not ouve and not vida.rindo
		if vida.livre() and espera_gesto <= 0: var l := Gestos.fala(icone if icone else par.icone if par else "", ouve); vida.fazer(l[randi() % l.size()], randf_range(0.92, 1.12)); espera_gesto = Gestos.LISTA[vida.gesto].dur + (randf_range(0.5, 1.6) if ouve else randf_range(0.0, 0.5))
		return
	elif pose == "usar" and icone in CHEGA or pose == "usar" and icone in COME:
		if feito < 3.4 and chega < CHEGA.get(icone, 0.0) * 0.8: return
		var g := "cozinha" if icone == "🥘" else "abre_geladeira" if icone == "🥪" and feito < 3.4 else "come"
		if vida.gesto != g: vida.fazer(g)
		vida.olhar = global_transform * (Vector3(-0.02, 0.95, 0.45) if g == "cozinha" else Vector3(0.05, 1.05, 0.6) if g == "abre_geladeira" else Vector3(0.1, escala * 1.25, 1.4)); return
	# sem nada para fazer com as mãos: olha em volta, repara em quem passa e às vezes se mexe
	if olha_t <= 0:
		olha_t = randf_range(1.6, 5.0); vida.olhar = null; var r := randf()
		if r < 0.45: for m: Morador in presentes.values(): if m != self and m.visible and m.position.distance_to(position) < 5.0 and randf() < 0.6: vida.olhar = m.olhos(); break
		if vida.olhar == null and r < 0.85 and ps != "andar": vida.olhar = global_transform * Vector3(randf_range(-2.4, 2.4), escala * randf_range(0.9, 1.8), 2.2)
	if pose == "parado" and ps == "parado" and vida.livre() and espera_gesto <= 0 and etapa == "": vida.fazer(Gestos.OCIO[randi() % Gestos.OCIO.size()]); espera_gesto = randf_range(9.0, 20.0)

func olhos() -> Vector3: return vida.onde.Head + global_basis * Vector3(0, 0.05, 0.05) if vida.active and not vida.solto else global_transform * (esq.get_bone_global_pose(esq.find_bone("Head")).origin + Vector3(0, 0.05, 0.05))

## Com quem está conversando: a pessoa mais perto que também conversa.
func _par() -> Morador:
	var r: Morador = null; var d := 2.2
	for m: Morador in presentes.values(): var q := m.position.distance_to(position); if m != self and q < d and m.pose == "conversar" and not m.carro: d = q; r = m
	return r
var DEITA := Vector3(0, 0.1, 0.34)
