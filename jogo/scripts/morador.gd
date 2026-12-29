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

# movimento: a rede diz onde a pessoa está, e o corpo vai atrás com peso, sem teleporte
const ANDA := 0.87              # metros por segundo que o clipe Walk percorre em um adulto
const CHEGA := {"🥘": 0.48, "🥪": 0.35}      # quanto chega perto do móvel para a mão alcançar
const CORPO_TODO := ["dancar", "agachar", "treinar"]      # clipes que já mexem pernas e tronco
const FAZ := {"🧹": "varre", "💧": "rega", "☕": "cafe"}      # em pé, sem móvel, com a ferramenta na mão
const COME := ["🥪", "🍛", "🍉", "🌽"]
static var relogio := -1.0       # relógio dos ensaios gravados; no jogo vale o do computador
static func agora() -> float: return relogio if relogio >= 0 else Time.get_ticks_msec() / 1000.0
static var presentes := {}       # todos que estão na cidade, para saber com quem se conversa
var vida: Animador; var rpos := Vector3.ZERO; var vel := Vector3.ZERO; var etapa := ""; var etapa_t := 0.0; var saida := Vector3.ZERO; var saida_giro := 0.0; var chega := 0.0
var foi := ""; var espera_gesto := 0.0; var olha_t := 0.0; var falou_com: Morador; var reagi := ""; var ultimo := ""; var cumprimentei := {}; var falando := false; var tom := ""; var feito := 0.0

# momentos a dois: quem começou guarda com quem está e há quanto tempo; o outro segue o relógio dele
var junto: Morador; var junto_t := 0.0; var com: Morador; var inicia := false; var parte := ""; var junto_k := 0.0; var perto_k := 0.66; var lado_k := 0.0; var solta_t := 0.0; var junto_em := Vector3.ZERO; var beijando := 0.0
var cama_lado := 1.0; var cama_dur := 0.7; var cama_passos: Array[Vector3] = []; var cama_em := Vector3.ZERO; var cama_giro := 0.0; var vira_t := 0.0

func _init() -> void: tempo = randf() * 9
func _exit_tree() -> void: if presentes.get(id) == self: presentes.erase(id)

func vestir(a: Dictionary) -> void:
	ap = a.duplicate(); if not ap.has("base"): ap["base"] = BASES.get(nome, id % 2)
	fase = ap.get("fase", fase)
	if corpo: corpo.queue_free(); objetos_mao.clear()
	malhas.clear(); atual = ""; var b = int(ap.base) if fase != "bebe" else 0; var r = int(ap.roupa) if fase != "bebe" or int(ap.roupa) != 4 else 0   # não há roupa social de bebê
	corpo = (load("res://arte/pessoas/corpo_%d%s.glb" % [b, fase if fase in ["bebe", "crianca", "adolescente", "idoso"] else str(int(ap.corpo))]) as PackedScene).instantiate(); add_child(corpo); anim = corpo.find_child("AnimationPlayer", true, false); esq = corpo.find_child("Skeleton3D", true, false); escala = esq.get_bone_global_rest(esq.find_bone("pelvis")).origin.y / 0.9; vida = Animador.new().preparar(esq, escala, id + 1); vida.temperar(_jeitos())
	var mostra = ["rosto", "olhos", "cilios", "sobrancelha", "dentes", "pele_%d" % r, "cima_%d" % r, "baixo_%d" % r, "sapato_%d" % r, "cabelo_%d" % int(ap.cabelo)]
	if int(ap.get("acess", 0)) == 2: mostra.append("chapeu")
	for i: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
		var n = String(i.name)
		if not n in mostra: i.queue_free(); continue
		malhas[n] = i; i.material_override = _material(n.get_slice("_", 0), b, r)
	Rosto.ajustar(malhas, corpo.scene_file_path); Rosto.feicoes(malhas, int(ap.get("rosto", String(nome).hash() % 10000)), ap.get("genes", [])); Barriga.por(malhas, esq, corpo.scene_file_path, barriga)
	vida.molde = Volume.medir("%s %d %d" % [corpo.scene_file_path, r, barriga], esq, malhas)
	_acessorio()
	for n in ["Interact", "Farm_Harvest", "Punch_Jab"]: anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	tocar("Idle", 0.0)

## Traços escolhidos na criação, mais o que vem com a idade. Quem não informa traços ganha dois, sempre os mesmos.
var tracos := []
func _jeitos() -> Array: var t: Array = tracos if tracos else [Animador.JEITOS.keys()[id * 7 % 8], Animador.JEITOS.keys()[(id * 7 + 1 + id * 3 % 7) % 8]]; return t + [fase]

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
	if p == "usar": p = "cozinhar" if vida.gesto == "cozinha" else vida.gesto if vida.gesto in FAZ.values() else "comer" if vida.gesto == "come" or vida.gesto == "abre_geladeira" and vida.gesto_t > 1.5 else ""
	if vida: vida.maos_livres = not p in ["tocar", "ler", "pescar", "martelar", "cozinhar", "comer", "varre", "rega", "cafe"]
	if vida: vida.depois = _ferramenta.bind(p) if p in FAZ.values() else Callable(); if p == "": vida.punhos[1] = Vector3.ZERO
	for k in objetos_mao: objetos_mao[k].visible = k == p or k == "agua" and p == "rega" and objetos_mao.agua.visible
	if p == "cozinhar" and objetos_mao.has("panela"): objetos_mao.panela.visible = true; objetos_mao.panela.global_transform = Transform3D(Basis(Vector3.UP, rpara), Vector3(para.x + sin(rpara) * 0.9, vida.chao + 0.905, para.z + cos(rpara) * 0.9))
	if p == "cozinhar" and objetos_mao.has(p):           # a ponta da colher vai para a panela e, na hora de provar, para a boca
		var c: Node3D = objetos_mao[p]; var prova: float = smoothstep(5.5, 6.1, vida.gesto_t) * (1.0 - smoothstep(7.1, 7.8, vida.gesto_t)); var y: Vector3 = (objetos_mao.panela.global_position + Vector3(0, 0.03, 0)).lerp(olhos() + global_basis * Vector3(0, -0.1, 0.06), prova) - c.global_position
		y = y.normalized(); var x: Vector3 = y.cross(global_basis.z).normalized(); c.global_basis = Basis(x, y, x.cross(y))
	if not p in ["tocar", "ler", "pescar", "martelar", "cozinhar", "comer", "varre", "rega", "cafe"] or objetos_mao.has(p): return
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
		"varre":                                          # a origem fica no chão, na ponta das cerdas
			var m = Malha.new(); m.tubo("carvalho", [Vector3(0, 0.2, 0), Vector3(0, 1.42, 0)], 0.012, 10); m.caixa("cor:b9553a", Vector3(0, 0.19, 0), Vector3(0.3, 0.05, 0.05), 0.012); m.caixa("cor:a87f3c", Vector3(0, 0.085, 0), Vector3(0.32, 0.17, 0.055), 0.01); n = m.no("vassoura"); n.top_level = true
		"rega":                                           # a origem fica na alça, onde a mão segura
			var m = Malha.new(); m.torno("cor:3f7467", [Vector2(0, -0.27), Vector2(0.085, -0.27), Vector2(0.09, -0.26), Vector2(0.08, -0.09), Vector2(0.06, -0.08), Vector2(0, -0.08)], Transform3D.IDENTITY, 24)
			m.tubo("cor:3f7467", [Vector3(0, -0.23, 0.075), Vector3(0, -0.15, 0.2), Vector3(0, -0.06, 0.29)], 0.013, 10); m.torno("cor:3f7467", [Vector2(0, 0), Vector2(0.014, 0), Vector2(0.036, 0.035), Vector2(0, 0.04)], Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(0, -0.065, 0.285)), 16)
			m.tubo("cor:3f7467", [Vector3(0, -0.09, 0.07), Vector3(0, -0.01, 0.055), Vector3(0, 0, 0), Vector3(0, -0.02, -0.06), Vector3(0, -0.14, -0.085)], 0.009, 8); n = m.no("regador"); n.top_level = true
			var a = Malha.new(); for i in 7: var x := (i - 3) * 0.011; a.tubo("vidro", [Vector3(x, 0, 0), Vector3(x * 1.6, -0.1, 0.07), Vector3(x * 2.4, -0.32, 0.12), Vector3(x * 3.0, -0.62, 0.15)], 0.0022, 5)
			var agua: Node3D = a.no("agua"); corpo.add_child(agua); agua.top_level = true; objetos_mao["agua"] = agua
		"cafe": var m = Malha.new(); m.torno("cor:f3ead8", [Vector2(0, -0.045), Vector2(0.028, -0.045), Vector2(0.037, 0.0), Vector2(0.039, 0.045), Vector2(0.035, 0.045), Vector2(0.032, 0.0), Vector2(0, -0.036)], Transform3D.IDENTITY, 24); m.torno("cor:4a2b1b", [Vector2(0, 0.03), Vector2(0.034, 0.03), Vector2(0, 0.031)], Transform3D.IDENTITY, 20); n = m.no("xicara"); n.top_level = true
	corpo.add_child(n); objetos_mao[p] = n

## O cabo manda e as duas mãos vão atrás: assim nenhuma solta dele. Vai arrastando no chão e volta no ar.
var cabo := Transform3D.IDENTITY; var pega_em := [Vector3.ZERO, Vector3.ZERO]
func _varrer(dt: float) -> void:
	var u := fmod(vida.gesto_t, 1.7) / 0.85; var ida := smoothstep(0.0, 1.0, u) if u < 1.0 else 1.0 - smoothstep(1.0, 2.0, u); var ar := sin(PI * (u - 1.0)) if u > 1.0 else 0.0
	var eu := Transform3D(Basis(Vector3.UP, rotation.y), Vector3(global_position.x, vida.chao, global_position.z)); var e := escala
	var pe := eu * Vector3(lerpf(0.24, -0.18, ida) * e, 0.07 * ar, 0.56 * e); var alto := eu * Vector3(lerpf(0.02, -0.01, ida) * e, (1.14 + 0.03 * ar) * e, 0.32 * e)
	var eixo := (alto - pe).normalized(); var x := eixo.cross(eu.basis.z).normalized(); cabo = Transform3D(Basis(x, eixo, x.cross(eixo)), pe)
	vida.fecha_ombros = 0.22
	for i in 2:
		var s: float = Animador.LADOS[i]; var meta: Vector3 = alto - eixo * (0.22 * e if i == 0 else 0.0)
		if vida.punhos[i] != Vector3.ZERO: pega_em[i] = (pega_em[i] as Vector3).lerp(eu.basis.inverse() * (vida.punhos[i] - vida.onde["hand_" + "lr"[i]]), 1.0 - exp(-dt * 12.0))      # do pulso ao meio da mão fechada
		vida.alvos[i] = {"p": meta - eu.basis * (pega_em[i] as Vector3), "palma": eu.basis * Vector3(-s * 0.55, 0, -0.8), "rumo": eu.basis * Vector3(-s * 0.8, 0.1, 0.0), "polo": Vector3(0.8 * s, -0.8, -0.1), "dedos": Vector3(1.35, 1.4, 0.7), "firme": 9.0}

## Leva a borda da xícara até a boca, onde ela estiver neste corpo.
func _beber(dt: float) -> void:
	var f := smoothstep(1.7, 2.6, vida.gesto_t) * (1.0 - smoothstep(3.6, 4.4, vida.gesto_t)); if f <= 0.0: pega_em[1] = Vector3.ZERO; return
	var eu := Basis(Vector3.UP, rotation.y); if vida.punhos[1] != Vector3.ZERO: pega_em[1] = (pega_em[1] as Vector3).lerp(eu.inverse() * (vida.punhos[1] - vida.onde.hand_r), 1.0 - exp(-dt * 12.0))
	var perto_boca: Vector3 = vida.boca + eu * Vector3(0, -0.03, 0.068); var embaixo := Vector3(global_position.x, vida.peito.origin.y + 0.03 * escala, global_position.z) + eu * Vector3(-0.1, 0, 0.23) * escala
	vida.alvos[1] = {"p": embaixo.lerp(perto_boca, f) - eu * (pega_em[1] as Vector3), "palma": eu * Vector3(0.8, -0.1, -0.6), "polo": Vector3(-0.6, -1.0, 0.1), "dedos": Vector3(0.85, 0.95, 0.45), "firme": 5.0}

## Vassoura, regador e xícara seguem as mãos a cada quadro, sem herdar o balanço do pulso.
func _ferramenta(p: String) -> void:
	if not p in FAZ.values() or not objetos_mao.has(p): return
	if vida.solto or vida.punhos[1] == Vector3.ZERO: objetos_mao[p].visible = false; return
	var n: Node3D = objetos_mao[p]; var d: Vector3 = vida.punhos[1]; var frente := Basis(Vector3.UP, rotation.y)
	match p:
		"varre":
			# a ponta fica no chão e o cabo passa entre as duas mãos, onde elas chegaram de verdade
			var pe := cabo.origin; var r := d - pe; var l: Vector3 = vida.punhos[0] - pe; var eixo := (r.normalized() + l.normalized()).normalized(); if eixo.angle_to(cabo.basis.y) > 0.12: eixo = cabo.basis.y.slerp(eixo, 0.12 / eixo.angle_to(cabo.basis.y))
			var x := eixo.cross(frente.z).normalized(); n.global_transform = Transform3D(Basis(x, eixo, x.cross(eixo)), pe)
		"rega":
			var f := smoothstep(0.5, 1.2, vida.gesto_t) * (1.0 - smoothstep(4.3, 4.9, vida.gesto_t)); n.global_transform = Transform3D(frente * Basis(Vector3.RIGHT, 0.62 * f), d)
			objetos_mao.agua.visible = f > 0.75; objetos_mao.agua.global_transform = Transform3D(frente, n.global_transform * Vector3(0, -0.04, 0.32))
		"cafe":
			var f := smoothstep(2.1, 2.8, vida.gesto_t) * (1.0 - smoothstep(3.5, 4.0, vida.gesto_t)); n.global_transform = Transform3D(frente * Basis(Vector3.RIGHT, -0.75 * f), d)

func _segurar(p: String, n: Node3D, t: Transform3D) -> void: var b = BoneAttachment3D.new(); b.bone_name = "hand_r"; esq.add_child(b); b.add_child(n); n.transform = t; objetos_mao[p] = n

func tocar(n: String, mistura := 0.28, v := 1.0) -> void:
	if n == atual: return
	atual = n; if n != "LayToIdle": anim.play(n, mistura, v); return
	anim.play(n, mistura if mistura > 0.5 else 0.0, 0.0); anim.seek(0.0, mistura <= 0.5)      # só o primeiro quadro, deitado

func posicao(p: Array) -> void:
	var c = int(p[7]); var ja := agora(); var alvo = Vector3(p[1], p[2], p[3]); var dt = ja - t0; var antes: String = pose; var para_y: float = para.y; presentes[id] = self
	de = rpos; para = alvo; rpara = p[4]; dur = clampf(dt, 0.16, 0.36) * 0.95 + 0.02 if dt < 0.42 else 0.205; t0 = ja
	var longe: bool = de.distance_to(Vector3(alvo.x, de.y, alvo.z)) > 6; var senta: bool = p[5] == "sentar" and antes != "sentar"; var levanta: bool = p[5] != "sentar" and antes == "sentar"
	var deita: bool = _cama(p[5], p[6], alvo.y); var deitava := _cama(antes, icone, para_y)
	if not novo and not longe and c == carro and deita != deitava and not "banho" in [antes, p[5]] and Vector2(position.x - alvo.x, position.z - alvo.z).length() < 3.0 + 3.0 * float(deitava):
		var foi_cama: bool = etapa != "cama_vai"; de = alvo; rpos = alvo; saida = position; saida_giro = rotation.y; etapa_t = 0.0; vel = Vector3.ZERO
		if deita: var l: float = (Basis(Vector3.UP, -float(p[4])) * (position - alvo)).x; cama_lado = 1.0 if (l > 0) == (absf(l) < 1.1) else -1.0; etapa = "cama_vai"; cama_em = alvo; cama_giro = p[4]; _caminho_cama()
		elif foi_cama: etapa = "acorda"; var l: float = (Basis(Vector3.UP, -cama_giro) * (alvo - cama_em)).x; cama_lado = 1.0 if (l > 0) == (absf(l) < 1.1) else -1.0
		else: etapa = ""
	elif novo or longe or c != carro or (p[5] in ["deitar", "banho"]) != (antes in ["deitar", "banho"]):
		de = alvo; rpos = alvo; position = alvo; rotation.y = rpara; vel = Vector3.ZERO; etapa = ""; chega = 0.0; if vida: vida.soltar(); vida.em_pe = 0.0 if p[5] in ["sentar", "deitar"] else 1.0; vida.deitado = 1.0 if p[5] == "deitar" else 0.0
	elif senta or levanta:
		de = alvo; rpos = alvo; saida = position; saida_giro = rotation.y; etapa_t = 0.0; etapa = "recua" if senta else "levanta"
	novo = false; andar = int(p[9]); carro = c; assento = int(p[8]); pose = p[5]; icone = p[6]

## Só cama e rede têm altura; na maca da clínica a pessoa fica onde o servidor manda.
func _cama(p: String, i: String, y: float) -> bool: return p == "deitar" and i in ["💤", "😪"] and y > 0.3 and fase != "bebe"
## Onde ficam os pés de quem está sentado na beira da cama.
func _beira(p: Vector3, r: float) -> Vector3: var b := Basis(Vector3.UP, r) * Vector3(cama_lado * (0.26 + 0.42 * escala), 0, DEITA.z - 0.12); return Vector3(p.x + b.x, 0, p.z + b.z)

## Dá a volta pelos pés da cama quando a beira livre fica do outro lado.
func _caminho_cama() -> void:
	var g := Basis(Vector3.UP, cama_giro); var o := Vector3(cama_em.x, 0, cama_em.z); var a := Vector3(saida.x, 0, saida.z); var fim := _beira(cama_em, cama_giro); var l := g.inverse() * (a - o); cama_passos = [a]
	var pe := 1.32
	if l.x * cama_lado < -0.6: cama_passos.append(o + g * Vector3(l.x, 0, pe)); cama_passos.append(o + g * Vector3(cama_lado * 0.8, 0, pe))
	elif l.x * cama_lado < 0.6 and l.z > 0.0: cama_passos.append(o + g * Vector3(cama_lado * 0.8, 0, maxf(l.z, pe)))
	cama_passos.append(fim); cama_dur = 0.0; for i in cama_passos.size() - 1: cama_dur += cama_passos[i].distance_to(cama_passos[i + 1])

## chao(x, z) devolve a altura do piso. Carros cuidam da própria posição.
func passo(dt: float, chao: Callable, eu: bool) -> void:
	tempo += dt; var ps: String = pose if not carro else ("dirigir" if assento == 0 else "carona")
	_cenario(dt)
	if not carro: ps = _mover(dt, chao, ps)
	else: tocar(POSES[ps]); anim.speed_scale = 1.0
	_agir(dt, chao, ps); _na_mao(ps if not carro else "")
	pisca -= dt; if vida.piscou: vida.piscou = false; pisca = minf(pisca, 0.0) if pisca > 0.0 else pisca
	if pisca < -0.16: pisca = randf_range(1.6, 5.0)
	# o rosto soma o estado de espírito, o que o gesto pede e a voz
	var f: Dictionary = vida.rosto if vida.active else {}; var feliz := clampf((humor - 40.0) / 70.0, 0.0, 0.6); var magoa: bool = pose == "conversar" and tom in ["💔", "😤"]; var riso := 0.5 + 0.5 * absf(sin(tempo * 13.0)) if vida.rindo and vida.active else 1.0
	var boca: float = maxf(vida.voz * 0.85 if vida.active else 0.0, f.get("boca", 0.0) * riso); if vida.mastigando: boca = absf(sin(tempo * 7.0)) * 0.3
	var fecha := sin(clampf(-pisca / 0.16, 0, 1) * PI); if pose == "deitar" and vida.deitado > 0.6 or beijando > 0.5: fecha = 1.0
	var v = {"piscar": maxf(fecha, f.get("piscar", 0.0)), "falar": boca, "sorrir": clampf(maxf(f.get("sorrir", 0.0), 0.0 if magoa else feliz + (0.25 if pose in ["conversar", "dancar"] or parte else 0.0)), 0.0, 1.0), "triste": clampf(maxf(f.get("triste", 0.0), 0.7 if tom == "💔" and pose == "conversar" else (38.0 - humor) / 30.0), 0.0, 1.0), "surpresa": clampf(f.get("surpresa", 0.0) + (vida.enfase * 0.35 if vida.falando else 0.0), 0.0, 1.0)}
	for n in ["rosto", "olhos", "cilios", "sobrancelha", "dentes"]:
		var i: MeshInstance3D = malhas[n]; for b in v: var j = i.find_blend_shape_by_name(b); if j >= 0: i.set_blend_shape_value(j, lerpf(i.get_blend_shape_value(j), v[b], 1.0 if b == "piscar" else minf(1, dt * (22 if b == "falar" else 11))))

## Leva o corpo ao lugar que a rede mandou e escolhe o clipe de base. Devolve a pose que se vê.
func _mover(dt: float, chao: Callable, ps: String) -> String:
	var k = clampf((agora() - t0) / dur, 0, 1); rpos = de.lerp(para, k); var p := rpos; var f = Vector3(sin(rpara), 0, cos(rpara)); var y: float = chao.call(p.x, p.z); var giro: float = rpara; var antes_giro := rotation.y
	if etapa in ["cama_vai", "cama_senta", "cama_deita", "acorda"]: return _na_cama(dt, p, y)
	vida.deitado = 1.0 if pose == "deitar" else 0.0
	rotation.x = lerp_angle(rotation.x, 0.3 if pose == "nadar" else 0.0, 1 - exp(-dt * 6))
	if pose == "nadar":                                  # de barriga na água, com as braçadas do clipe
		vel = Vector3.ZERO; vida.andando = 0.0; vida.em_pe = 0.0; rotation.y = lerp_angle(rotation.y, rpara, 1 - exp(-dt * 11)); anim.speed_scale = 1.0; tocar(POSES[pose], 0.28, 0.45)
		position = Vector3(p.x, lerpf(position.y, -1.08 * escala + sin(tempo * 2.2) * 0.04, 1 - exp(-dt * 5)), p.z) - Vector3(sin(rotation.y), 0, cos(rotation.y)) * 0.3; return pose
	if pose == "deitar" or pose == "banho":
		rotation.y = lerp_angle(rotation.y, rpara, 1 - exp(-dt * 11)); vel = Vector3.ZERO; anim.speed_scale = 1.0; vida.andando = 0.0; tocar(POSES[pose])
		if pose == "deitar": position = Vector3(p.x, y + para.y + 0.1, p.z) + f * DEITA.z; position.y += DEITA.y; vida.em_pe = 0.0; cama_em = p; cama_em.y = para.y; cama_giro = rpara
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
	if junto_k > 0.0:                                    # dois passos até a outra pessoa; o lugar no servidor não muda
		lugar = lugar.lerp(junto_em, smoothstep(0.0, 1.0, junto_k)); if com: giro = atan2(com.position.x - position.x, com.position.z - position.z) if parte == "" else atan2(com.rpos.x - rpos.x, com.rpos.z - rpos.z)
	# mola sem balanço: sai devagar, alcança e para com peso, e faz curva em vez de quina
	var w := 13.0; var aqui := Vector3(position.x, 0, position.z); var n := maxi(1, ceili(dt * 90)); var h := dt / n
	for i in n: vel += ((lugar - aqui) * w * w - vel * 2.0 * w) * h; vel = vel.limit_length(4.4); aqui += vel * h
	position = Vector3(aqui.x, lerpf(position.y, y, 1 - exp(-dt * 14)), aqui.z); var v := vel.length(); vida.em_pe = move_toward(vida.em_pe, 0.0 if pose in CORPO_TODO and vida.andando < 0.5 else 1.0, dt * 4)
	if v > 0.5 and chega < 0.01 and solta_t <= 0.0: giro = atan2(vel.x, vel.z)
	rotation.y = lerp_angle(rotation.y, giro, 1 - exp(-dt * 9)); vida.curva = lerpf(vida.curva, wrapf(rotation.y - antes_giro, -PI, PI) / maxf(dt, 0.001), 1 - exp(-dt * 8))
	var anda := v > (0.3 if atual == "Walk" else 0.45) and solta_t <= 0.0; vida.andando = move_toward(vida.andando, 1.0 if anda else 0.0, dt * 5.5)
	if anda:
		var base := ANDA * escala; var ritmo := clampf(v / (base * 1.42), 0.75, 2.1); vida.passada = clampf(v / (base * ritmo), 0.5, 1.6); tocar("Walk", 0.22); anim.speed_scale = ritmo; return "andar"
	anim.speed_scale = 1.0; tocar("Idle" if pose in ["conversar", "parado", "andar"] or pose == "usar" and (icone in CHEGA or icone in COME or icone in FAZ) else POSES.get(pose, "Idle"), 0.3); return ps

## Vai até a beira, senta, gira as pernas para cima e deita. Para levantar, o caminho contrário.
func _na_cama(dt: float, p: Vector3, y: float) -> String:
	etapa_t += dt; vel = Vector3.ZERO; p = cama_em; var fora: float = cama_giro + cama_lado * PI / 2; var alto := cama_em.y
	var b := _beira(p, cama_giro); var sentado := Vector3(b.x, y + alto - 0.51 * escala, b.z); var leito := Vector3(p.x, y + alto + 0.1 + DEITA.y, p.z) + Vector3(sin(cama_giro), 0, cos(cama_giro)) * DEITA.z
	match etapa:
		"cama_vai":
			var v := 1.7; var resta: float = etapa_t * v; var k := 0; vida.em_pe = 1.0
			while k < cama_passos.size() - 2 and resta > cama_passos[k].distance_to(cama_passos[k + 1]): resta -= cama_passos[k].distance_to(cama_passos[k + 1]); k += 1
			var q := cama_passos[k].move_toward(cama_passos[k + 1], resta); var falta: float = cama_dur - etapa_t * v; var anda := falta > 0.35 and cama_dur > 0.7
			position = Vector3(lerpf(position.x, q.x, 1 - exp(-dt * 12)), y, lerpf(position.z, q.z, 1 - exp(-dt * 12))); var rumo := cama_passos[k + 1] - cama_passos[k]
			rotation.y = lerp_angle(rotation.y, atan2(rumo.x, rumo.z) if anda else fora, 1 - exp(-dt * 9)); vida.andando = move_toward(vida.andando, 1.0 if anda else 0.0, dt * 5.5); vida.passada = 1.0; anim.speed_scale = v / (ANDA * escala) if anda else 1.0; tocar("Walk" if anda else "Idle", 0.2)
			if falta < -0.5: etapa = "cama_senta"; etapa_t = 0.0
			return "andar" if anda else "parado"
		"cama_senta":
			position = Vector3(b.x, lerpf(y, sentado.y, smoothstep(0.2, 0.8, etapa_t)), b.z); rotation.y = lerp_angle(rotation.y, fora, 1 - exp(-dt * 11)); anim.speed_scale = 1.2; tocar("Sitting_Enter", 0.2); vida.em_pe = 1.0 - smoothstep(0.3, 0.8, etapa_t); if etapa_t > 1.0: etapa = "cama_deita"; etapa_t = 0.0
			return "sentar"
		"cama_deita":
			var u := smoothstep(0.0, 1.0, etapa_t / 1.3); position = sentado.lerp(leito, u); rotation.y = lerp_angle(fora, cama_giro, u); vida.deitado = u; vida.em_pe = 0.0; anim.speed_scale = 1.0; tocar("LayToIdle", 1.1); if etapa_t >= 1.3: etapa = ""
			return "deitar"
	# acordar: gira para a beira e fica sentado; daí em diante é o mesmo levantar da cadeira
	var w := smoothstep(0.0, 1.0, etapa_t / 0.95); position = saida.lerp(sentado, w); rotation.y = lerp_angle(saida_giro, fora, w); vida.deitado = minf(vida.deitado, 1.0 - w); vida.em_pe = 0.0; anim.speed_scale = 1.0; tocar("Sitting_Idle", 0.85)
	if etapa_t >= 0.95: etapa = "levanta"; etapa_t = 0.0
	return "sentar"

## Descobre se há um momento a dois e em que parte ele está. Só começa quando a outra pessoa também parou para isso:
## quem ainda espera a resposta de outro jogador fica apenas em pose de conversa.
func _cenario(dt: float) -> void:
	var antes := parte; parte = ""; inicia = false; var par: Morador = null; solta_t = maxf(0.0, solta_t - dt)
	if pose == "conversar" and not carro and fase != "bebe":
		if cenas and Gestos.CENAS.has(icone):
			if not is_instance_valid(junto) or junto.pose != "conversar" or junto.is_queued_for_deletion(): junto = null
			if junto == null:
				var q := _par(); if q and q.icone == "" and q.fase != "bebe" and absf(wrapf(atan2(rpos.x - q.rpos.x, rpos.z - q.rpos.z) - q.rpara, -PI, PI)) < 0.7 and absf(wrapf(atan2(q.rpos.x - rpos.x, q.rpos.z - rpos.z) - rpara, -PI, PI)) < 0.7: junto = q; junto_t = 0.0
			else: junto_t += dt
			if junto: par = junto; inicia = true
		else:
			junto = null; for m: Morador in presentes.values(): if m != self and is_instance_valid(m.junto) and m.junto == self and m.pose == "conversar": par = m; break
	else: junto = null
	if par:
		com = par; for q in Gestos.CENAS[icone if inicia else par.icone]: if (junto_t if inicia else par.junto_t) >= q[0]: parte = q[1]
	if parte != antes: vida.parar(); feito = 0.0
	if parte != "":
		larga = 0.0; solta_t = 0.8; var a := rpos if inicia else com.rpos; var b := com.rpos if inicia else rpos; var d := Vector3(b.x - a.x, 0, b.z - a.z).normalized(); var meio := Vector3(a.x + b.x, 0, a.z + b.z) / 2; if not inicia: d = -d
		var quer: float = Gestos.PERTO[parte] + (0.035 * (int(ap.corpo == 2) + int(com.ap.corpo == 2)) if parte in ["abraco", "beijo"] else 0.0)
		if inicia:                                       # chega até encostar, nunca até entrar
			var ap := Volume.aperto(vida, com.vida, d) if junto_k > 0.1 else 0.0; com.perto_k = perto_k
			perto_k = maxf(quer, perto_k + clampf((ap - Volume.PERTO + 0.014) * 3.5, -0.28 * float(junto_k > 0.85), 0.9) * dt)
		else: perto_k = com.perto_k
		lado_k = move_toward(lado_k, 0.055 if parte == "abraco" else 0.0, dt * 0.15); junto_k = minf(1.0, junto_k + dt / 0.75)
		junto_em = meio - d * perto_k * 0.5 + Vector3(d.z, 0, -d.x) * lado_k
	else:
		larga = larga + dt if junto_k > 0.0 and pose in ["conversar", "parado"] else 9.0; junto_k = maxf(0.0, junto_k - dt / 0.7 * float(larga > 0.55));      # primeiro abre os braços, depois recua
		if larga < 0.55: solta_t = 0.8
		if not pose in ["conversar", "parado"]: junto_k = 0.0; solta_t = 0.0 if pose != "parado" else solta_t
		if junto_k <= 0.0: perto_k = 0.66; lado_k = 0.0; com = null
	if com != null and not is_instance_valid(com): com = null

## Mãos, rosto e tronco nos momentos a dois. Os lugares são medidos no peito da outra pessoa.
func _a_dois(dt: float) -> void:
	var o := com; var pt: Transform3D = o.vida.peito; var d := Vector3(o.position.x - position.x, 0, o.position.z - position.z).normalized(); var esquerda := Vector3(d.z, 0, -d.x); vida.na_ponta = move_toward(vida.na_ponta, 0.0, dt * 3.0 * float(parte != "beijo")); var ombro: float = vida.peito.origin.y + 0.2 * escala; var alto: float = clampf(ombro - pt.origin.y - 0.2 * o.escala, 0.0, 0.8)
	var pega := func(i: int, p: Vector3, palma: Vector3, polo: Vector3) -> void: vida.alvos[i] = {"p": Vector3(p.x, minf(p.y, ombro + 0.12), p.z), "palma": palma, "polo": polo}
	vida.olhar = o.olhos(); falando = false; var pronto := junto_k > 0.55; var inc := Vector3.ZERO; var tb := Vector3.ZERO; var bx := 0.0; var joelho := 0.0
	match parte:
		"abraco":
			if feito < 0.1 or cima == 0: cima = 1 if ombro - pt.origin.y - 0.2 * o.escala > (-0.005 if inicia else 0.005) else -1
			var e := o.escala; var curto := smoothstep(0.1, 0.35, pt.origin.y + 0.2 * e - ombro); inc.x = 0.17 + alto * 1.0; bx = alto * 0.12; tb = Vector3(0.05, 0.0, 0.16)
			if pronto:
				vida.olhar = position + d * 2.5 + esquerda * 0.5 + Vector3(0, 1.2 * escala, 0)
				for i in 2:
					avanco[i] = clampf(avanco[i] + dt * (1.7 if vida.braco_reto(i) < 0.93 else -1.2 if vida.braco_reto(i) > 0.96 else 0.0) * float(feito > 0.7), 0.0, 2.0) if feito > 0.1 else 0.0      # a mão dá a volta até onde o braço alcança
					var da_volta := smoothstep(0.0, 1.0, avanco[i]); var chega_la := smoothstep(1.0, 2.0, avanco[i]); var l: float = -Animador.LADOS[i]; var pat := 0.02 * sin(tempo * 5.0) * float(i == 0) * chega_la; pega.call(i, pt * (Vector3(lerpf(0.36 if cima > 0 else 0.3, 0.2 if cima > 0 else 0.17, smoothstep(1.0, 1.8, feito)) * l, 0.08 if cima > 0 else -0.2, lerpf(0.06, -0.03, smoothstep(1.0, 1.8, feito))).lerp(Vector3(0.24 * l, 0.08 if cima > 0 else -0.2, -0.15), da_volta).lerp(Vector3(0.09 * l, (0.13 - 0.1 * float(i == 0) if cima > 0 else -0.2 - 0.06 * float(i == 0)) + pat, -0.16).lerp(Vector3(0.17 * l, -0.1, -0.03), curto), chega_la) * e), pt.basis.z.lerp(-pt.basis.x * l, 1.0 - maxf(chega_la, 0.7 * smoothstep(1.3, 2.2, feito)) * (1.0 - curto)).normalized(), Vector3(-0.9 * l, 0.25 if cima > 0 else -0.8, 0.0)); vida.alvos[i]["rumo"] = esquerda * l * maxf(chega_la, 0.75 * smoothstep(1.3, 2.2, feito)) * (1.0 - curto)
			beijando = move_toward(beijando, 1.0 if feito > 1.1 else 0.0, dt * 4)
		"beijo":
			var falta := (o.vida.boca - vida.boca).dot(d) if vida.active and o.vida.active else 0.0; inc.x = vida.inclina.x; bx = vida.baixa; tb = Vector3(0, 0, 0.24)
			if feito > 0.6: inc.x = clampf(inc.x + clampf(falta - 0.02, -0.3, 0.3) * dt * 1.8, -0.12, 0.5); bx = clampf(bx + (vida.boca.y - o.vida.boca.y) * dt * 2.5, 0.0, 0.05); vida.na_ponta = clampf(vida.na_ponta + (o.vida.boca.y - vida.boca.y) * dt * 9.0, 0.0, 1.0)
			vida.olhar = o.vida.boca
			if pronto:
				var cabeca: Vector3 = o.vida.onde.Head
				if inicia: pega.call(1, cabeca + pt.basis * Vector3(0.095, -0.035, 0.01), -pt.basis.x, Vector3(-0.8, -0.5, 0)); pega.call(0, pt * (Vector3(-0.155, -0.12, 0.0) * o.escala), pt.basis.x, Vector3(0.8, -0.5, -0.2))
				else: pega.call(1, pt * (Vector3(0.13, 0.17, 0.115) * o.escala), -pt.basis.z, Vector3(-0.6, -0.8, 0)); pega.call(0, pt * (Vector3(-0.17, -0.08, 0.02) * o.escala), pt.basis.x, Vector3(0.8, -0.5, -0.2))
			beijando = move_toward(beijando, 1.0 if feito > 1.0 else 0.0, dt * 5)
		"maos":
			var m := (position + o.position) / 2; var y: float = vida.chao + 0.93 * minf(escala, o.escala) + 0.015 * sin(tempo * 1.7); beijando = 0.0
			for i in 2: var s: float = Animador.LADOS[i]; pega.call(i, Vector3(m.x, y + (-0.02 if inicia else 0.02), m.z) + esquerda * s * 0.15 - d * 0.055, Vector3.UP if inicia else Vector3.DOWN, Vector3(s * 0.7, -0.7, -0.2)); vida.alvos[i]["dedos"] = Vector3(0.5, 0.6, 0.3)
			tb = Vector3(0, 0, 0.08 * sin(tempo * 0.9)); falando = int(feito / 2.2) % 2 == (0 if inicia else 1); vida.falando = falando
		"pede":
			beijando = 0.0
			if inicia:
				joelho = 1.0 if feito < 3.6 else 0.0; falando = feito > 1.0 and feito < 3.0; vida.falando = falando; var meu: Transform3D = vida.peito
				if feito > 0.5: pega.call(1, meu * (Vector3(-0.03, 0.08, 0.4) * escala), Vector3.UP, Vector3(-0.7, -0.7, 0)); pega.call(0, meu * (Vector3(0.05, 0.04, 0.38) * escala), Vector3.UP, Vector3(0.7, -0.7, 0)); vida.alvos[1]["dedos"] = Vector3(0.4, 0.5, 0.2)
			elif feito > 0.9 and vida.livre() and feito < 2.0: vida.fazer("espanto", 0.85)
	vida.inclina = inc if parte == "beijo" else vida.inclina.lerp(inc, 1 - exp(-dt * 5)); vida.tomba = vida.tomba.lerp(tb, 1 - exp(-dt * 5)); vida.baixa = bx if parte == "beijo" else lerpf(vida.baixa, bx, 1 - exp(-dt * 5)); vida.ajoelha = lerpf(vida.ajoelha, joelho, 1 - exp(-dt * 5.5))

## Escolhe para onde olhar e qual gesto fazer, conforme a ação e com quem se está.
func _agir(dt: float, chao: Callable, ps: String) -> void:
	var perto: bool = visible and _na_tela()
	vida.active = perto and not carro and pose != "nadar" and (pose != "deitar" or fase != "bebe"); falando = false; tom = ""; vida.alvos = [null, null]
	if not vida.active: vida.soltar(); return
	vida.chao = chao.call(position.x, position.z); vida.peso_corpo = clampf(humor / 55.0, 0.0, 1.0); vida.animo = clampf(humor / 100.0, 0.0, 1.0); vida.falando = false; if com == null: cima = 0
	vida.fecha_ombros = 0.42 if parte == "abraco" else 0.0; vida.cede = cima > 0 if cima else not inicia; vida.lado = [cima, cima] if cima else [-1, 1]; vida.outro = com.vida if com and junto_k > 0.2 and com.vida.active else null
	var o_que: String = pose + icone; if o_que != foi: foi = o_que; vida.parar(); espera_gesto = randf_range(0.1, 0.5) if pose == "conversar" else randf_range(1.0, 4.0); feito = 0.0; olha_t = 0.0
	feito += dt; espera_gesto -= dt; olha_t -= dt
	if parte != "" and com: _a_dois(dt); return
	if com and junto_k > 0.0 and larga < 0.85:             # abre os braços por fora do outro antes de recuar
		var d := Vector3(com.position.x - position.x, 0, com.position.z - position.z).normalized(); var esquerda := Vector3(d.z, 0, -d.x); var y: float = vida.peito.origin.y - 0.04 * escala; var f := smoothstep(0.25, 0.75, larga)
		for i in 2: var s: float = Animador.LADOS[i]; vida.alvos[i] = {"p": Vector3(position.x, y - 0.2 * f + 0.11 * float(vida.lado[i]) * (1.0 - f), position.z) + d * lerpf(0.4, 0.24, f) + esquerda * s * lerpf(0.44, 0.36, f) * maxf(escala, com.escala), "palma": -esquerda * s, "polo": Vector3(0.8 * s, -0.6, -0.2)}
	beijando = move_toward(beijando, 0.0, dt * 5); var m5 := exp(-dt * (2.5 if com else 6.0));      # solta o outro com calma
	vida.inclina *= m5; vida.tomba *= m5; vida.baixa *= m5; vida.ajoelha *= m5; vida.na_ponta *= m5
	if vida.deitado > 0.0:                                 # dorme de costas ou de lado, e muda de vez em quando
		vida.olhar = null; vira_t -= dt; if vida.gesto: vida.parar()
		if etapa == "acorda": vida.vira = 0.0
		elif vira_t <= 0.0 and etapa == "": vida.vira = [0.0, 1.0, -1.0][randi() % 3] if vira_t > -50.0 and vida.deitado >= 1.0 else 0.0; vira_t = randf_range(9.0, 22.0)
		if absf(vida.virado) > 0.3 and pose == "deitar": for i in 2: var f := smoothstep(0.3, 1.0, absf(vida.virado)); if f > 0.5: vida.alvos[i] = {"p": vida.peito * (Vector3(-0.05 * Animador.LADOS[i], 0.12 + 0.1 * float(i == 0), 0.3) * escala), "palma": vida.peito.basis * Vector3(-Animador.LADOS[i], 0, 0)}
		return
	vida.vira = 0.0; if pose != "conversar": falou_com = null
	if ps == "andar":
		if vida.gesto: vida.parar()
	elif pose == "conversar":
		var par := _par(); var ouve := false; tom = icone if icone else par.icone if par else ""
		if par:
			var inicia: bool = icone != "" if (icone == "") != (par.icone == "") else id < par.id; var vez := int(agora() / 3.4 + (id + par.id) * 0.37) % 3
			ouve = (vez == 2) == inicia; if not (icone + par.icone) in ["", "💬", "📜", "🫱"]: ouve = not inicia
			if olha_t <= 0: olha_t = randf_range(0.5, 0.9) if vida.olhar == null or randf() < 0.8 else randf_range(1.5, 3.5); vida.olhar = par.olhos() if ouve or randf() < 0.8 else par.olhos() + Vector3(randf_range(-0.55, 0.55), randf_range(-0.4, 0.4), randf_range(-0.55, 0.55))
			if vida.olhar != null and (vida.olhar as Vector3).distance_to(par.olhos()) < 0.4: vida.olhar = par.olhos()
		elif olha_t <= 0:                                  # fala para uma roda: olha um de cada vez
			olha_t = randf_range(1.2, 2.8); var l := presentes.values().filter(func(m): return m != self and m.visible and m.pose == "parado" and m.position.distance_to(position) < 3.6); if l: vida.olhar = l[randi() % l.size()].olhos()
		falando = not ouve and not vida.rindo; vida.falando = falando
		if par and par != falou_com: falou_com = par; if vida.livre() and icone in ["", "💬", "😄", "🌼", "📜"]: vida.fazer("acena"); espera_gesto = 1.4; olha_t = 1.5; vida.olhar = par.olhos()
		# quem ouve reage no auge do gesto do outro, não por sorteio
		if ouve and par.vida.gesto and par.vida.gesto != reagi and Gestos.REAGE.has(par.vida.gesto) and par.vida.gesto_t >= Gestos.LISTA[par.vida.gesto].auge:
			reagi = par.vida.gesto; var l: Array = Gestos.REAGE[reagi]; if (vida.livre() or vida.gesto in ["concorda", "interessa"]) and randf() < 0.9: vida.fazer(l[randi() % l.size()], randf_range(0.94, 1.1)); espera_gesto = Gestos.LISTA[vida.gesto].dur + randf_range(0.2, 1.0)
		if par and par.vida.livre(): reagi = ""
		if vida.livre() and espera_gesto <= 0 and not (ouve and reagi == ""  and par and not par.vida.livre()):
			var l := Gestos.fala(icone if icone else par.icone if par else "", ouve); var g: String = l[randi() % l.size()]; if g == ultimo: g = l[randi() % l.size()]
			ultimo = g; vida.fazer(g, randf_range(0.94, 1.08)); espera_gesto = Gestos.LISTA[g].dur + (randf_range(0.6, 1.8) if ouve else randf_range(0.0, 0.7 - vida.abre * 0.5))
		return
	elif pose == "usar" and icone in FAZ:
		vida.olhar = null; if vida.gesto != FAZ[icone]: vida.fazer(FAZ[icone], randf_range(0.92, 1.06))
		if vida.gesto == "varre": _varrer(dt)
		if vida.gesto == "cafe": _beber(dt)
	elif pose == "usar" and icone in CHEGA or pose == "usar" and icone in COME:
		if feito < 3.4 and chega < CHEGA.get(icone, 0.0) * 0.8: return
		var g := "cozinha" if icone == "🥘" else "abre_geladeira" if icone == "🥪" and feito < 3.4 else "come"
		if vida.gesto != g: vida.fazer(g)
		vida.olhar = global_transform * (Vector3(-0.02, 0.95, 0.45) if g == "cozinha" else Vector3(0.05, 1.05, 0.6) if g == "abre_geladeira" else Vector3(0.1, escala * 1.25, 1.4)); return
	# sem nada para fazer com as mãos: olha em volta, repara em quem passa e às vezes se mexe
	if olha_t <= 0:
		olha_t = randf_range(1.6, 5.0); vida.olhar = null; var r := randf()
		var quem := _quem_fala() if pose == "parado" else null
		if quem:                                           # na roda, quem ouve olha para quem fala e às vezes concorda ou ri
			r = 1.0; olha_t = randf_range(1.0, 2.6); vida.olhar = quem.olhos(); espera_gesto = maxf(espera_gesto, 3.0)
			if vida.livre() and randf() < 0.45: var l: Array = Gestos.fala(quem.icone, true); vida.fazer(l[randi() % l.size()], randf_range(0.92, 1.06)); espera_gesto = 4.0
		if r < 0.45: for m: Morador in presentes.values(): if m != self and m.visible and m.position.distance_to(position) < 5.0 and randf() < 0.6: vida.olhar = m.olhos(); break
		if vida.olhar == null and r < 0.85 and ps != "andar": vida.olhar = global_transform * Vector3(randf_range(-2.4, 2.4), escala * randf_range(0.9, 1.8), 2.2)
	if pose == "parado" and ps == "parado" and vida.livre() and etapa == "":
		# cumprimenta quem chega perto, uma vez a cada tanto
		if olha_t < 1.0: for m: Morador in presentes.values():
			if m != self and m.visible and m.fase != "bebe" and not m.carro and m.position.distance_to(position) < 3.6 and agora() - cumprimentei.get(m.id, -999.0) > 90.0:
				cumprimentei[m.id] = agora(); var d := m.position - position; if absf(wrapf(atan2(d.x, d.z) - rotation.y, -PI, PI)) < 1.2 and randf() < 0.35 + vida.abre * 0.65: vida.fazer("acena"); vida.olhar = m.olhos(); olha_t = 2.2; espera_gesto = maxf(espera_gesto, 4.0)
				break
		if vida.livre() and espera_gesto <= 0:
			var l := []; for q in _jeitos(): l += Gestos.OCIO_DE.get(q, []) + Gestos.OCIO_DE.get(q, [])
			l += Gestos.OCIO; if humor < 35: l = ["costas", "boceja", "coca_cabeca"]
			var g: String = l[randi() % l.size()]; if g == ultimo: g = l[randi() % l.size()]
			ultimo = g; vida.fazer(g, randf_range(0.92, 1.05)); espera_gesto = Gestos.LISTA[g].dur + randf_range(1.5, 6.0) * lerpf(1.4, 0.7, vida.pressa)

## Só capricha em quem a câmera mostra de perto. Os planos da câmera são lidos uma vez por quadro, para todos.
static var cenas := false         # abraço, beijo e pedido ainda estão no ensaio: no jogo vale a conversa comum até ficarem prontos
static var _raio_fino := 22.0; static var _finos := 0
static var _quadro_cam := -1; static var _planos: Array[Plane] = []; static var _cam_em := Vector3.ZERO
func _na_tela() -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null: return true
	if _quadro_cam != Engine.get_process_frames(): _quadro_cam = Engine.get_process_frames(); _planos = cam.get_frustum(); _cam_em = cam.global_position; _raio_fino = clampf(_raio_fino * (0.96 if _finos > 7 else 1.02), 4.0, 22.0); _finos = 0
	var meio := global_position + Vector3(0, 0.9, 0); if _cam_em.distance_to(meio) > 22.0: return false
	for q in _planos: if q.distance_to(meio) > 1.6: return false
	if vida: vida.fino = _cam_em.distance_to(meio) < _raio_fino; _finos += int(vida.fino)      # encostar sem atravessar é caro: vale para as 7 pessoas mais perto
	return true

func olhos() -> Vector3: return vida.onde.Head + global_basis * Vector3(0, 0.05, 0.05) if vida.active and not vida.solto else global_transform * (esq.get_bone_global_pose(esq.find_bone("Head")).origin + Vector3(0, 0.05, 0.05))

## Com quem está conversando: a pessoa mais perto que também conversa.
func _quem_fala() -> Morador:
	for m: Morador in presentes.values(): if m != self and m.pose == "conversar" and m.icone == "💬" and m.position.distance_to(position) < 3.6 and m._par() == null: return m
	return null
func _par() -> Morador:
	var r: Morador = null; var d := 2.2
	for m: Morador in presentes.values(): var q := m.position.distance_to(position); if m != self and q < d and m.pose == "conversar" and not m.carro: d = q; r = m
	return r
var avanco := [0.0, 0.0]; var larga := 0.0; var cima := 0      # no abraço, os braços do mais alto (1) passam por fora e os do mais baixo (-1) por baixo
var DEITA := Vector3(0, 0.03, 0.34)
