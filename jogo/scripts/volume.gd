class_name Volume
## O volume do corpo, medido na malha que a pessoa veste. Serve para mãos e braços encostarem sem entrar.
##
## O tronco e a cabeça viram um mapa de raios em volta da coluna, com o corpo em repouso; cada coxa e cada canela, outro em volta do osso.
## Para testar um ponto, ele é levado de volta ao repouso pelos ossos do momento e comparado com o mapa.
const FATIAS := 32                   # ângulos em volta do corpo
const PASSO := 0.02                  # altura de cada fatia, em metros
const COLUNA := ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head"]
static var guardados := {}

class Raios:
	var y0 := 0.0; var topo := 99.0; var linhas := 0; var cx := PackedFloat32Array(); var cz := PackedFloat32Array(); var r := PackedFloat32Array()
	func raio(y: float, a: float) -> float:
		var l := (y - y0) / PASSO; if l < 0.0 or l >= linhas - 1: return 0.0
		var i := int(l); var f := l - i; a = fposmod(a / TAU, 1.0) * FATIAS; var j := int(a) % FATIAS; var g := a - floorf(a); var j2 := (j + 1) % FATIAS
		return lerpf(lerpf(r[i * FATIAS + j], r[i * FATIAS + j2], g), lerpf(r[i * FATIAS + FATIAS + j], r[i * FATIAS + FATIAS + j2], g), f)
	func eixo(y: float) -> Vector2: var l := clampf((y - y0) / PASSO, 0.0, linhas - 1.001); var i := int(l); return Vector2(cx[i], cz[i]).lerp(Vector2(cx[i + 1], cz[i + 1]), l - i)
	## Quanto falta para o ponto sair, em metros, ou zero se já está fora.
	func sai(p: Vector3, folga: float) -> Vector3:
		var e := eixo(p.y); var d := Vector2(p.x - e.x, p.z - e.y); var q := d.length(); var m := raio(p.y, atan2(d.x, d.y)); if m <= 0.0 or q >= m + folga: return Vector3.ZERO
		var n := d / q if q > 0.001 else Vector2(0, 1); var falta := m + folga - q
		if p.y > topo: for k in [1, 2, 3]:              # em cima do ombro, sair para o alto é mais curto
			var h: float = k * PASSO; if h + folga >= falta: break
			var e2 := eixo(p.y + h); var d2 := Vector2(p.x - e2.x, p.z - e2.y); if d2.length() > raio(p.y + h, atan2(d2.x, d2.y)): return Vector3(0, h + folga, 0)
		return Vector3(n.x, 0, n.y) * falta

var tronco := Raios.new(); var pernas := [Raios.new(), Raios.new(), Raios.new(), Raios.new()]; var altura := PackedFloat32Array(); var base := []; var raios := {}

static func medir(chave: String, esq: Skeleton3D, malhas: Dictionary) -> Volume:
	if not guardados.has(chave):
		var v := Volume.new(); guardados[chave] = v; var rep := {}; var partes := []
		for i in esq.get_bone_count(): rep[String(esq.get_bone_name(i))] = esq.get_bone_global_rest(i)
		for n: String in malhas:
			if n in ["olhos", "cilios", "sobrancelha", "dentes", "chapeu"] or n.begins_with("cabelo") or n.begins_with("sapato"): continue
			var mi: MeshInstance3D = malhas[n]; var ob := []; for i in mi.skin.get_bind_count(): var q := mi.skin.get_bind_bone(i); ob.append(String(esq.get_bone_name(q)) if q >= 0 else String(mi.skin.get_bind_name(i)))
			partes.append([mi.mesh, ob])
		if na_hora: v._medir(rep, partes)
		else: v.tarefa = WorkerThreadPool.add_task(v._medir.bind(rep, partes))
	return guardados[chave]

## A medição leva uns 80 ms, por isso corre fora do quadro. Até ficar pronta, o braço segue sem encostar.
static var na_hora := false; var feito := false; var tarefa := -1
func pronto() -> bool:
	if tarefa >= 0 and WorkerThreadPool.is_task_completed(tarefa): WorkerThreadPool.wait_for_task_completion(tarefa); tarefa = -1; feito = true
	return feito

func _medir(rep: Dictionary, partes: Array) -> void:
	for n in COLUNA: altura.append(rep[n].origin.y)
	for l: Array in [["thigh_l", "calf_l"], ["thigh_r", "calf_r"], ["calf_l", "foot_l"], ["calf_r", "foot_r"]]:      # coxas e canelas: y ao longo do osso
		var a: Vector3 = rep[l[0]].origin; var d: Vector3 = (a - rep[l[1]].origin).normalized(); var x := (Vector3.RIGHT - d * d.x).normalized(); base.append(Transform3D(Basis(x, d, x.cross(d)), a).affine_inverse())
	var pts := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]; var ossos := {}
	for q2: Array in partes:
		var m: Array = q2[0].surface_get_arrays(0); var p: PackedVector3Array = m[0]; var b: PackedInt32Array = m[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = m[Mesh.ARRAY_WEIGHTS]; var idx: PackedInt32Array = m[Mesh.ARRAY_INDEX]; var k := b.size() / p.size(); var ob: Array = q2[1]
		var de := PackedByteArray(); de.resize(p.size())
		for i in p.size():
			var braco := 0.0; var cl := 0.0; var cr := 0.0; var forte := ""; var fw := 0.0; var baixo := 0.0; var bl := 0.0
			for q in k:
				var pw := w[i * k + q]; if pw <= 0.001: continue
				var o: String = ob[b[i * k + q]]; if pw > fw: fw = pw; forte = o
				if o.begins_with("thigh_l"): cl += pw
				elif o.begins_with("thigh_r"): cr += pw
				elif o.begins_with("calf_l"): bl += pw
				elif o.begins_with("calf") or o.begins_with("foot") or o.begins_with("ball"): baixo += pw
				elif (o.ends_with("_l") or o.ends_with("_r")) and not o.begins_with("eye") and not o.begins_with("clavicle"): braco += pw
			de[i] = 9 if braco > 0.35 else 3 if bl > 0.55 else 4 if baixo > 0.55 else 1 if cl > 0.55 else 2 if cr > 0.55 else 0
			if forte.begins_with("lowerarm") or forte.begins_with("upperarm"):      # grossura do braço, já com a manga
				var a: Vector3 = rep[forte].origin; var c: Vector3 = rep[forte.replace("upperarm", "lowerarm") if forte.begins_with("upper") else forte.replace("lowerarm", "hand")].origin; var u := (p[i] - a).dot((c - a).normalized()) / a.distance_to(c)
				if u > 0.05 and u < 1.0: var ch: String = forte.get_slice("_", 0) + str(int(u * 3.0)); if not ossos.has(ch): ossos[ch] = []
				if u > 0.05 and u < 1.0: ossos[forte.get_slice("_", 0) + str(int(u * 3.0))].append(p[i].distance_to(a + (c - a) * u))
		for i in range(0, idx.size(), 3):
			var t := de[idx[i]]; if t != de[idx[i + 1]] or t != de[idx[i + 2]] or t == 9:
				if 9 in [de[idx[i]], de[idx[i + 1]], de[idx[i + 2]]]: continue
				t = 0
			var a := p[idx[i]]; var u := p[idx[i + 1]] - a; var v := p[idx[i + 2]] - a; var n2 := clampi(ceili(maxf(u.length(), maxf(v.length(), u.distance_to(v))) / 0.014), 1, 8)
			for x in n2 + 1: for y in n2 + 1 - x: pts[t].append(a + u * (float(x) / n2) + v * (float(y) / n2))
	for c in ossos: ossos[c].sort(); raios[c] = ossos[c][int(ossos[c].size() * 0.85)]
	tronco.topo = lerpf(altura[3], altura[4], 0.6); _mapa(tronco, pts[0]); for i in 4: _mapa(pernas[i], base[i] * pts[i + 1])
	if na_hora: feito = true

func _mapa(m: Raios, p: PackedVector3Array) -> void:
	if p.is_empty(): return
	var a := 9.0; var b := -9.0; for q in p: a = minf(a, q.y); b = maxf(b, q.y)
	m.y0 = a; m.linhas = int((b - a) / PASSO) + 2; m.r.resize(m.linhas * FATIAS); m.r.fill(0.0); var cx := []
	for i in m.linhas: cx.append([9.0, -9.0, 9.0, -9.0])
	for q in p: var c: Array = cx[int((q.y - a) / PASSO)]; c[0] = minf(c[0], q.x); c[1] = maxf(c[1], q.x); c[2] = minf(c[2], q.z); c[3] = maxf(c[3], q.z)
	for i in m.linhas: var c: Array = cx[i] if cx[i][0] < 9.0 else cx[maxi(0, i - 1)]; cx[i] = c; m.cx.append((c[0] + c[1]) / 2 if m != tronco else 0.0); m.cz.append((c[2] + c[3]) / 2)
	for q in p:
		var l := (q.y - a) / PASSO
		for i: int in [int(l), int(l) + 1]:
			if i >= m.linhas: continue
			var d := Vector2(q.x - m.cx[i], q.z - m.cz[i]); var j := roundi(fposmod(atan2(d.x, d.y) / TAU, 1.0) * FATIAS) % FATIAS; m.r[i * FATIAS + j] = maxf(m.r[i * FATIAS + j], d.length())
	for i in m.linhas:                                   # fatias sem nenhum ponto copiam as vizinhas
		for j in FATIAS:
			if m.r[i * FATIAS + j] > 0.0: continue
			for k in range(1, FATIAS / 2): var u := maxf(m.r[i * FATIAS + (j + k) % FATIAS], m.r[i * FATIAS + (j - k + FATIAS) % FATIAS]); if u > 0.0: m.r[i * FATIAS + j] = u; break

## Guarda como os ossos estão agora. Chamar uma vez por quadro, antes de perguntar.
static func quadro(v: Volume, e: Skeleton3D, o: Dictionary) -> Array[Transform3D]:
	var t: Array[Transform3D] = []
	for n in COLUNA: t.append(e.get_bone_global_rest(o[n]) * e.get_bone_global_pose(o[n]).affine_inverse())
	for i in 4:                                          # em pé, a mão não chega na canela: só as coxas contam
		var b: int = o[["thigh_l", "thigh_r", "calf_l", "calf_r"][i]]
		if i == 2 and ["l", "r"].all(func(x): return (e.get_bone_global_pose(o["thigh_" + x]).origin - e.get_bone_global_pose(o["calf_" + x]).origin).normalized().y > 0.75): break
		t.append(v.base[i] * e.get_bone_global_rest(b) * e.get_bone_global_pose(b).affine_inverse())
	return t

## Pontos da pele de frente, do pescoço ao joelho, com os ossos de agora. Em volta de 100: serve para dois corpos não se atravessarem.
func frente(t: Array[Transform3D]) -> PackedVector3Array:
	var r := PackedVector3Array(); var volta := t.map(func(q): return q.affine_inverse())
	for m: Raios in [tronco, pernas[0], pernas[1]]:
		for l in range(1, m.linhas - 1, 3):
			var y := m.y0 + l * PASSO; var i := 0; if m == tronco: while i < 4 and y > altura[i + 1]: i += 1
			if m == tronco and y < altura[0] - 0.02 or m != tronco and y < -0.46: continue
			var f := clampf((y - altura[i]) / maxf(0.001, altura[i + 1] - altura[i]), 0.0, 1.0) if m == tronco else 0.0
			for j in range(-7, 8, 2 if m == tronco else 3):
				var q := m.r[l * FATIAS + (j + FATIAS) % FATIAS]; if q <= 0.0: continue
				var a := j * TAU / FATIAS; var p := Vector3(m.cx[l] + sin(a) * q, y, m.cz[l] + cos(a) * q)
				r.append((volta[i] * p).lerp(volta[i + 1] * p, f) if m == tronco else volta[6 + int(m == pernas[1])] * p)
	return r

## Quanto o corpo de um entra no do outro na direção d, que vai do primeiro para o segundo, em metros.
const PERTO := 0.09                  # começa a sentir o outro a essa distância
static func aperto(a: Animador, b: Animador, d: Vector3) -> float:
	var pior := 0.0
	for par: Array in [[a, b, d], [b, a, -d]]:
		var x: Animador = par[0]; var y: Animador = par[1]; if x.volume == null or y.volume == null or x.ossos_agora.is_empty() or y.ossos_agora.is_empty(): return 0.0
		var leva := y.esq.global_transform.affine_inverse() * x.esq.global_transform; var para := (y.esq.global_transform.basis.inverse() * (par[2] as Vector3)).normalized()
		for p in x.volume.frente(x.ossos_agora):
			var v := y.volume.fora(leva * p, PERTO, y.ossos_agora); var l := v.length(); if l > 0.0: pior = maxf(pior, l / maxf(0.7, -v.dot(para) / l))
	return pior

## Para onde e quanto empurrar um ponto de raio `folga` até sair do corpo. Tudo no espaço do esqueleto.
func fora(p: Vector3, folga: float, t: Array[Transform3D]) -> Vector3:
	var r := Vector3.ZERO; var y := (t[2] * p).y; var i := 0
	if y > altura[3]: y = (t[4] * p).y if y > altura[4] else (t[3] * p).y
	elif y < altura[1]: y = (t[0] * p).y
	while i < 4 and y > altura[i + 1]: i += 1
	var f := clampf((y - altura[i]) / maxf(0.001, altura[i + 1] - altura[i]), 0.0, 1.0) if y > altura[0] else 0.0; var q := (t[i] * p).lerp(t[i + 1] * p, f)
	var s := tronco.sai(q, folga); if s != Vector3.ZERO: r = (t[i].basis.inverse() * s).lerp(t[i + 1].basis.inverse() * s, f)
	for k in t.size() - 6:
		var c := t[6 + k] * (p + r); if c.y > 0.02 or c.y < -0.5: continue
		s = pernas[k].sai(c, folga); if s != Vector3.ZERO: r += t[6 + k].basis.inverse() * s
	return r
