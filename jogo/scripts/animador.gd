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
# ---- jeito próprio de cada pessoa
var jeito := {"quadril": 1.0, "bracos": 1.0, "ginga": 1.0, "curvado": 0.0, "ritmo": 1.0}
var gesto := ""; var gesto_t := 0.0; var gesto_v := 1.0; var rindo := false; var surpreso := false; var mastigando := false; var piscou := false

var onde := {"Head": Vector3.ZERO, "hand_r": Vector3.ZERO, "foot_l": Vector3.ZERO, "foot_r": Vector3.ZERO}      # onde cada ponta ficou de verdade; fora daqui o esqueleto só mostra o clipe
var esq: Skeleton3D; var o := {}; var t := 0.0; var pes := [Pe.new(), Pe.new()]; var apoio := 0; var troca := 2.0; var solto := true
var maos := [Mola.new(), Mola.new()]; var maos_peso := [0.0, 0.0]; var maos_palma := [Vector3.LEFT, Vector3.RIGHT]; var maos_dedos := [Vector3.ZERO, Vector3.ZERO]; var maos_prontas := false
var tronco := Mola.new(); var cabeca := Mola.new(); var quadril := Mola.new(); var mira := Mola.new(); var ombros := Mola.new(); var olhos := Vector2.ZERO; var olhos_alvo := Vector2.ZERO
var perna := []; var braco := []; var comprimento := 0.45; var tornozelo := 0.09

func preparar(e: Skeleton3D, esc: float, semente: int) -> Animador:
	esq = e; escala = esc; active = false; e.add_child(self)
	for i in e.get_bone_count(): o[e.get_bone_name(i)] = i
	for l in ["l", "r"]:
		perna.append(_junta(["thigh_" + l, "calf_" + l, "foot_" + l], Vector3.RIGHT)); braco.append(_junta(["upperarm_" + l, "lowerarm_" + l, "hand_" + l], Vector3.ZERO))
	comprimento = braco[0].l1 + braco[0].l2; tornozelo = e.get_bone_global_rest(o.foot_l).origin.y
	var s := RandomNumberGenerator.new(); s.seed = semente * 7919 + 13; t = s.randf() * 20.0; troca = s.randf_range(1.0, 5.0); apoio = s.randi() % 2
	jeito = {"quadril": s.randf_range(0.6, 1.5), "bracos": s.randf_range(0.85, 1.35), "ginga": s.randf_range(0.7, 1.3), "curvado": s.randf_range(-0.04, 0.05), "ritmo": s.randf_range(0.93, 1.07)}
	return self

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
	var pose := {"d": null, "e": null, "tronco": Vector3.ZERO, "cabeca": Vector3.ZERO}; var g := {}
	if gesto:
		g = Gestos.LISTA[gesto]; gesto_t += dt * gesto_v
		if gesto_t >= g.dur:
			if g.get("laco", false): gesto_t = fmod(gesto_t, g.dur)
			else: gesto = ""; g = {}
		if g: pose = Gestos.em(g, gesto_t)
	rindo = g.get("ri", false) and gesto_t > 0.2 and gesto_t < g.dur - 0.5; surpreso = g.get("surpresa", false) and gesto_t > 0.1 and gesto_t < g.dur - 0.6
	mastigando = g.has("mastiga") and gesto_t > g.mastiga[0] and gesto_t < g.mastiga[1]
	var pe_clipe := [esq.get_bone_global_pose(perna[0].c), esq.get_bone_global_pose(perna[1].c)]
	_corpo(dt, pose, g); _pernas(dt, pe_clipe); _cabeca(dt, pose); _bracos(dt, pose, g)
	for n in onde: onde[n] = esq.global_transform * esq.get_bone_global_pose(o[n]).origin

func _girar(b: int, q: Basis) -> void: var p := esq.get_bone_global_pose(b); p.basis = q * p.basis; esq.set_bone_global_pose(b, p)

# ---------- tronco ----------
func _corpo(dt: float, pose: Dictionary, g: Dictionary) -> void:
	var parado := (1.0 - andando) * em_pe; troca -= dt
	if troca <= 0: troca = randf_range(3.0, 8.0); apoio = 1 - apoio
	# o clipe parado tem pose de luta; aqui o corpo volta a ficar de frente
	for q in [["pelvis", 1.0], ["spine_01", 1.0], ["spine_02", 1.0], ["spine_03", 1.0], ["neck_01", 0.7]]:
		var b: int = o[q[0]]; esq.set_bone_pose_rotation(b, esq.get_bone_pose_rotation(b).slerp(esq.get_bone_rest(b).basis.get_rotation_quaternion(), q[1] * parado))
	var lado: float = LADOS[apoio]; var ginga := sin(t * 0.9) * 0.006
	var alvo := Vector3(lado * 0.034 * jeito.quadril + ginga, -0.012, lado * 0.075 * jeito.quadril) * parado + Vector3(0, -0.034, 0) * andando
	var q := quadril.vai(alvo, 0.9 if andando < 0.5 else 3.0, 0.85, dt)
	var p := esq.get_bone_global_pose(o.pelvis); var desce: float = maxf(0.0, pose.tronco.x) * 0.1 * parado
	p.origin = p.origin.lerp(Vector3(0, esq.get_bone_global_rest(o.pelvis).origin.y, -0.045 * escala), parado)
	p.origin += Vector3(q.x, q.y - desce, -desce * 0.9) * escala; p.basis = Basis(Vector3.BACK, q.z) * p.basis; esq.set_bone_global_pose(o.pelvis, p)
	var folego := sin(t * TAU / (3.6 * jeito.ritmo)); var riso := sin(t * 27.0) * 0.022 if rindo else 0.0
	var tr := tronco.vai(pose.tronco + Vector3(jeito.curvado + (1.0 - peso_corpo) * 0.16 + andando * 0.07 + riso, sin(t * 0.37) * 0.02 * parado, 0), 2.1, 0.62, dt)
	for i in 3:
		var k: float = [0.3, 0.35, 0.35][i]
		_girar(o[COLUNA[i]], Basis.from_euler(Vector3(tr.x * k - folego * 0.007 * i, tr.y * k, -tr.z * k - q.z * [0.7, 0.3, 0.12][i] - curva * 0.012 * andando)))
	var om := ombros.vai(Vector3(g.get("ombros", 0.0) * minf(1.0, minf(gesto_t * 3.0, maxf(0.0, g.get("dur", 0.0) - gesto_t) * 2.0)) + folego * 0.0035, 0, 0), 2.6, 0.7, dt)
	for i in 2: _girar(o["clavicle_" + "lr"[i]], Basis(Vector3.BACK, LADOS[i] * om.x * 3.0))

# ---------- pés ----------
func _pernas(dt: float, clipe: Array) -> void:
	var mundo := esq.global_transform; var volta := mundo.affine_inverse(); var giro_corpo := mundo.basis.get_euler().y; var parado := (1.0 - andando) * em_pe; var piso := chao - mundo.origin.y
	for i in 2:
		var pe: Pe = pes[i]; var s: float = LADOS[i]; var c: Transform3D = clipe[i]; var cp := c.origin
		# pé do clipe: baixado até o chão e com o passo esticado para a velocidade de verdade
		if andando > 0.01: cp.x = lerpf(cp.x, s * 0.075 * escala, 0.5 * andando); cp.z = lerpf(cp.z, (cp.z + 0.06 * escala) * passada - 0.06 * escala, andando)
		cp.y = maxf(cp.y - (SOLA + 0.022) * escala, tornozelo + piso * em_pe)
		var cb := Basis(Vector3.RIGHT, -0.2) * c.basis
		if parado < 0.02 or solto:
			pe.onde = mundo * Vector3(cp.x, 0, cp.z); pe.giro = giro_corpo + s * 0.1; pe.u = 1.0
			if solto: pe.onde = mundo * _neutro(i); pe.giro = giro_corpo + _abertura(i)
		else: _pisar(i, dt, mundo, giro_corpo)
		# pé plantado: fica onde pisou, mesmo que o corpo balance
		var u := pe.u; var arco := sin(PI * u) if u < 1.0 else 0.0; var pl := volta * pe.onde; pl.y = tornozelo + piso + arco * 0.055 * escala
		var gp := wrapf(pe.giro - giro_corpo, -PI, PI); var pb := Basis(Vector3.UP, gp) * Basis(Vector3.RIGHT, arco * 0.35 * (1.0 if u < 0.5 else -0.5)) * esq.get_bone_global_rest(perna[i].c).basis
		var alvo := cp.lerp(pl, parado); var b := cb.orthonormalized().slerp(pb.orthonormalized(), parado)
		_dobrar(perna[i], alvo, Basis(Vector3.UP, gp * parado) * Vector3(s * 0.12, 0.45, 1.0), 1.0, false)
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
	if erro > 0.085 and outro.u >= 1.0 and erro >= erro_o * 0.8: pe.de = pe.onde; pe.giro_de = pe.giro; pe.u = 0.0; pe.dur = 0.24 if erro > 0.25 else 0.36

# ---------- cabeça ----------
func _cabeca(dt: float, pose: Dictionary) -> void:
	var c := esq.get_bone_global_pose(o.Head); var frente := (c.basis * esq.get_bone_global_rest(o.Head).basis.inverse()) * Vector3.BACK; var alvo := Vector3.ZERO; var quer := Vector2.ZERO
	if olhar != null:
		var d: Vector3 = esq.global_transform.affine_inverse() * (olhar as Vector3) - c.origin; var y := atan2(d.x, d.z)
		if absf(y) < 2.0 and d.length() > 0.05: quer = Vector2(clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.75), clampf(y, -1.15, 1.15)); alvo = Vector3(quer.x + asin(clampf(frente.y, -1, 1)), wrapf(quer.y - atan2(frente.x, frente.z), -PI, PI), 0) * 0.85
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
	for i in 2:
		var j: Dictionary = braco[i]; var s: float = LADOS[i]; var om := esq.get_bone_global_pose(j.a).origin; var cot := esq.get_bone_global_pose(j.b).origin; var mc := esq.get_bone_global_pose(j.c)
		var base := volta * (mc.origin - om) / comprimento; var m: Variant = pose["e" if i == 0 else "d"]; var w := 0.0; var alvo := base
		if andando > 0.01 and em_pe > 0.5: alvo.z += (base.z - 0.03) * (0.55 * jeito.bracos) * andando; alvo.y += maxf(0.0, base.z) * 0.35 * andando
		if m != null:
			w = m[3]; var q: Vector3 = m[0]
			if g.get("chao", false):
				if g.has("mexe") and i == 1: var f := smoothstep(g.mexe[2] - 0.5, g.mexe[2], gesto_t) * (1.0 - smoothstep(g.mexe[3] - 0.4, g.mexe[3], gesto_t)); q += Vector3(cos(t * TAU * g.mexe[1]), 0, sin(t * TAU * g.mexe[1])) * g.mexe[0] * f
				q.y += chao - esq.global_position.y; q = volta * (q - om) / comprimento
			else: q.x *= s
			alvo = alvo.lerp(q, w); maos_palma[i] = maos_palma[i].lerp(Vector3(m[1].x * s, m[1].y, m[1].z), 1.0 - exp(-dt * 12.0)); maos_dedos[i] = maos_dedos[i].lerp(m[2], 1.0 - exp(-dt * 14.0))
		maos_peso[i] = lerpf(maos_peso[i], w, 1.0 - exp(-dt * 12.0)); var mola: Mola = maos[i]
		if not maos_prontas: mola.x = alvo; mola.v = Vector3.ZERO
		var p := mola.vai(alvo, lerpf(2.9, 8.0, andando), 0.68 if m != null else 0.85, dt); var k: float = smoothstep(0.0, 1.0, maos_peso[i])
		var dir := (p * comprimento).normalized(); var meio := volta * (cot - om); var polo := (meio - dir * meio.dot(dir)); polo = polo.normalized() if polo.length() > 0.004 else Vector3(s * 0.4, -0.3, -0.8)
		polo = polo.lerp(Vector3(s * 0.75, -0.6, -0.35), k)
		_dobrar(j, om + peito * p * comprimento, peito * polo, k, true, cot)
		if k > 0.01: _mao(i, k, peito, mc.basis)
	maos_prontas = true

func _mao(i: int, k: float, peito: Basis, clipe: Basis) -> void:
	var j: Dictionary = braco[i]; var s: float = LADOS[i]; var ante := esq.get_bone_global_pose(j.b); var mao := esq.get_bone_global_pose(j.c); var eixo := (mao.origin - ante.origin).normalized()
	var palma: Vector3 = (peito * maos_palma[i]).normalized(); var dedo := eixo
	palma = palma - dedo * palma.dot(dedo); if palma.length() < 0.15: palma = mao.basis.x * s
	palma = palma.normalized(); dedo = (dedo - palma * 0.12).normalized(); palma = (palma - dedo * palma.dot(dedo)).normalized()
	var x := palma * s; var quer := Basis(x, dedo, x.cross(dedo)); var atual := mao.basis.orthonormalized()
	# metade do giro do pulso vai para o antebraço, para a pele não torcer
	var rel := quer * atual.inverse(); var q := rel.get_rotation_quaternion(); var tw := 2.0 * atan2(Vector3(q.x, q.y, q.z).dot(eixo), q.w); tw = wrapf(tw, -PI, PI)
	_girar(j.b, Basis(eixo, clampf(tw, -2.2, 2.2) * 0.5 * k)); mao = esq.get_bone_global_pose(j.c)
	esq.set_bone_global_pose(j.c, Transform3D(mao.basis.orthonormalized().slerp(quer, k), mao.origin))
	var l: String = "_" + "lr"[i]; var d: Vector3 = maos_dedos[i]
	for n in ["index", "middle", "ring", "pinky", "thumb"]:
		var a: float = d.x if n == "index" else d.z if n == "thumb" else d.y * (1.0 if n == "middle" else 1.06 if n == "ring" else 1.12)
		for f in [1, 2, 3]: var b: int = o["%s_0%d%s" % [n, f, l]]; esq.set_bone_pose_rotation(b, esq.get_bone_pose_rotation(b).slerp(esq.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, a * [0.75, 1.0, 0.7][f - 1]), k))

## Dobra um braço ou uma perna até a ponta chegar em alvo. O joelho ou cotovelo aponta para polo.
func _dobrar(j: Dictionary, alvo: Vector3, polo: Vector3, k: float, macio: bool, cot := Vector3.ZERO) -> void:
	var a := esq.get_bone_global_pose(j.a); var b := esq.get_bone_global_pose(j.b); var c := esq.get_bone_global_pose(j.c); var d := alvo - a.origin
	var l := clampf(d.length(), absf(j.l1 - j.l2) + 0.02, (j.l1 + j.l2) * 0.997); d = d.normalized(); polo = (polo - d * polo.dot(d)).normalized()
	var co: float = clampf((j.l1 * j.l1 + l * l - j.l2 * j.l2) / (2.0 * j.l1 * l), -1.0, 1.0); var meio: Vector3 = a.origin + (d * co + polo * sqrt(1.0 - co * co)) * j.l1; var fim := a.origin + d * l
	var n := polo.cross(d); var d1 := (meio - a.origin).normalized(); var d2 := (fim - meio).normalized(); var b1: Basis = _quadro(d1, n) * j.r1; var b2: Basis = _quadro(d2, n) * j.r2
	if macio and k < 1.0:                                # sem gesto, só leva o osso do clipe junto, sem mudar a torção dele
		var v1 := (b.origin - a.origin).normalized(); var v2 := (c.origin - b.origin).normalized()
		b1 = (Basis(Quaternion(v1, d1)) * a.basis).orthonormalized().slerp(b1.orthonormalized(), k); b2 = (Basis(Quaternion(v2, d2)) * b.basis).orthonormalized().slerp(b2.orthonormalized(), k)
	esq.set_bone_global_pose(j.a, Transform3D(b1.orthonormalized(), a.origin)); esq.set_bone_global_pose(j.b, Transform3D(b2.orthonormalized(), esq.get_bone_global_pose(j.b).origin))
