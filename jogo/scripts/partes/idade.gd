extends Parte
## As fases da vida: a idade de cada um da família, os aniversários e a velocidade do tempo.
const NOMES := Criacao.NOMES
const RITMOS := {"desligado": "Desligado", "lento": "Lento", "normal": "Normal", "rapido": "Rápido"}
const PASSO := {"desligado": 0.0, "lento": 0.5, "normal": 1.0, "rapido": 3.0}

func _init() -> void: aba = "Idades"; sistema = "idade"; ordem = 25
func _meus() -> Dictionary: var s: Variant = eu.get("sis", {}).get(sistema); return s if s else {"ritmo": "desligado", "gente": []}
func chave() -> Variant: var s := _meus(); return [s.ritmo, s.gente.map(func(q): return [q.id, q.fase, ceili(_faltam(s, q))])]

func _faltam(s: Dictionary, q: Dictionary) -> float: return maxf(0.0, q.dura - q.dias) / PASSO[s.ritmo] if PASSO[s.ritmo] and q.dura else 0.0
func _quando(s: Dictionary, q: Dictionary) -> String:
	if not q.dura: return "última fase"
	if not PASSO[s.ritmo]: return "não envelhece"
	var d := ceili(_faltam(s, q)); return "aniversário hoje" if d < 1 else "aniversário em %d dia%s" % [d, "" if d == 1 else "s"]

func painel(p: VBoxContainer) -> void:
	var s := _meus(); p.add_child(ui.rot("Fases da vida", 17, Tela.TINTA, true))
	for q in s.gente:
		if not gente.has(int(q.id)): continue
		par(p, gente[int(q.id)].nome, NOMES[q.fase] + ", " + _quando(s, q))
		if q.dura: var h = ui.hor(10); p.add_child(h); h.add_child(ui.barra(100.0 * minf(1.0, q.dias / q.dura), Tela.JADE)); h.add_child(ui.ficha("Comemorar já", false, func(): _comemorar(int(q.id)), "Passa agora para a próxima fase da vida", 13))
	p.add_child(ui.rot("Velocidade do envelhecimento da família", 15, Tela.TINTA, true)); var f = ui.flui(5); p.add_child(f)
	for k in RITMOS: f.add_child(ui.ficha(RITMOS[k], s.ritmo == k, func(): enviar({"t": "ritmo_vida", "v": k}), "", 13))

func na_pessoa(g: Dictionary, l: Array) -> void:
	if g.fase != "idoso" and _meus().gente.any(func(q): return int(q.id) == g.id): l.append({"nome": "Comemorar aniversário", "nota": "vira " + _seguinte(g.fase), "faz": func(): _comemorar(g.id)})

func _seguinte(fase: String) -> String: var o := NOMES.keys(); return NOMES[o[mini(o.find(fase) + 1, o.size() - 1)]].to_lower()
func _comemorar(id: int) -> void:
	var g: Dictionary = gente[id]
	ui.confirmar("Aniversário", "%s passa agora para a próxima fase da vida: %s. Não dá para voltar atrás." % [g.nome.get_slice(" ", 0), _seguinte(g.fase)], "Comemorar", func(): enviar({"t": "aniversario", "id": id}))

## Chamado pelo jogo quando alguém mudou de fase.
func cresceu(g: Dictionary) -> void:
	var c := CPUParticles3D.new(); jogo.add_child(c); c.position = g.no.position + Vector3(0, 2.0, 0); c.one_shot = true; c.explosiveness = 0.95; c.amount = 70; c.lifetime = 2.2; c.direction = Vector3.UP; c.spread = 60; c.initial_velocity_min = 1.5; c.initial_velocity_max = 3.2; c.gravity = Vector3(0, -3.5, 0); c.angular_velocity_min = -300; c.angular_velocity_max = 300
	var q := QuadMesh.new(); q.size = Vector2(0.05, 0.03); var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; q.material = m; c.mesh = q
	var r := Gradient.new(); r.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT; r.offsets = PackedFloat32Array([0.0, 0.34, 0.67]); r.colors = PackedColorArray([Tela.BARRO, Tela.MOSTARDA, Tela.JADE]); c.color_initial_ramp = r; c.finished.connect(c.queue_free); c.emitting = true
	if g.no.position.distance_to(jogo.foco) < 25: jogo.som("festa")
