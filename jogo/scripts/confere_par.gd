extends "res://scripts/confere_corpo.gd"
## Encena abraço, beijo e mãos dadas entre duas pessoas e procura qualquer parte de uma dentro da outra, com a malha de verdade.
## ferramentas/godot/godot --headless --path jogo -s res://scripts/confere_par.gd -- a=01:2 b=11:0 cena=abraco lado=reto
const ICONES := {"abraco": "🤗", "beijo": "💋", "maos": "🤝", "pede": "💍"}
const DURA := {"abraco": 5.0, "beijo": 5.0, "maos": 8.0, "pede": 10.0}
var gente := []; var malha := []; var cena := ""
func _tudo() -> void:
	var op := {"a": "01:2", "b": "11:0", "cena": "abraco", "lado": "reto"}; for q in OS.get_cmdline_user_args(): op[q.get_slice("=", 0)] = q.get_slice("=", 1)
	Morador.cenas = true; cena = op.cena; var pos := [Vector3(-0.5, 0, 0.0), Vector3(0.5, 0, 0.0)] if op.lado == "reto" else [Vector3(-0.5, 0, 0.5), Vector3(0.5, 0, -0.5)]; var rot := []; var d: Vector3 = pos[1] - pos[0]; rot = [atan2(d.x, d.z), atan2(-d.x, -d.z)]
	for i in 2:
		var c: String = (op.a if i == 0 else op.b).get_slice(":", 0); var m := Morador.new(); m.fase = c.substr(1) if c.length() > 2 else "jovem"; m.nome = "x"; m.id = i + 1; root.add_child(m)
		m.vestir({"base": int(c[0]), "corpo": int(c[1]) if c.length() == 2 else 1, "cabelo": 5, "roupa": int((op.a if i == 0 else op.b).get_slice(":", 1)), "acess": 0, "pele": "#b98058", "corcabelo": "#4a2b1b", "corroupa": "#3f7467", "corbaixo": "#5f638f"})
		m.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; gente.append(m); var x := _malha(m); x["corpo"] = _amostra(x); malha.append(x)
	vd = gente[0].vida; var t := 0.0; var prox := 0.0; var piores := {}; var n := 0; var dura: float = DURA[cena]; var ant := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]; var salto := 0.0; var salto_t := 0.0; var quem := ""; var ant_p := [Vector3.ZERO, Vector3.ZERO]
	while t < dura + 2.6:
		t += 1.0 / 30; n += 1; prox -= 1.0 / 30; Morador.relogio = t
		if prox <= 0.0:
			prox = 0.2
			for i in 2: var fala: bool = t > (1.4 if i == 0 else 0.6) and t < 1.4 + dura; gente[i].posicao([i + 1, pos[i].x, 0, pos[i].z, rot[i], "conversar" if fala else "parado", ICONES[cena] if fala and i == 0 else "", 0, 0, 0])
		for m: Morador in gente: m.passo(1.0 / 30, func(_x, _z): return 0.0, false)
		for m: Morador in gente: _passo(m, m.vida, 1.0 / 30)
		for i in 4: var h: Vector3 = gente[i / 2].vida.onde["hand_r" if i % 2 else "hand_l"]; if n > 8 and h.distance_to(ant[i]) > salto: salto = h.distance_to(ant[i]); salto_t = t; quem = "%s%s, corpo %.0f cm" % ["AB"[i / 2], "ed"[i % 2], gente[i / 2].vida.peito.origin.distance_to(ant_p[i / 2]) * 100]
		for i in 2: ant_p[i] = gente[i].vida.peito.origin
		for i in 4: ant[i] = gente[i / 2].vida.onde["hand_r" if i % 2 else "hand_l"]
		if n % 4 == 0 and gente[0].position.distance_to(gente[1].position) < 1.3:
			for i in 2: _cruza(i, t, piores)
			if OS.has_environment("DIZ"): print("%.2f %s dist %.2f junto %.2f perto %.2f vel %.2f and %.2f aperto %.3f" % [t, gente[0].parte, gente[0].position.distance_to(gente[1].position), gente[0].junto_k, gente[0].perto_k, gente[0].vel.length(), gente[0].vida.andando, Volume.aperto(gente[0].vida, gente[1].vida, (gente[1].position - gente[0].position).normalized())], " pes ", gente[0].vida.pes.map(func(q): return snappedf(q.u, 0.01)))
	print("PAR %s %s com %s, %s: %s" % [cena, op.a, op.b, op.lado, "limpo" if piores.is_empty() and salto < PULA else ""])
	if salto >= PULA: print("    tranco de %.0f cm em %.1f s, mão %s" % [salto * 100, salto_t, quem])
	for k in piores: print("    %s %.0f mm em %.1f s (%d)" % [k, piores[k][0] * 1000, piores[k][1], piores[k][2]])
	quit(0 if piores.is_empty() else 1)

## Braços de uma contra os braços da outra ficam à parte, na linha 'braço'.
## Um vértice a cada tanto do tronco, da cabeça e das pernas.
func _amostra(x: Dictionary) -> Array:
	var r := []; var visto := {}
	for q in range(0, x.tri.size(), 13): if not visto.has(x.tri[q]): visto[x.tri[q]] = true; r.append(x.binds[x.tri[q]])
	return r

## Partes da pessoa i dentro da outra.
func _cruza(i: int, t: float, piores: Dictionary) -> void:
	var a: Morador = gente[i]; var b: Morador = gente[1 - i]; var ga := []; var gb := []; var leva := b.esq.global_transform.affine_inverse() * a.esq.global_transform
	for q in a.esq.get_bone_count(): ga.append(leva * a.esq.get_bone_global_pose(q))
	for q in b.esq.get_bone_count(): gb.append(b.esq.get_bone_global_pose(q))
	var tm := _solido(malha[1 - i], malha[1 - i].tri, gb)
	for parte: String in ["bracos", "corpo"]:
		var fundo := 0.0; var onde := ""
		for w: Array in malha[i][parte]:
			var p := _pele(w, ga); if not tm[1].has_point(p): continue
			var f := _afunda(tm[0], p); if f > fundo: fundo = f; var forte: Array = w.reduce(func(x, y): return x if x[1] > y[1] else y); onde = a.esq.get_bone_name(forte[0])
		if fundo > TOLERA:
			var k := "%s de %s" % [onde.get_slice("_", 0) if parte == "bracos" else onde, "AB"[i]]; var v: Array = piores.get(k, [0.0, 0.0, 0]); piores[k] = [maxf(v[0], fundo), t if fundo > v[0] else v[1], v[2] + 1]
	for l in ["tri_e", "tri_d"]:
		var tb := _solido(malha[1 - i], malha[1 - i][l], gb); var fundo := 0.0; var onde := ""
		for w: Array in malha[i].bracos:
			var p := _pele(w, ga); if not tb[1].has_point(p): continue
			var f := _afunda(tb[0], p); if f > fundo: fundo = f; onde = a.esq.get_bone_name(w.reduce(func(x, y): return x if x[1] > y[1] else y)[0]) + " perto de " + _osso_perto(b, p)
		if fundo > TOLERA: var k := "%s de %s" % [onde, "AB"[i]]; var v: Array = piores.get(k, [0.0, 0.0, 0]); piores[k] = [maxf(v[0], fundo), t if fundo > v[0] else v[1], v[2] + 1]

func _osso_perto(b: Morador, p: Vector3) -> String:
	var r := ""; var d := 9.0
	for n in ["upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r"]:
		var q := b.esq.get_bone_global_pose(b.esq.find_bone(n)); var m := (q * Vector3(0, 0.12, 0)).distance_to(p); if m < d: d = m; r = n
	return r

func _solido(d: Dictionary, tri: PackedInt32Array, g: Array) -> Array:
	var vs := {}; for i in tri: if not vs.has(i): vs[i] = _pele(d.binds[i], g)
	var f := PackedVector3Array(); f.resize(tri.size()); var cx := AABB(vs[tri[0]], Vector3.ZERO); for i in tri.size(): f[i] = vs[tri[i]]; cx = cx.expand(f[i])
	var tm := TriangleMesh.new(); tm.create_from_faces(f); return [tm, cx]
func _afunda(tm: TriangleMesh, p: Vector3) -> float:
	var perto := 9.0; var dentro := 0
	for dir in [Vector3(1, 0.03, 0.02), Vector3(-1, 0.03, 0.02), Vector3(0.02, 0.03, 1), Vector3(0.02, 0.03, -1), Vector3(0.7, 0.02, 0.7), Vector3(-0.7, 0.02, 0.7), Vector3(0.7, 0.02, -0.7), Vector3(-0.7, 0.02, -0.7)]:
		var h := tm.intersect_ray(p, dir.normalized()); if h.is_empty(): return 0.0
		if (h.normal as Vector3).dot(dir) < 0.0: dentro += 1
		perto = minf(perto, p.distance_to(h.position))
	return perto if dentro >= 5 else 0.0
