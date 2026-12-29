class_name Morador extends Node3D
## Alguém da cidade, com a aparência escolhida e os movimentos que o servidor manda.
const CORPOS := ["Esguio", "Médio", "Robusto"]; const CABELOS := ["Curto", "Black power", "Bagunçado", "Coque", "Comprido", "Careca", "Tranças", "Rabo de cavalo"]; const ROUPAS := ["Camiseta", "Macacão", "Camisa listrada", "Jaqueta", "Social", "Suéter"]; const ACESSORIOS := ["Nada", "Óculos", "Chapéu", "Brincos"]
const BASES := {"Zuleica Prado": 0, "Téo Marimbondo": 1, "Nadir Campos": 0, "Iracy Monteiro": 0, "Dario Nogueira": 1, "Lila Sampaio": 0, "Osvaldo Reis": 1}
const POSES := {"parado": "Idle", "andar": "Walk", "usar": "Interact", "sentar": "Sitting_Idle", "deitar": "LayToIdle", "agachar": "Farm_Harvest", "dancar": "Dance", "tocar": "Tocar", "ler": "Ler", "conversar": "Idle_Talking", "digitar": "Digitar", "martelar": "Martelar", "treinar": "Punch_Jab", "pescar": "Pescar", "banho": "Banho", "nadar": "Jog_Fwd", "dirigir": "Driving", "carona": "Sitting_Idle"}
# textura do conjunto por base e roupa: [arquivo, claridade de cima, claridade de baixo]
const CONJ := [[["female_casualsuit01", 0.31, 0.4], ["male_worksuit01", 0.95, 0.5], ["male_casualsuit03", 0.3, 0.4], ["male_casualsuit05", 0.27, 0.4], ["female_elegantsuit01", 0.3, 0.29]], [["male_casualsuit06", 0.81, 0.4], ["male_worksuit01", 0.95, 0.5], ["male_casualsuit03", 0.3, 0.4], ["male_casualsuit05", 0.27, 0.4], ["male_elegantsuit01", 0.17, 0.16]]]
const FIOS := [["short03", "afro01", "messy", "Hair_bun_brown", "long01", "", "trancas", "ponytail01"], ["short02", "afro01", "short01", "Hair_bun_brown", "long01", "", "trancas", "ponytail01"]]
var id := 0; var nome = ""; var npc = false; var casa = -1; var ap = {}; var corpo: Node3D; var anim: AnimationPlayer; var esq: Skeleton3D; var malhas = {}; var atual = ""; var pose = "parado"; var icone = ""; var carro = 0; var assento = 0
var de := Vector3.ZERO; var para = Vector3.ZERO; var rde = 0.0; var rpara = 0.0; var t0 = 0.0; var dur = 0.2; var alvo_y = 0.0; var novo = true
var pisca := 2.0; var tempo = randf() * 9; var humor = 75.0; var objetos_mao = {}

var fase := "jovem"           # idade; muda o corpo, a pele e a cor do cabelo
var barriga := 0              # gravidez: de 0 a 3
var escala := 1.0             # altura do quadril em relação à de um adulto
var andar := 0                 # em que andar está; 0 é o térreo

func _init() -> void: tempo = randf() * 9

func vestir(a: Dictionary) -> void:
	ap = a.duplicate(); if not ap.has("base"): ap["base"] = BASES.get(nome, id % 2)
	fase = ap.get("fase", fase)
	if corpo: corpo.queue_free(); objetos_mao.clear()
	malhas.clear(); atual = ""; var b = int(ap.base) if fase != "bebe" else 0; var r = int(ap.roupa) if fase != "bebe" or int(ap.roupa) != 4 else 0   # não há roupa social de bebê
	corpo = (load("res://arte/pessoas/corpo_%d%s.glb" % [b, fase if fase in ["bebe", "crianca", "adolescente", "idoso"] else str(int(ap.corpo))]) as PackedScene).instantiate(); add_child(corpo); anim = corpo.find_child("AnimationPlayer", true, false); esq = corpo.find_child("Skeleton3D", true, false); escala = esq.get_bone_global_rest(esq.find_bone("pelvis")).origin.y / 0.9
	var mostra = ["rosto", "olhos", "cilios", "sobrancelha", "dentes", "pele_%d" % r, "cima_%d" % r, "baixo_%d" % r, "sapato_%d" % r, "cabelo_%d" % int(ap.cabelo)]
	if int(ap.get("acess", 0)) == 2: mostra.append("chapeu")
	for i: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
		var n = String(i.name)
		if not n in mostra: i.queue_free(); continue
		malhas[n] = i; i.material_override = _material(n.get_slice("_", 0), b, r)
	Rosto.ajustar(malhas, corpo.scene_file_path); Rosto.feicoes(malhas, int(ap.get("rosto", String(nome).hash() % 10000)), ap.get("genes", [])); Barriga.por(malhas, esq, corpo.scene_file_path, barriga)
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
	for k in objetos_mao: objetos_mao[k].visible = k == p
	if not p in ["tocar", "ler", "pescar", "martelar"] or objetos_mao.has(p): return
	var n: Node3D
	match p:
		"tocar": n = Objetos._desenhar((Objetos.pecas.violao as Array).slice(-5).map(func(o): return o.merged({"t": null}, true)), Color.WHITE); n.transform = Transform3D(Basis(Vector3(-0.35, 0.94, 0), Vector3(0, 0, 1), Vector3(-0.94, -0.35, 0)), Vector3(-0.12, 0.98, 0.2))
		"ler":
			var m = Malha.new()
			for s in [-1, 1]: m.caixa("papel", Vector3(s * 0.075, 0, 0), Vector3(0.15, 0.012, 0.21), 0.003, -1, Transform3D(Basis(Vector3.BACK, s * 0.22), Vector3.ZERO)); m.caixa("cor:b9553a", Vector3(s * 0.078, -0.01, 0), Vector3(0.158, 0.006, 0.222), 0.002, -1, Transform3D(Basis(Vector3.BACK, s * 0.22), Vector3.ZERO))
			n = m.no("livro"); n.transform = Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(0, 1.17, 0.4))
		"pescar": var m = Malha.new(); m.tubo("mad:7a4f35", [Vector3(0, 0.95, 0.3), Vector3(0, 1.4, 0.95), Vector3(0, 1.95, 1.75)], 0.012, 8); m.tubo("papel", [Vector3(0, 1.95, 1.75), Vector3(0, 0.12, 1.95)], 0.002, 4); m.torno("cor:c43d34", [Vector2(0, 0.06), Vector2(0.03, 0.1), Vector2(0, 0.14)], Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.95)), 12); n = m.no("vara")
		"martelar": var m = Malha.new(); m.caixa("carvalho", Vector3(0, 0, 0.09), Vector3(0.026, 0.026, 0.3), 0.01); m.caixa("aco", Vector3(0, 0.02, 0.23), Vector3(0.035, 0.11, 0.035), 0.008); n = m.no("martelo"); var b = BoneAttachment3D.new(); b.bone_name = "hand_r"; esq.add_child(b); b.add_child(n); n.position = Vector3(0, 0.08, 0.02); objetos_mao[p] = n; return
	corpo.add_child(n); objetos_mao[p] = n

func tocar(n: String, mistura := 0.28, v := 1.0) -> void:
	if n == atual: return
	atual = n; anim.play(n, mistura if n != "LayToIdle" else 0.0, v)
	if n == "LayToIdle": anim.seek(0.0, true); anim.pause()

func posicao(p: Array) -> void:
	var c = int(p[7]); var agora = Time.get_ticks_msec() / 1000.0; var alvo = Vector3(p[1], p[2], p[3]); var dt = agora - t0
	de = position; rde = rotation.y; para = alvo; rpara = p[4]; dur = clampf(dt, 0.16, 0.36) * 0.95 + 0.02 if dt < 0.42 else 0.205; t0 = agora
	if novo or de.distance_to(Vector3(alvo.x, de.y, alvo.z)) > 6 or c != carro or (p[5] in ["sentar", "deitar", "banho"]) != (pose in ["sentar", "deitar", "banho"]): de = alvo; position = alvo; rotation.y = rpara; rde = rpara; novo = false
	andar = int(p[9]); carro = c; assento = int(p[8]); pose = p[5]; icone = p[6]

## chao(x, z) devolve a altura do piso. Carros cuidam da própria posição.
func passo(dt: float, chao: Callable, eu: bool) -> void:
	tempo += dt
	if not carro:
		var k = clampf((Time.get_ticks_msec() / 1000.0 - t0) / dur, 0, 1); var p = de.lerp(para, k); rotation.y = lerp_angle(rotation.y, rpara, 1 - exp(-dt * 11))
		var f = Vector3(sin(rpara), 0, cos(rpara)); var y: float = chao.call(p.x, p.z)
		match pose:
			"sentar": position = Vector3(p.x, y + para.y - 0.46 * escala, p.z) + f * 0.42 * escala
			"deitar": position = Vector3(p.x, y + para.y + 0.1, p.z) + f * DEITA.z; position.y += DEITA.y
			"nadar": position = Vector3(p.x, lerpf(position.y, -1.08 * escala + sin(tempo * 2.2) * 0.04, 1 - exp(-dt * 5)), p.z) - Vector3(sin(rotation.y), 0, cos(rotation.y)) * 0.3
			_: position = Vector3(p.x, lerpf(position.y, y + (para.y if pose == "banho" else 0.0), 1 - exp(-dt * 14)), p.z)
	rotation.x = lerp_angle(rotation.x, 0.3 if pose == "nadar" and not carro else 0.0, 1 - exp(-dt * 6))
	var ps = pose if not carro else ("dirigir" if assento == 0 else "carona"); tocar(POSES.get(ps, "Idle"), 0.28, minf(1.75 / escala, 3.2) if ps == "andar" else 0.45 if ps == "nadar" else 1.0); _na_mao(ps if not carro else "")
	pisca -= dt; if pisca < -0.16: pisca = randf_range(1.6, 5.0)
	var v = {"piscar": 1.0 if pose == "deitar" else sin(clampf(-pisca / 0.16, 0, 1) * PI), "falar": maxf(0, sin(tempo * 11) * 0.5 + sin(tempo * 17.3) * 0.4) if pose == "conversar" else 0.0, "sorrir": 0.75 if pose in ["conversar", "dancar"] else clampf((humor - 45) / 60, 0, 0.5), "triste": clampf((38 - humor) / 30, 0, 0.8), "surpresa": 0.0}
	for n in ["rosto", "olhos", "cilios", "sobrancelha", "dentes"]:
		var i: MeshInstance3D = malhas[n]; for b in v: var j = i.find_blend_shape_by_name(b); if j >= 0: i.set_blend_shape_value(j, lerpf(i.get_blend_shape_value(j), v[b], 1.0 if b == "piscar" else minf(1, dt * 9)))
var DEITA := Vector3(0, 0.1, 0.34)
