class_name Animador extends SkeletonModifier3D
## Dá vida ao clipe de base: pés que pisam de verdade, peso que troca de perna, respiração, olhar e gestos.
## Trabalha depois do AnimationPlayer. O Morador diz o que está acontecendo; aqui só se decide como o corpo faz.
const LADOS := [1.0, -1.0]           # 0 é a esquerda (x positivo), 1 é a direita
const SOLA := 0.055                  # os clipes deixam o tornozelo alto demais para estes corpos
const COLUNA := ["spine_01", "spine_02", "spine_03"]

## Valor que persegue um alvo como se estivesse preso por uma mola: chega com embalo e assenta.
class Mola:
	var x := Vector3.ZERO; var v := Vector3.ZERO
	func vai(alvo: Vector3, freq: float, amorte: float, dt: float) -> Vector3:
		var w := TAU * freq; var n := maxi(1, ceili(dt * 120.0)); var h := dt / n
		for i in n: v += ((alvo - x) * w * w - v * 2.0 * amorte * w) * h; x += v * h
		return x

class Pe:
	var onde := Vector3.ZERO; var giro := 0.0; var de := Vector3.ZERO; var giro_de := 0.0; var u := 1.0; var dur := 0.3

# ---- o que o Morador informa a cada quadro
var andando := 0.0                   # 0 parado, 1 andando
var passada := 1.0                   # quanto alongar o passo do clipe para o pé não escorregar
var em_pe := 1.0                     # 0 quando está sentado ou quando o clipe move o corpo todo
var chao := 0.0                      # altura do piso no mundo
var curva := 0.0                     # velocidade de giro, para inclinar o corpo
var olhar: Variant = null            # ponto do mundo para onde olha
var peso_corpo := 1.0                # menor quando o morador está desanimado
var escala := 1.0
var alvos := [null, null]            # mãos em lugares do mundo: {"p", "palma", "dedos", "polo"}; servem para tocar outra pessoa
var inclina := Vector3.ZERO          # tronco e cabeça além do gesto, na mesma medida dos gestos
var tomba := Vector3.ZERO
var baixa := 0.0                     # quanto dobra os joelhos, em metros
var ajoelha := 0.0                   # 1 com um joelho no chão
var deitado := 0.0                   # 1 na cama
var vira := 0.0                      # na cama: 1 para a esquerda, -1 para a direita, 0 de barriga para cima
# ---- jeito próprio de cada pessoa
var jeito := {"quadril": 1.0, "bracos": 1.0, "ginga": 1.0, "curvado": 0.0, "ritmo": 1.0}
# temperamento, de 0 a 1 em volta de 0.5: quanto abre os gestos, a pressa, a postura e o quique do passo
var abre := 0.5; var pressa := 0.5; var ereto := 0.5; var leve := 0.5
var animo := 0.6                     # humor do momento: 0 arrasta os pés, 1 anda quicando
# voz: frases com começo, sílabas fortes e pausa; a boca, a cabeça e o tronco seguem a mesma voz
var falando := false; var voz := 0.0; var enfase := 0.0; var pausa := false; var _frase := 0.0; var _silaba := 0.0; var _forte := 0; var _tombo := 0.0; var _pulso := Mola.new()
var rosto := {}; var pega_ar := 0.0; var _fase := 0.0; var _bate := 0.0; var corpo := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var gesto := ""; var gesto_t := 0.0; var gesto_v := 1.0; var rindo := false; var surpreso := false; var mastigando := false; var piscou := false

var depois := Callable(); var punhos := [Vector3.ZERO, Vector3.ZERO]      # punhos: o meio de cada mão fechada
var onde := {"Head": Vector3.ZERO, "hand_r": Vector3.ZERO, "hand_l": Vector3.ZERO, "foot_l": Vector3.ZERO, "foot_r": Vector3.ZERO}      # onde cada ponta ficou de verdade; fora daqui o esqueleto só mostra o clipe
var peito := Transform3D.IDENTITY; var boca := Vector3.ZERO      # onde estão no mundo, para quem abraça ou beija
var virado := 0.0; var polos := [Vector3(0.75, -0.6, -0.35), Vector3(-0.75, -0.6, -0.35)]
var esq: Skeleton3D; var o := {}; var t := 0.0; var pes := [Pe.new(), Pe.new()]; var apoio := 0; var troca := 2.0; var solto := true
var molde: Volume; var fino := true              # de longe não dá para ver a mão encostar, e a conta é cara
var na_ponta := 0.0                # na ponta dos pés, para alcançar quem é mais alto
var adianta := 0.0; var fecha_ombros := 0.0; var segura := [0, 0]; var cede := false; var lado := [-1, 1]; var braco_dele := []; var lado_dele := Vector3.UP      # um dos dois ajeita os braços em volta dos braços do outro
var toque := [Vector3.ZERO, Vector3.ZERO]      # a mão sai de onde está e vai até a outra pessoa sem pressa
var maos_livres := true; var toca_rosto := false; var maos := [Mola.new(), Mola.new()]; var maos_peso := [0.0, 0.0]; var maos_palma := [Vector3.LEFT, Vector3.RIGHT]; var maos_dedos := [Vector3.ZERO, Vector3.ZERO]; var maos_prontas := false
var tronco := Mola.new(); var cabeca := Mola.new(); var quadril := Mola.new(); var mira := Mola.new(); var ombros := Mola.new(); var olhos := Vector2.ZERO; var olhos_alvo := Vector2.ZERO
var volume: Volume; var ossos_agora: Array[Transform3D] = []; var outro: Animador      # outro: quem está sendo tocado, que também tem volume
var arrasto := [Vector3.ZERO, Vector3.ZERO]; var outro_braco := []      # o braço esquerdo já resolvido, para o direito não atravessar
var perna := []; var braco := []; var comprimento := 0.45; var meio_ombro := 1.0; var maos_rumo := [Vector3.ZERO, Vector3.ZERO]; var tornozelo := 0.09

func preparar(e: Skeleton3D, esc: float, semente: int) -> Animador:
	esq = e; escala = esc; active = false; e.add_child(self)
	for i in e.get_bone_count(): o[e.get_bone_name(i)] = i
	for l in ["l", "r"]:
		perna.append(_junta(["thigh_" + l, "calf_" + l, "foot_" + l], Vector3.RIGHT)); braco.append(_junta(["upperarm_" + l, "lowerarm_" + l, "hand_" + l], Vector3.ZERO))
	for i in 2:
		var d := {}; for q in PONTOS_MAO: d[q[0]] = o[q[0] + "_" + "lr"[i]]
		braco[i]["d"] = d
	comprimento = braco[0].l1 + braco[0].l2; tornozelo = e.get_bone_global_rest(o.foot_l).origin.y
	var s := RandomNumberGenerator.new(); s.seed = semente * 7919 + 13; t = s.randf() * 20.0; troca = s.randf_range(1.0, 5.0); apoio = s.randi() % 2
	jeito = {"quadril": s.randf_range(0.6, 1.5), "bracos": s.randf_range(0.85, 1.35), "ginga": s.randf_range(0.7, 1.3), "curvado": s.randf_range(-0.04, 0.05), "ritmo": s.randf_range(0.93, 1.07)}
	meio_ombro = absf(e.get_bone_global_rest(o.upperarm_l).origin.x) / (comprimento * 0.4)
	return self

## O jeito de ser muda o corpo inteiro, não só o repertório.
const JEITOS := {"notivago": [-0.05, -0.1, -0.2, -0.1], "guloso": [0.15, -0.05, -0.05, 0.1], "criativo": [0.25, 0.05, -0.1, 0.25], "maoverde": [-0.1, -0.15, 0.0, 0.0], "sociavel": [0.35, 0.2, 0.1, 0.25], "sossegado": [-0.2, -0.35, -0.2, -0.15], "caprichoso": [-0.2, 0.05, 0.4, -0.05], "trabalhador": [0.05, 0.3, 0.25, 0.0], "crianca": [0.3, 0.35, 0.0, 0.5], "adolescente": [0.0, -0.05, -0.35, 0.0], "idoso": [-0.15, -0.4, -0.5, -0.35]}
func temperar(tracos: Array) -> void:
	var v := [0.5, 0.5, 0.5, 0.5]
	for q in tracos: if JEITOS.has(q): for i in 4: v[i] += JEITOS[q][i]
	abre = clampf(v[0], 0.0, 1.0); pressa = clampf(v[1], 0.0, 1.0); ereto = clampf(v[2], 0.0, 1.0); leve = clampf(v[3], 0.0, 1.0); jeito.curvado += (0.5 - ereto) * 0.32; jeito.ritmo *= lerpf(0.85, 1.15, pressa); jeito.quadril *= lerpf(0.8, 1.35, abre)

## Mede um braço ou uma perna no corpo em repouso; a dobra de cada osso sai daí e nunca torce a pele.
func _junta(n: Array, eixo: Vector3) -> Dictionary:
	var a := esq.get_bone_global_rest(o[n[0]]); var b := esq.get_bone_global_rest(o[n[1]]); var c := esq.get_bone_global_rest(o[n[2]])
	var d1 := (b.origin - a.origin).normalized(); var d2 := (c.origin - b.origin).normalized(); var nn := eixo if eixo else d1.cross(d2).normalized()
	return {"a": o[n[0]], "b": o[n[1]], "c": o[n[2]], "l1": a.origin.distance_to(b.origin), "l2": b.origin.distance_to(c.origin), "r1": (_quadro(d1, nn).inverse() * a.basis), "r2": (_quadro(d2, nn).inverse() * b.basis)}

static func _quadro(d: Vector3, n: Vector3) -> Basis: var x := (n - d * n.dot(d)).normalized(); return Basis(x, d, x.cross(d))

func fazer(n: String, v := 1.0) -> void: gesto = n; gesto_t = 0.0; gesto_v = v
func parar() -> void: gesto = ""
func livre() -> bool: return gesto == ""

## Recomeça do zero quando a pessoa aparece em outro lugar.
func soltar() -> void: solto = true; maos_prontas = false

func _process_modification_with_delta(delta: float) -> void:
	if esq == null: return
	var dt := clampf(delta, 0.0001, 0.05); t += dt
	var pose := {"d": null, "e": null, "tronco": Vector3.ZERO, "cabeca": Vector3.ZERO, "corpo": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "rosto": {}}; var g := {}
	if gesto:
		g = Gestos.LISTA[gesto]; gesto_t += dt * gesto_v * (1.0 if g.get("chao", false) else lerpf(0.86, 1.14, pressa))
		if gesto_t >= g.dur:
			if g.get("laco", false): gesto_t = fmod(gesto_t, g.dur)
			else: gesto = ""; g = {}
		if g: pose = Gestos.em(g, gesto_t)
	rindo = g.get("ri", false) and gesto_t > 0.2 and gesto_t < g.dur - 0.5; surpreso = g.get("surpresa", false) and gesto_t > 0.1 and gesto_t < g.dur - 0.6
	mastigando = g.has("mastiga") and gesto_t > g.mastiga[0] and gesto_t < g.mastiga[1]
	var pe_clipe := [esq.get_bone_global_pose(perna[0].c), esq.get_bone_global_pose(perna[1].c)]
	toca_rosto = pose.d != null and pose.d[1].z < -0.9 and pose.d[0].y > -0.05
	_voz(dt); rosto = pose.rosto; _bate = fmod(_bate + dt * 2.2, 1.0) if g.get("bate_pe", false) and gesto_t > 0.6 and gesto_t < g.dur - 0.8 else 0.0
	var amp := lerpf(0.75, 1.3, abre); for i in 7: corpo[i] = lerpf(corpo[i], pose.corpo[i] * (amp if i < 5 else 1.0), 1.0 - exp(-dt * (26.0 if i == 6 else 13.0)))
	pose.tronco = pose.tronco * amp + inclina; pose.cabeca = pose.cabeca * amp + tomba
	if andando < 0.5: pose.cabeca += Vector3(_pulso.x.x * 0.1, sin(t * 0.61 + 1.0) * 0.03, _tombo); pose.tronco += Vector3(_pulso.x.x * 0.035, 0, _tombo * 0.25)
	_corpo(dt, pose, g); _pernas(dt, pe_clipe); if deitado > 0.0 or absf(virado) > 0.01: _cama(dt)
	_cabeca(dt, pose); _bracos(dt, pose, g)
	var tp := esq.get_bone_global_pose(o.spine_03); peito = esq.global_transform * Transform3D((tp.basis * esq.get_bone_global_rest(o.spine_03).basis.inverse()).orthonormalized(), tp.origin)
	var tc := esq.get_bone_global_pose(o.Head); boca = esq.global_transform * (tc.origin + (tc.basis * esq.get_bone_global_rest(o.Head).basis.inverse()).orthonormalized() * Vector3(0, 0.015, 0.105) * lerpf(1.0, escala, 0.5))
	for n in onde: onde[n] = esq.global_transform * esq.get_bone_global_pose(o[n]).origin
	if depois.is_valid():                                # a ferramenta na mão acompanha a mão deste quadro
		for i in 2: var m: Array = ["index_01", "pinky_01", "middle_03", "thumb_03"].map(func(x): return esq.get_bone_global_pose(braco[i].d[x]).origin); punhos[i] = esq.global_transform * (m[0] * 0.17 + m[1] * 0.17 + m[2] * 0.33 + m[3] * 0.33)
		depois.call()

## Uma voz sem palavras: sílabas de força diferente, em frases que sobem, caem e respiram.
func _voz(dt: float) -> void:
	enfase = maxf(0.0, enfase - dt * 4.0)
	if not falando: voz = move_toward(voz, 0.0, dt * 8.0); _frase = 0.0; pausa = false; _tombo = lerpf(_tombo, 0.0, 1.0 - exp(-dt * 2.0)); _pulso.vai(Vector3.ZERO, 2.6, 0.5, dt); return
	_frase -= dt
	if _frase <= 0.0:
		pausa = not pausa; _frase = randf_range(0.22, 0.5) if pausa else randf_range(0.9, 2.4)
		if not pausa: _set_tombo()
	_silaba -= dt
	if _silaba <= 0.0 and not pausa: _forte = (_forte + 1) % (3 + randi() % 2); enfase = randf_range(0.8, 1.0) if _forte == 0 else randf_range(0.3, 0.6); _silaba = randf_range(0.13, 0.22) * lerpf(1.2, 0.85, pressa) * (1.4 if _forte == 0 else 1.0)
	voz = lerpf(voz, 0.0 if pausa else enfase, 1.0 - exp(-dt * 24.0)); _pulso.vai(Vector3(maxf(0.0, enfase - 0.6) * 2.5, 0, 0), 2.6, 0.5, dt)
func _set_tombo() -> void: _tombo = randf_range(-0.13, 0.13) * lerpf(0.7, 1.4, abre)

func _girar(b: int, q: Basis) -> void: var p := esq.get_bone_global_pose(b); p.basis = q * p.basis; esq.set_bone_global_pose(b, p)

# ---------- tronco ----------
func _corpo(dt: float, pose: Dictionary, g: Dictionary) -> void:
	var parado := (1.0 - andando) * em_pe; troca -= dt * float(outro == null)
	if troca <= 0: troca = randf_range(3.0, 8.0); apoio = 1 - apoio
	# o clipe parado tem pose de luta; aqui o corpo volta a ficar de frente
	for q in [["pelvis", 1.0], ["spine_01", 1.0], ["spine_02", 1.0], ["spine_03", 1.0], ["neck_01", 0.7]]:
		var b: int = o[q[0]]; esq.set_bone_pose_rotation(b, esq.get_bone_pose_rotation(b).slerp(esq.get_bone_rest(b).basis.get_rotation_quaternion(), q[1] * parado))
	var lado: float = LADOS[apoio]; var ginga := sin(t * 0.9) * 0.006
	var alvo := Vector3(lado * 0.034 * jeito.quadril + ginga, -0.004, lado * 0.075 * jeito.quadril) * parado + Vector3(0, -0.034, 0) * andando
	alvo += Vector3(corpo[0], corpo[1] * 0.4, corpo[2]) * em_pe * (1.0 - andando)
	# andando: o quadril sobe quando um pé passa pelo outro e balança para o lado do apoio
	var zl := esq.get_bone_global_pose(perna[0].c).origin.z; var zr := esq.get_bone_global_pose(perna[1].c).origin.z; var abertura := clampf((zl - zr) / (0.5 * escala), -1.0, 1.0); _fase = lerpf(_fase, abertura, 1.0 - exp(-dt * 20.0))
	var quica := (1.0 - absf(_fase)) * lerpf(0.0, 0.055, clampf(leve * 0.6 + (animo - 0.5) * 0.9, 0.0, 1.0)) * andando
	var q := quadril.vai(alvo, 0.9 if andando < 0.5 else 3.0, 0.85, dt)
	var p := esq.get_bone_global_pose(o.pelvis); var desce: float = maxf(0.0, pose.tronco.x) * 0.1 * parado
	p.origin = p.origin.lerp(Vector3(0, esq.get_bone_global_rest(o.pelvis).origin.y, -0.045 * escala), parado)
	p.origin.y += quica * escala + corpo[6]
	var giro_q: float = corpo[3] * parado - _fase * 0.1 * andando * lerpf(0.6, 1.4, leve)
	p.origin += Vector3(q.x, q.y - desce, -desce * 0.9) * escala; p.origin.y -= baixa * parado + ajoelha * (esq.get_bone_global_rest(perna[0].a).origin.y - perna[0].l1 - 0.07); p.basis = Basis(Vector3.UP, giro_q) * Basis(Vector3.BACK, q.z + _fase * 0.0 + sin(_fase * 1.5) * 0.045 * andando * jeito.quadril) * p.basis; esq.set_bone_global_pose(o.pelvis, p)
	_esticar(dt, p, parado * (1.0 - ajoelha), (desce * float(outro == null) + absf(corpo[1]) * 0.4) * escala + baixa)
	var folego := sin(t * TAU / (3.6 * jeito.ritmo)); var riso := sin(t * 27.0) * 0.022 if rindo else 0.0
	var vd: Vector3 = maos[1].v; var ve: Vector3 = maos[0].v; var puxa := Vector3((vd.y + ve.y) * -0.012, (vd.z - ve.z) * 0.022, (vd.x + ve.x) * 0.006).limit_length(0.12) * parado      # o tronco acompanha o embalo dos braços
	var tr := tronco.vai(pose.tronco + Vector3(jeito.curvado + (1.0 - peso_corpo) * 0.2 + andando * lerpf(0.02, 0.1, pressa) + riso, sin(t * 0.37) * 0.03 * parado + _fase * 0.24 * andando * lerpf(0.4, 1.7, abre), sin(t * 0.53 + 2.0) * 0.012 * parado) + puxa, lerpf(1.7, 2.5, pressa), lerpf(0.75, 0.52, abre), dt)
	for i in 3:
		var k: float = [0.3, 0.35, 0.35][i]
		_girar(o[COLUNA[i]], Basis.from_euler(Vector3(tr.x * k - folego * 0.007 * i, tr.y * k, -tr.z * k - q.z * [0.7, 0.3, 0.12][i] - curva * 0.012 * andando)))
	var om := ombros.vai(Vector3(corpo[4] + folego * 0.006 - (1.0 - peso_corpo) * 0.02, 0, 0), 2.6, 0.7, dt)
	for i in 2: _girar(o["clavicle_" + "lr"[i]], Basis(Vector3.BACK, LADOS[i] * om.x * 3.0))

## De pé, os joelhos ficam quase retos: sobe o quadril o que sobra de perna, menos o que o gesto pediu para agachar.
func _esticar(dt: float, p: Transform3D, parado: float, agacha: float) -> void:
	var volta := esq.global_transform.affine_inverse(); var piso := chao - esq.global_position.y; var sobra := 0.05
	for i in 2:
		var h := esq.get_bone_global_pose(perna[i].a).origin; var pe: Vector3 = volta * pes[i].onde if pes[i].u >= 1.0 else _neutro(i); var plano := Vector2(h.x - pe.x, h.z - pe.z).length(); var l: float = (perna[i].l1 + perna[i].l2) * 0.991
		sobra = minf(sobra, tornozelo + piso + maxf(corpo[5], na_ponta) * 0.055 * escala * float(outro != null) + sqrt(maxf(0.0, l * l - plano * plano)) - h.y)
	estica = lerpf(estica, clampf(sobra - agacha, 0.0, 0.05), 1.0 - exp(-dt * 7.0)); p.origin.y += estica * parado; esq.set_bone_global_pose(o.pelvis, p)
var estica := 0.0

# ---------- pés ----------
func _pernas(dt: float, clipe: Array) -> void:
	var mundo := esq.global_transform; var volta := mundo.affine_inverse(); var giro_corpo := mundo.basis.get_euler().y; var parado := (1.0 - andando) * em_pe; var piso := chao - mundo.origin.y
	for i in 2:
		var pe: Pe = pes[i]; var s: float = LADOS[i]; var c: Transform3D = clipe[i]; var cp := c.origin
		# pé do clipe: baixado até o chão e com o passo esticado para a velocidade de verdade
		if andando > 0.01: cp.x = lerpf(cp.x, s * 0.075 * escala, 0.5 * andando); cp.z = lerpf(cp.z, (cp.z + 0.06 * escala) * passada - 0.06 * escala, andando)
		cp.y = lerpf(maxf(cp.y - (SOLA + 0.022) * escala, tornozelo + piso * em_pe), cp.y, deitado)
		var cb := Basis(Vector3.RIGHT, -0.2) * c.basis
		if parado < 0.02 or solto:
			pe.onde = mundo * Vector3(cp.x, 0, cp.z); pe.giro = giro_corpo + s * 0.1; pe.u = 1.0
			if solto: pe.onde = mundo * _neutro(i); pe.giro = giro_corpo + _abertura(i)
		else: _pisar(i, dt, mundo, giro_corpo)
		# pé plantado: fica onde pisou, mesmo que o corpo balance
		var u := pe.u; var arco := sin(PI * u) if u < 1.0 else 0.0; var pl := volta * pe.onde; pl.y = tornozelo + piso + arco * 0.055 * escala
		var gp := wrapf(pe.giro - giro_corpo, -PI, PI); var pb := Basis(Vector3.UP, gp) * Basis(Vector3.RIGHT, arco * 0.35 * (1.0 if u < 0.5 else -0.5)) * esq.get_bone_global_rest(perna[i].c).basis
		var ponta: float = maxf(corpo[5], na_ponta); var bate: float = maxf(0.0, sin(_bate * TAU)) * float(i != apoio)      # calcanhar no ar, ou a ponta do pé batendo
		pl.y += ponta * 0.055 * escala + corpo[6]; pb = Basis(Vector3.UP, gp) * Basis(Vector3.RIGHT, ponta * 0.42 + corpo[6] * 3.0 - bate * 0.3) * Basis(Vector3.UP, -gp) * pb
		if ajoelha > 0.0:                                 # pé esquerdo na frente, joelho direito no chão
			pl = pl.lerp(Vector3(s * 0.1, tornozelo + piso + (0.03 if i else 0.0), (-0.36 if i else 0.3)) * Vector3(escala, 1, escala), ajoelha); pb = pb.slerp(Basis(Vector3.RIGHT, 1.0 if i else 0.0) * esq.get_bone_global_rest(perna[i].c).basis.orthonormalized(), ajoelha)
		var alvo := cp.lerp(pl, parado); var b := cb.orthonormalized().slerp(pb.orthonormalized(), parado)
		_dobrar(perna[i], alvo, Basis(Vector3.UP, gp * parado) * Vector3(s * 0.12, lerpf(0.45, -0.6 if i else 0.6, ajoelha), 1.0), 1.0, false)
		esq.set_bone_global_pose(perna[i].c, Transform3D(b, esq.get_bone_global_pose(perna[i].c).origin))
	solto = false

func _neutro(i: int) -> Vector3: var s: float = LADOS[i]; return (Vector3(s * 0.082, 0, 0.0) if i == apoio else Vector3(s * 0.125, 0, 0.085)) * escala
func _abertura(i: int) -> float: return LADOS[i] * (0.1 if i == apoio else 0.32)

## Dá um passo quando o corpo já se afastou demais do pé, ou girou, um pé de cada vez.
func _pisar(i: int, dt: float, mundo: Transform3D, giro_corpo: float) -> void:
	var pe: Pe = pes[i]; var fim := mundo * _neutro(i); var gf := giro_corpo + _abertura(i)
	if pe.u < 1.0:
		pe.u = minf(1.0, pe.u + dt / pe.dur); var k := smoothstep(0.0, 1.0, pe.u)
		pe.onde = pe.de.lerp(fim, k); pe.giro = lerp_angle(pe.giro_de, gf, k); return
	var erro := Vector2(pe.onde.x - fim.x, pe.onde.z - fim.z).length() / escala + absf(wrapf(gf - pe.giro, -PI, PI)) * 0.22
	if erro > 1.0: pe.onde = fim; pe.giro = gf; return     # ficou para trás demais: não estica a perna
	var outro: Pe = pes[1 - i]; var erro_o := Vector2(outro.onde.x - (mundo * _neutro(1 - i)).x, outro.onde.z - (mundo * _neutro(1 - i)).z).length() / escala
	if erro > (0.085 if self.outro == null or andando > 0.0 else 0.11) and outro.u >= 1.0 and erro >= erro_o * 0.8: pe.de = pe.onde; pe.giro_de = pe.giro; pe.u = 0.0; pe.dur = 0.24 if erro > 0.25 else 0.36

# ---------- na cama ----------
## Deitado, o peito sobe e desce, e de tempos em tempos a pessoa vira de lado e encolhe as pernas.
func _cama(dt: float) -> void:
	virado = move_toward(virado, vira * deitado, dt * 0.55); var v := smoothstep(0.0, 1.0, absf(virado)) * signf(virado); var f := absf(v)
	var p := esq.get_bone_global_pose(o.pelvis); var eixo := (esq.get_bone_global_pose(o.neck_01).origin - p.origin).normalized()
	p.origin.y += 0.015 * f * escala; p.basis = Basis(eixo, -v * 1.35) * p.basis; esq.set_bone_global_pose(o.pelvis, p)
	var folego := sin(t * TAU / 4.6) * deitado
	for n in COLUNA: var b: int = o[n]; esq.set_bone_pose_rotation(b, esq.get_bone_pose_rotation(b) * Quaternion(Vector3.RIGHT, 0.012 * folego + 0.1 * f))
	for i in 2:                                          # a perna de cima dobra mais
		var j: Dictionary = perna[i]; var cima: float = 1.0 if LADOS[i] * v < 0.0 else 0.6; var h := (esq.get_bone_global_pose(o.pelvis).basis * esq.get_bone_global_rest(o.pelvis).basis.inverse()).orthonormalized() * Vector3.RIGHT
		_girar(j.a, Basis(h, -0.85 * f * cima)); _girar(j.b, Basis(h, 1.35 * f * cima))
		var frente := h.cross(eixo).normalized(); var desce := (frente.cross(esq.get_bone_global_pose(j.b).origin - esq.get_bone_global_pose(j.a).origin)).y; _girar(j.a, Basis(frente, -signf(desce) * f * (0.4 if cima == 1.0 else 0.0)))

# ---------- cabeça ----------
func _cabeca(dt: float, pose: Dictionary) -> void:
	var c := esq.get_bone_global_pose(o.Head); var frente := (c.basis * esq.get_bone_global_rest(o.Head).basis.inverse()) * Vector3.BACK; var alvo := Vector3.ZERO; var quer := Vector2.ZERO
	if olhar != null:
		var d: Vector3 = esq.global_transform.affine_inverse() * (olhar as Vector3) - c.origin; var y := atan2(d.x, d.z)
		if absf(y) < 2.0 and d.length() > 0.05: quer = Vector2(clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.75), clampf(y, -1.15, 1.15)); quer *= 0.35 if toca_rosto else 1.0; alvo = Vector3(quer.x + asin(clampf(frente.y, -1, 1)), wrapf(quer.y - atan2(frente.x, frente.z), -PI, PI), 0) * 0.85
	else: quer = Vector2(-asin(clampf(frente.y, -1, 1)), atan2(frente.x, frente.z))
	var antes := mira.x; var m := mira.vai(alvo, 1.7, 0.8, dt); var h := cabeca.vai(pose.cabeca + Vector3((1.0 - peso_corpo) * 0.2, 0, 0), 2.4, 0.6, dt)
	if absf(alvo.y - antes.y) > 0.5 and mira.v.length() < 0.6: piscou = true        # vira o rosto piscando, como gente
	var r := Vector3(m.x + h.x, m.y + h.y, -h.z + mira.v.y * 0.02)
	_girar(o.neck_01, Basis.from_euler(r * 0.4)); _girar(o.Head, Basis.from_euler(r * 0.6))
	# os olhos chegam primeiro e a cabeça vai atrás
	c = esq.get_bone_global_pose(o.Head); frente = (c.basis * esq.get_bone_global_rest(o.Head).basis.inverse()) * Vector3.BACK
	olhos_alvo = Vector2(clampf(quer.x + asin(clampf(frente.y, -1, 1)), -0.25, 0.3), clampf(wrapf(quer.y - atan2(frente.x, frente.z), -PI, PI), -0.42, 0.42)) if olhar != null else Vector2.ZERO
	olhos = olhos.lerp(olhos_alvo, 1.0 - exp(-dt * 28.0))
	for l in ["eye_l", "eye_r"]: esq.set_bone_pose_rotation(o[l], esq.get_bone_rest(o[l]).basis.get_rotation_quaternion() * Quaternion.from_euler(Vector3(olhos.x, olhos.y, 0)))

# ---------- braços ----------
func _bracos(dt: float, pose: Dictionary, g: Dictionary) -> void:
	var peito := esq.get_bone_global_pose(o.spine_03).basis * esq.get_bone_global_rest(o.spine_03).basis.inverse(); var volta := peito.inverse()
	dt_agora = dt; adianta = lerpf(adianta, fecha_ombros, 1.0 - exp(-dt * 5.0))
	if adianta > 0.01: for i in 2: _girar(o["clavicle_" + "lr"[i]], Basis((peito * Vector3.UP).normalized(), -LADOS[i] * adianta))      # quem abraça traz os ombros para a frente
	volume = molde if fino and molde and molde.pronto() else null
	if volume: ossos_agora = Volume.quadro(volume, esq, o)
	for i in 2:
		var j: Dictionary = braco[i]; var s: float = LADOS[i]; var om := esq.get_bone_global_pose(j.a).origin; var cot := esq.get_bone_global_pose(j.b).origin; var mc := esq.get_bone_global_pose(j.c)
		var base := volta * (mc.origin - om) / comprimento; var m: Variant = pose["e" if i == 0 else "d"]; var w := 0.0; var alvo := base
		if andando > 0.01 and em_pe > 0.5: alvo.z += (base.z - 0.03) * (lerpf(0.25, 0.95, clampf(abre * 0.6 + leve * 0.4, 0.0, 1.0)) * jeito.bracos * lerpf(0.5, 1.1, animo)) * andando; alvo.y += maxf(0.0, base.z) * 0.35 * andando
		var toca: Variant = alvos[i]; if m == null or toca != null: maos_rumo[i] = maos_rumo[i].lerp(volta * (esq.global_transform.basis.orthonormalized().inverse() * (toca.get("rumo", Vector3.ZERO) as Vector3)) if toca != null else Vector3.ZERO, 1.0 - exp(-dt * 8.0))
		var pp := Vector3(s * 0.75, -0.6, -0.35); if toca == null: toque[i] = maos[i].x if maos_prontas else base
		if toca != null:
			w = 1.0; pp = toca.get("polo", pp); toque[i] = (toque[i] as Vector3).move_toward(volta * (esq.global_transform.affine_inverse() * (toca.p as Vector3) - om) / comprimento, dt * (6.0 if toca.has("firme") else 3.2)); alvo = toque[i]; m = toca
			maos_palma[i] = maos_palma[i].lerp((volta * (esq.global_transform.basis.orthonormalized().inverse() * (toca.palma as Vector3))).normalized(), 1.0 - exp(-dt * 10.0)); maos_dedos[i] = maos_dedos[i].lerp(toca.get("dedos", Vector3(0.15, 0.2, 0.05)), 1.0 - exp(-dt * 10.0))
		elif m != null:
			w = m[3]; var q: Vector3 = m[0]
			if g.get("chao", false):
				if g.has("mexe") and i == 1: var f := smoothstep(g.mexe[2] - 0.5, g.mexe[2], gesto_t) * (1.0 - smoothstep(g.mexe[3] - 0.4, g.mexe[3], gesto_t)); q += Vector3(cos(t * TAU * g.mexe[1]), 0, sin(t * TAU * g.mexe[1])) * g.mexe[0] * f
				q.y += chao - esq.global_position.y; q = volta * (q - om) / comprimento
			else:
				if m[1].z > -0.9 and m[4] == Vector3.ZERO and q.z > -0.2: q = Vector3(0.05, -0.9, 0.12).lerp(q, lerpf(0.82, 1.12, abre))
				q += Vector3(sin(t * 2.3 + i) * 0.012, sin(t * 1.7 + i * 2.0) * 0.012 - _pulso.x.x * 0.05, _pulso.x.x * 0.03); if q.x < 0.0: q.x *= meio_ombro
				q.x *= s; var no_rosto: float = smoothstep(-0.12, 0.06, q.y) * float(m[1].z < -0.9)
				if no_rosto > 0.0:                      # mão no rosto acompanha a cabeça quando ela vira
					var hp := esq.get_bone_global_pose(o.Head); var hc := volta * (hp.origin - om) / comprimento; var hr := volta * (hp.basis * esq.get_bone_global_rest(o.Head).basis.inverse()).orthonormalized(); q = q.lerp(hc + hr * (q - hc), no_rosto)
			if not g.get("chao", false) and m[4] == Vector3.ZERO: pp = Vector3(s * 0.5, -1.0, -0.25)      # cotovelo solto, caído, e não aberto feito asa
			if not g.get("chao", false): pp = pp.lerp(Vector3(s * 0.45, -1.0, 0.3), smoothstep(-0.35, 0.1, q.y) * (1.0 - smoothstep(0.1, 0.5, absf(q.x) if q.x * s > 0.0 else 0.0)))      # mão perto do rosto: cotovelo para baixo
			alvo = alvo.lerp(q, w); maos_palma[i] = maos_palma[i].lerp(Vector3(m[1].x * s, m[1].y, m[1].z), 1.0 - exp(-dt * 12.0)); maos_dedos[i] = maos_dedos[i].lerp(m[2], 1.0 - exp(-dt * 14.0)); maos_rumo[i] = maos_rumo[i].lerp(Vector3(m[4].x * s, m[4].y, m[4].z), 1.0 - exp(-dt * 12.0))
		maos_peso[i] = lerpf(maos_peso[i], w, 1.0 - exp(-dt * 12.0)); var mola: Mola = maos[i]
		if not maos_prontas: mola.x = alvo; mola.v = Vector3.ZERO
		var p := mola.vai(alvo, toca.get("firme", 0.0) if toca != null and toca.has("firme") else lerpf(lerpf(2.4, 3.5, pressa), 8.0, andando), 0.85 if m == null or toca != null else lerpf(0.76, 0.55, abre), dt); arrasto[i] = arrasto[i].lerp((mola.v * -0.07).limit_length(0.6), 1.0 - exp(-dt * 16.0)); polos[i] = polos[i].lerp(pp, 1.0 - exp(-dt * 8.0)); var k: float = smoothstep(0.0, 1.0, maos_peso[i])
		var dir := (p * comprimento).normalized(); var meio := volta * (cot - om); var polo := (meio - dir * meio.dot(dir)); polo = polo.normalized() if polo.length() > 0.004 else Vector3(s * 0.4, -0.3, -0.8)
		polo = polo.lerp(polos[i], k)
		braco_dele = []; lado_dele = (esq.global_transform.basis.inverse() * Vector3.UP).normalized() * float(lado[i])
		if outro and outro.ossos_agora and em_pe > 0.5:
			var leva := esq.global_transform.affine_inverse() * outro.esq.global_transform
			for b: Dictionary in outro.braco:
				var pt: Array = [b.a, b.b, b.c, b.d.middle_03].map(func(x): return leva * outro.esq.get_bone_global_pose(x).origin); pt[0] = pt[0].lerp(pt[1], 0.2)
				for q in 3 if cede else 1: braco_dele.append([pt[q], pt[q + 1], [0.058, 0.052, 0.038][q]])
		outro_braco = [] if i == 0 else [esq.get_bone_global_pose(braco[0].a).origin, esq.get_bone_global_pose(braco[0].b).origin, esq.get_bone_global_pose(braco[0].c).origin, esq.get_bone_global_pose(braco[0].d.middle_03).origin]
		if k < 0.99 and maos_livres and em_pe > 0.0: _dedos(i, Vector3(0.28, 0.4, 0.15) + Vector3(0.04, 0.06, 0.0) * sin(t * 0.7 + i * 2.0), em_pe * (1.0 - k))      # mão solta, e não de punho fechado como no clipe
		_encostar(i, om + peito * p * comprimento, peito * polo, k, peito, mc.basis)
	maos_prontas = true

## Leva a mão ao lugar e, se algo do braço entrar no corpo, afasta a mão e abre o cotovelo até só encostar.
func _encostar(i: int, alvo: Vector3, polo: Vector3, k: float, peito: Basis, clipe: Basis) -> void:
	var j: Dictionary = braco[i]; var solta := esq.get_bone_pose_rotation(j.c); var a := esq.get_bone_global_pose(j.a); var b := esq.get_bone_global_pose(j.b); var c := esq.get_bone_global_pose(j.c); polo = polo.normalized(); var resta := outro_braco
	# parte da solução do quadro anterior: assim a mão desliza sobre o corpo em vez de saltar de um lado para o outro
	var quer := alvo; var volta_p := peito.inverse(); var guarda: Array = memoria[i]; var antes: Vector3 = guarda[0]; var antes_p: Vector3 = guarda[1]
	if maos_prontas: alvo += peito * antes * exp(-dt_agora * 5.0); polo = (peito * antes_p).lerp(polo, 1.0 - exp(-dt_agora * 9.0)).normalized()
	var fr: Vector3 = -(peito * maos_palma[i]).normalized()
	if k > 0.01 and volume:                              # lugar dentro do corpo: vem para a frente até a pele, sem escorregar para o lado
		for passo in 14:
			if volume.fora(alvo + (alvo - a.origin).normalized() * 0.05, 0.02, ossos_agora) == Vector3.ZERO: break
			alvo += fr * 0.016
	var fim := 9 if k > 0.01 else 3                      # sem gesto o corpo muda pouco de um quadro para o outro, e a solução anterior já quase serve
	var limpo := false
	for volta in fim + 1:
		outro_braco = resta if volta < 4 else []         # no fim, não entrar no corpo vale mais do que não encostar no outro braço
		if volta == 6: polo = _abrir(i, a.origin, alvo, polo)
		esq.set_bone_global_pose(j.a, a); esq.set_bone_global_pose(j.b, b); esq.set_bone_global_pose(j.c, c); esq.set_bone_pose_rotation(j.c, solta)
		_dobrar(j, alvo, polo, k, true); if k > 0.01: _mao(i, k, peito, clipe)
		if volume == null or volta == fim: break
		var cot := esq.get_bone_global_pose(j.b).origin; var mao := esq.get_bone_global_pose(j.c); var pu := mao.origin; var na_mao := Vector3.ZERO; var no_cot := Vector3.ZERO
		for q: Array in PONTOS_MAO: na_mao = _maior(na_mao, _fora(esq.get_bone_global_pose(j.d[q[0]]) * (q[1] as Vector3), q[2]))
		na_mao = _maior(na_mao, _fora(pu, volume.raios.get("lowerarm2", 0.035)))
		for q: Array in [[0.0, "lowerarm0"], [0.2, "lowerarm0"], [0.45, "lowerarm1"], [0.72, "lowerarm2"]]:
			var s := _fora(cot.lerp(pu, q[0]), volume.raios.get(q[1], 0.04) + 0.01); no_cot = _maior(no_cot, s * (1.0 - q[0])); na_mao = _maior(na_mao, s * q[0])
		no_cot = _maior(no_cot, _fora(a.origin.lerp(cot, 0.8), volume.raios.get("upperarm2", 0.045) - 0.004) * 1.2)
		if na_mao.length() < 0.002 and no_cot.length() < 0.002: limpo = true; break
		if k > 0.5 and na_mao.dot(fr) > 0.1 * na_mao.length(): na_mao = na_mao.lerp(fr * na_mao.length_squared() / maxf(na_mao.dot(fr), na_mao.length() * 0.4), 0.8)      # sai pelo lado das costas da mão
		alvo += na_mao * 1.05; var d := (alvo - a.origin).normalized(); var pl := (cot - a.origin) - d * (cot - a.origin).dot(d); polo = (pl.normalized() * maxf(0.04, pl.length()) + no_cot * 1.6 + na_mao * 0.3).normalized()
		alvo += no_cot * clampf(1.4 - pl.length() / 0.1, 0.0, 1.2) - d * minf(no_cot.length(), 0.03)      # braço esticado não tem cotovelo para abrir: a mão cede e dobra um pouco
	var novo := volta_p * (alvo - quer); var novo_p := volta_p * polo
	if maos_prontas:
		var teto: float = dt_agora * (3.4 + maos[i].v.length() * comprimento) * (1.0 if outro == null else 0.7)
		var passo := novo - antes; var p2 := antes_p.lerp(novo_p, 1.0); var ang := antes_p.angle_to(novo_p) if antes_p.length() > 0.5 else 0.0
		if passo.length() > teto or ang > dt_agora * 40.0:      # nunca mais depressa do que um braço de verdade
			limpo = false; novo = antes + passo.limit_length(teto); if ang > dt_agora * 40.0: p2 = antes_p.lerp(novo_p, dt_agora * 40.0 / ang).normalized()
			novo_p = p2; esq.set_bone_global_pose(j.a, a); esq.set_bone_global_pose(j.b, b); esq.set_bone_global_pose(j.c, c); esq.set_bone_pose_rotation(j.c, solta); _dobrar(j, quer + peito * novo, peito * novo_p, k, true); if k > 0.01: _mao(i, k, peito, clipe)
	if maos_prontas and volume and k > 0.01 and not limpo:             # se ainda sobrou mão dentro do corpo, vale o lugar do quadro anterior
		outro_braco = resta; var s0 := _dentro(j)
		if s0 <= 0.02: segura[i] = 0
		elif segura[i] < 4:
			segura[i] += 1
			var refaz := func(n: Vector3, np: Vector3) -> void: esq.set_bone_global_pose(j.a, a); esq.set_bone_global_pose(j.b, b); esq.set_bone_global_pose(j.c, c); esq.set_bone_pose_rotation(j.c, solta); _dobrar(j, quer + peito * n, peito * np, k, true); _mao(i, k, peito, clipe)
			refaz.call(antes, antes_p); if _dentro(j) < s0 * 0.7: novo = antes; novo_p = antes_p
			else: refaz.call(novo, novo_p)
	memoria[i] = [novo, novo_p]

## Quanto o braço está esticado: 1 é o braço reto.
func braco_reto(i: int) -> float: var j: Dictionary = braco[i]; return 0.0 if braco.is_empty() else esq.get_bone_global_pose(j.a).origin.distance_to(esq.get_bone_global_pose(j.c).origin) / (j.l1 + j.l2)

## Quanto a mão está dentro de algum corpo.
func _dentro(j: Dictionary) -> float:
	var m := Vector3.ZERO; for q: Array in PONTOS_MAO: m = _maior(m, _fora(esq.get_bone_global_pose(j.d[q[0]]) * (q[1] as Vector3), q[2]))
	return m.length()

var memoria := [[Vector3.ZERO, Vector3.ZERO], [Vector3.ZERO, Vector3.ZERO]]; var dt_agora := 0.016

## Quando empurrar aos poucos não resolve, testa o cotovelo em volta do eixo do ombro à mão e fica com o melhor.
func _abrir(i: int, om: Vector3, alvo: Vector3, polo: Vector3) -> Vector3:
	var j: Dictionary = braco[i]; var d := alvo - om; var l := clampf(d.length(), 0.05, (j.l1 + j.l2) * 0.997); d = d.normalized(); var co: float = clampf((j.l1 * j.l1 + l * l - j.l2 * j.l2) / (2.0 * j.l1 * l), -1.0, 1.0); var melhor := polo; var menor := 9.0
	polo = (polo - d * polo.dot(d)).normalized(); if polo.length() < 0.5: return melhor
	for g in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.7, -1.7]:
		var q := polo.rotated(d, g); var c: Vector3 = om + (d * co + q * sqrt(1.0 - co * co)) * j.l1; var soma: float = absf(g) * 0.004 + maxf(0.0, (c - om).normalized().y + 0.2) * 0.2
		for u in [0.0, 0.25, 0.5]: soma += _fora(c.lerp(alvo, u), volume.raios.get("lowerarm%d" % int(u * 3.0), 0.045)).length()
		soma += _fora(om.lerp(c, 0.8), volume.raios.get("upperarm2", 0.045)).length(); if soma < menor: menor = soma; melhor = q
	return melhor

const PONTOS_MAO := [["hand", Vector3(0, 0.05, 0), 0.02], ["hand", Vector3(0, 0.085, 0), 0.018], ["thumb_01", Vector3(0, 0.02, 0), 0.016], ["index_01", Vector3.ZERO, 0.014], ["pinky_01", Vector3.ZERO, 0.012], ["middle_03", Vector3.ZERO, 0.01], ["middle_03", Vector3(0, 0.022, 0), 0.008], ["pinky_03", Vector3(0, 0.018, 0), 0.008], ["ring_03", Vector3(0, 0.02, 0), 0.008], ["index_03", Vector3(0, 0.02, 0), 0.008], ["thumb_03", Vector3(0, 0.02, 0), 0.018]]
static func _maior(a: Vector3, b: Vector3) -> Vector3: return a if a.length_squared() >= b.length_squared() else b
func _fora(p: Vector3, folga: float) -> Vector3:
	folga += 0.013 * (1.0 - em_pe)                         # sentada, a pele da virilha estufa mais do que o mapa sabe
	var r := volume.fora(p, folga, ossos_agora)
	if outro and outro.volume and outro.ossos_agora: var m := outro.esq.global_transform.affine_inverse() * esq.global_transform; r += m.basis.inverse() * outro.volume.fora(m * (p + r), folga + (0.012 if folga > 0.03 else 0.007), outro.ossos_agora)
	for q: Array in braco_dele:                          # nem nos braços de quem está sendo abraçado: o de cima passa por cima
		var c := Geometry3D.get_closest_point_to_segment(p + r, q[0], q[1]); var d := p + r - c; var m: float = folga + q[2] - d.length()
		if m > 0.0: d += lado_dele * 0.08; r += d.normalized() * m
	for q in outro_braco.size() - 1:                     # o outro braço é uma fileira de cilindros
		var a: Vector3 = outro_braco[q]; var b: Vector3 = outro_braco[q + 1]; if q == 0: a = a.lerp(b, 0.5)
		var c := Geometry3D.get_closest_point_to_segment(p + r, a, b); var d := p + r - c; var m: float = folga + [0.053, volume.raios.get("lowerarm1", 0.04) + 0.003, 0.031][q] - d.length()
		if m > 0.0: d.z = maxf(d.z, 0.004) * 1.6; r += d.normalized() * m
	return r

func _mao(i: int, k: float, peito: Basis, clipe: Basis) -> void:
	var j: Dictionary = braco[i]; var s: float = LADOS[i]; var ante := esq.get_bone_global_pose(j.b); var mao := esq.get_bone_global_pose(j.c); var eixo := (mao.origin - ante.origin).normalized()
	var palma: Vector3 = (peito * maos_palma[i]).normalized(); var dedo: Vector3 = (eixo + peito * (arrasto[i] + maos_rumo[i] * 1.6)).normalized()      # o pulso solto chega depois do braço
	palma = palma - dedo * palma.dot(dedo); if palma.length() < 0.15: palma = mao.basis.x * s; palma -= dedo * palma.dot(dedo)
	if palma.length() < 0.05: palma = dedo.cross(peito * Vector3.BACK if absf(dedo.dot(peito * Vector3.BACK)) < 0.9 else peito * Vector3.UP)
	palma = palma.normalized(); dedo = (dedo - palma * 0.12).normalized(); palma = (palma - dedo * palma.dot(dedo)).normalized()
	var x := palma * s; var quer := Basis(x, dedo, x.cross(dedo)).orthonormalized(); var atual := mao.basis.orthonormalized()
	# metade do giro do pulso vai para o antebraço, para a pele não torcer
	var rel := quer * atual.inverse(); var q := rel.get_rotation_quaternion(); var tw := 2.0 * atan2(Vector3(q.x, q.y, q.z).dot(eixo), q.w); tw = wrapf(tw, -PI, PI)
	_girar(j.b, Basis(eixo, clampf(tw, -2.2, 2.2) * 0.5 * k)); mao = esq.get_bone_global_pose(j.c)
	esq.set_bone_global_pose(j.c, Transform3D(mao.basis.orthonormalized().slerp(quer, k), mao.origin))
	_dedos(i, maos_dedos[i], k)

func _dedos(i: int, d: Vector3, k: float) -> void:
	var l: String = "_" + "lr"[i]
	for n in ["index", "middle", "ring", "pinky", "thumb"]:
		var a: float = d.x if n == "index" else d.z if n == "thumb" else d.y * (1.0 if n == "middle" else 1.06 if n == "ring" else 1.12)
		for f in [1, 2, 3]: var b: int = o["%s_0%d%s" % [n, f, l]]; esq.set_bone_pose_rotation(b, esq.get_bone_pose_rotation(b).slerp(esq.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, a * [0.75, 1.0, 0.7][f - 1]), k))

## Dobra um braço ou uma perna até a ponta chegar em alvo. O joelho ou cotovelo aponta para polo.
func _dobrar(j: Dictionary, alvo: Vector3, polo: Vector3, k: float, macio: bool) -> void:
	var a := esq.get_bone_global_pose(j.a); var b := esq.get_bone_global_pose(j.b); var c := esq.get_bone_global_pose(j.c); var d := alvo - a.origin
	var l := clampf(d.length(), absf(j.l1 - j.l2) + 0.02, (j.l1 + j.l2) * 0.997); d = d.normalized() if d.length() > 0.001 else Vector3.DOWN; polo -= d * polo.dot(d); if polo.length() < 0.001: polo = d.cross(Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.UP)
	polo = polo.normalized()
	var co: float = clampf((j.l1 * j.l1 + l * l - j.l2 * j.l2) / (2.0 * j.l1 * l), -1.0, 1.0); var meio: Vector3 = a.origin + (d * co + polo * sqrt(1.0 - co * co)) * j.l1; var fim := a.origin + d * l
	var n := polo.cross(d); var d1 := (meio - a.origin).normalized(); var d2 := (fim - meio).normalized(); var b1: Basis = _quadro(d1, n) * j.r1; var b2: Basis = _quadro(d2, n) * j.r2
	if macio and k < 1.0:                                # sem gesto, só leva o osso do clipe junto, sem mudar a torção dele
		var v1 := (b.origin - a.origin).normalized(); var v2 := (c.origin - b.origin).normalized()
		b1 = (Basis(Quaternion(v1, d1)) * a.basis).orthonormalized().slerp(b1.orthonormalized(), k); b2 = (Basis(Quaternion(v2, d2)) * b.basis).orthonormalized().slerp(b2.orthonormalized(), k)
	esq.set_bone_global_pose(j.a, Transform3D(b1.orthonormalized(), a.origin)); esq.set_bone_global_pose(j.b, Transform3D(b2.orthonormalized(), esq.get_bone_global_pose(j.b).origin))
