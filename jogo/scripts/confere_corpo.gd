extends SceneTree
## Procura braços e mãos que entram no corpo, com a malha de verdade, em todos os gestos.
## ferramentas/godot/godot --headless --path jogo -s res://scripts/confere_corpo.gd [-- corpo=01 roupa=0 gesto=explica vezes=5]
## Confere também um braço contra o outro e as poses de clipe: sentado, deitado, de lado, dançando e as outras.
const CLIPES := {"sentado": "Sitting_Idle", "deitado": "LayToIdle", "de_lado": "LayToIdle", "do_outro_lado": "LayToIdle"}
const TOLERA := 0.012            # em metros: dedos afundam um pouco no tecido, como na vida real
const PULA := 0.16               # mais que isso por quadro, a 30 quadros por segundo, é um tranco
var ult := Vector3.ZERO; var vd: Animador; var ruins := 0; var total := 0
func _init() -> void: Volume.na_hora = true; _tudo.call_deferred()
func _tudo() -> void:
	var op := {}; for a in OS.get_cmdline_user_args(): op[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var corpos: Array = [op.corpo] if op.has("corpo") else ["00", "01", "02", "10", "11", "12", "0crianca", "1crianca", "0idoso", "1idoso"]
	for i in corpos.size(): _corpo(corpos[i], int(op.roupa) if op.has("roupa") else i % 6, op.get("gesto", ""), int(op.get("vezes", "1")))
	print("CORPO fim: %d de %d momentos com o braço dentro do corpo" % [ruins, total]); quit(1 if ruins else 0)

func _corpo(c: String, roupa: int, so: String, vezes: int) -> void:
	var m := Morador.new(); m.fase = c.substr(1) if c.length() > 2 else "jovem"; m.nome = "x"; m.id = 3; root.add_child(m)
	m.vestir({"base": int(c[0]), "corpo": int(c[1]) if c.length() == 2 else 1, "cabelo": 5, "roupa": roupa, "acess": 0, "pele": "#b98058", "corcabelo": "#4a2b1b", "corroupa": "#3f7467", "corbaixo": "#5f638f"})
	var v := m.vida; m.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	vd = v; if OS.has_environment("SEM_VOLUME"): v.molde = null      # contraprova: aqui tem de acusar
	var pele := _malha(m); var linhas := []
	for g: String in _lista(so, vezes):
		v.em_pe = 1.0; v.deitado = 0.0; v.vira = 0.0; v.virado = 0.0; m.anim.speed_scale = 1.0
		if clipes.has(g): v.em_pe = 0.0 if g in CLIPES or clipes[g] in ["Dance_Loop"] or Morador.POSES.find_key(clipes[g]) in Morador.CORPO_TODO else 1.0; v.deitado = 1.0 if CLIPES.get(g, "") == "LayToIdle" else 0.0; v.vira = {"de_lado": 1.0, "do_outro_lado": -1.0}.get(g, 0.0); v.virado = v.vira
		m.atual = ""; m.tocar("Walk" if g == "andar" else clipes.get(g, "Idle"), 0.0); v.soltar(); v.andando = 1.0 if g == "andar" else 0.0; v.olhar = null; v.parar()
		for i in 20 + randi() % 30: _passo(m, v, 1.0 / 30)
		if Gestos.LISTA.has(g): v.fazer(g)
		var dur: float = Gestos.LISTA[g].dur if Gestos.LISTA.has(g) else 3.0 if clipes.has(g) else 2.0; var n := 0; var fundo := 0.0; var onde := ""; var quando := 0.0; var t := 0.0; var salto := 0.0; var quando_s := 0.0
		while t < dur:
			for i in 3:
				var a := [v.onde.hand_r, v.onde.hand_l]; _passo(m, v, 1.0 / 30); for q in 2: var d: float = a[q].distance_to([v.onde.hand_r, v.onde.hand_l][q]); if d > salto and t > 0.0: salto = d; quando_s = t
			t += 0.1; total += 1; var r := _dentro(m.esq, pele); if r[0] > TOLERA: n += 1; ruins += 1
			if r[0] > fundo: fundo = r[0]; onde = r[1]; quando = t
		if salto > PULA and g != "clipe_treinar": linhas.append("%s: tranco de %.0f cm em um quadro, em %.1f s" % [g if g else "parado", salto * 100, quando_s]); ruins += 1
		if fundo > TOLERA: linhas.append("%s %.0f mm %s em %.1f s (%d)" % [g if g else "parado", fundo * 1000, onde, quando, n])
	print("CORPO %s roupa %d: %s" % [c, roupa, "limpo" if linhas.is_empty() else ""]); for l in linhas: print("   ", l)
	m.free()

var clipes := {}
func _lista(so: String, vezes: int) -> Array:
	clipes = CLIPES.duplicate(); for p: String in Morador.POSES: if not p in ["parado", "andar", "sentar", "deitar", "nadar"]: clipes["clipe_" + p] = Morador.POSES[p]
	var um: Array = ["", "andar"] + Gestos.LISTA.keys() + clipes.keys() if so == "" else [so]; var r := []; for i in vezes: r += um
	return r

func _passo(m: Morador, v: Animador, dt: float) -> void:
	v.depois = func(): pass; v.alvos = [null, null]; v.fecha_ombros = 0.0
	if v.gesto == "varre": m._varrer(dt)
	if v.gesto == "cafe": m._beber(dt)
	m.esq.reset_bone_poses(); m.anim.advance(dt); v._process_modification_with_delta(dt)

## Separa os vértices do braço (cotovelo para baixo) e os triângulos do resto do corpo.
func _malha(m: Morador) -> Dictionary:
	var bracos := []; var direito := []; var pos := PackedVector3Array(); var oss := PackedInt32Array(); var pes := PackedFloat32Array(); var tri := PackedInt32Array(); var tri_e := PackedInt32Array(); var tri_d := PackedInt32Array(); var binds := []
	for n in m.malhas:
		if n in ["olhos", "cilios", "sobrancelha", "dentes"] or n.begins_with("cabelo") or n.begins_with("sapato"): continue
		var mi: MeshInstance3D = m.malhas[n]; var a := mi.mesh.surface_get_arrays(0); var p: PackedVector3Array = a[0]; var b: PackedInt32Array = a[Mesh.ARRAY_BONES]; var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]; var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var k := b.size() / p.size(); var sk := mi.skin
		var ob := []; var ib := []
		for i in sk.get_bind_count(): var bn := sk.get_bind_bone(i); ob.append(bn if bn >= 0 else m.esq.find_bone(sk.get_bind_name(i))); ib.append(sk.get_bind_pose(i))
		var tipo := PackedByteArray(); tipo.resize(p.size()); var esq_ := PackedByteArray(); esq_.resize(p.size()); var base := pos.size(); var novo := PackedInt32Array(); novo.resize(p.size())
		for i in p.size():
			var braco := 0.0; var ante := 0.0; var pesos := []
			for q in k:
				var pw: float = w[i * k + q]; if pw <= 0.001: continue
				var o: int = ob[b[i * k + q]]; var nm := m.esq.get_bone_name(o); pesos.append([o, pw, ib[b[i * k + q]] * p[i]])
				if nm.begins_with("upperarm") or nm.begins_with("clavicle"): braco += pw
				elif nm.ends_with("_l") or nm.ends_with("_r"): if not nm.begins_with("thigh") and not nm.begins_with("calf") and not nm.begins_with("foot") and not nm.begins_with("ball") and not nm.begins_with("eye"): ante += pw; braco += pw
			tipo[i] = 2 if ante > 0.85 else 1 if braco > 0.25 else 0
			var fo: Array = pesos.reduce(func(x, y): return x if x[1] > y[1] else y); esq_[i] = int(tipo[i] > 0 and m.esq.get_bone_name(fo[0]).ends_with("_l") and not m.esq.get_bone_name(fo[0]).begins_with("clavicle"))
			if tipo[i] == 2 and i % 5 == 0: bracos.append(pesos); direito.append(m.esq.get_bone_name(fo[0]).ends_with("_r"))
			novo[i] = binds.size(); binds.append(pesos)
		for i in range(0, idx.size(), 3): if esq_[idx[i]] and esq_[idx[i + 1]] and esq_[idx[i + 2]]: for q in 3: tri_e.append(novo[idx[i + q]])
		for i in range(0, idx.size(), 3): if [0, 1, 2].all(func(q): return tipo[idx[i + q]] > 0 and not esq_[idx[i + q]]): for q in 3: tri_d.append(novo[idx[i + q]])
		for i in range(0, idx.size(), 3): if tipo[idx[i]] == 0 and tipo[idx[i + 1]] == 0 and tipo[idx[i + 2]] == 0: tri.append(novo[idx[i]]); tri.append(novo[idx[i + 1]]); tri.append(novo[idx[i + 2]])
	return {"bracos": bracos, "direito": direito, "binds": binds, "tri": tri, "tri_e": tri_e, "tri_d": tri_d}

func _pele(pesos: Array, g: Array) -> Vector3:
	var r := Vector3.ZERO
	for q in pesos: r += (g[q[0]] * q[2]) * q[1]
	return r

func _dentro(e: Skeleton3D, d: Dictionary) -> Array:
	var g := []; for i in e.get_bone_count(): g.append(e.get_bone_global_pose(i))
	var r := _fundo(e, d, d.tri, g, false); var q := _fundo(e, d, d.tri_e, g, true); if q[0] > r[0]: r = [q[0], "no outro braço, " + q[1]]
	if OS.has_environment("PROVA") and r[0] > TOLERA: print("P ", r[1], " p ", ult.snapped(Vector3.ONE * .001), " fundo ", r[0], " volume diz ", vd._fora(ult, 0.0).snapped(Vector3.ONE * .001))
	return r

func _fundo(e: Skeleton3D, d: Dictionary, tri: PackedInt32Array, g: Array, so_direito: bool) -> Array:
	var vs := {}; for i in tri: if not vs.has(i): vs[i] = _pele(d.binds[i], g)
	var f := PackedVector3Array(); f.resize(tri.size()); var cx := AABB(vs[tri[0]], Vector3.ZERO); for i in tri.size(): f[i] = vs[tri[i]]; cx = cx.expand(f[i])
	var tm := TriangleMesh.new(); tm.create_from_faces(f); var fundo := 0.0; var onde := ""
	for n in d.bracos.size():
		if so_direito and not d.direito[n]: continue
		var b: Array = d.bracos[n]; var p := _pele(b, g); var perto := 9.0; var dentro := 0; if not cx.has_point(p): continue
		for dir in [Vector3(1, 0.03, 0.02), Vector3(-1, 0.03, 0.02), Vector3(0.02, 0.03, 1), Vector3(0.02, 0.03, -1), Vector3(0.7, 0.02, 0.7), Vector3(-0.7, 0.02, 0.7), Vector3(0.7, 0.02, -0.7), Vector3(-0.7, 0.02, -0.7)]:
			var h := tm.intersect_ray(p, dir.normalized()); if h.is_empty(): dentro = -9; break
			if (h.normal as Vector3).dot(dir) < 0.0: dentro += 1
			perto = minf(perto, p.distance_to(h.position))
		if dentro >= 5 and perto > fundo: fundo = perto; ult = p; var forte: Array = b.reduce(func(x, y): return x if x[1] > y[1] else y); onde = e.get_bone_name(forte[0]) + " a %.0f cm da junta" % (p.distance_to(g[forte[0]].origin) * 100)
	return [fundo, onde]
