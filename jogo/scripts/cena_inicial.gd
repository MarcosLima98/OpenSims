class_name CenaInicial extends Node3D
## Vista atrás da tela inicial e da criação: um domingo de churrasco na casa dos vizinhos.
const FLORES := ["d8436f", "e8b22e", "e8734a", "f3ead6", "b455a0"]
var r := RandomNumberGenerator.new(); var tempo := 0.0; var criancas: Array[Morador] = []; var turma: Array[Morador] = []
var bola := Node3D.new(); var rabo: Node3D

func montar() -> CenaInicial:
	r.seed = 7
	if Objetos.pecas.is_empty(): Objetos.pecas = JSON.parse_string(FileAccess.get_file_as_string("res://arte/pecas.json"))
	_chao(); _bairro(); _casa(); _jardim(); _mesa(); _festa(); _miudezas(); _gente(); _cao(Vector3(-0.9, 0, 0.35), 0.7)
	return self

## As crianças correm atrás da bola pela calçada, o cachorro abana o rabo e todos piscam.
func _process(dt: float) -> void:
	tempo += dt
	for k in criancas.size() + 1:
		var a := -tempo * 0.42 - (k - 1) * 0.36; var p := Vector3(-0.8 + cos(a) * 4.6, 0.13, 1.95 + sin(a) * 0.4); var d := Vector3(sin(a) * 4.6, 0, -cos(a) * 0.4)
		if k == 0: bola.position = p + Vector3(0, 0.15, 0); bola.rotation = Vector3(0, atan2(d.x, d.z), 0); bola.rotate_object_local(Vector3.RIGHT, tempo * 11.0)
		else: criancas[k - 1].position = p; criancas[k - 1].rotation.y = atan2(d.x, d.z)
	bola.visible = criancas.size() > 0 and criancas[0].visible      # na criação de personagem, os moradores saem de cena
	if rabo: rabo.rotation.z = sin(tempo * 13.0) * 0.45
	for k in turma.size(): _feicao(turma[k], "piscar", clampf(sin(fposmod(tempo + k * 1.7, 3.4 + k * 0.3) / 0.16 * PI), 0, 1) if fposmod(tempo + k * 1.7, 3.4 + k * 0.3) < 0.16 else 0.0)

static func _feicao(m: Morador, nome: String, v: float) -> void:
	for q in ["rosto", "olhos", "cilios", "sobrancelha", "dentes"]:
		var i: MeshInstance3D = m.malhas[q]; var k := i.find_blend_shape_by_name(nome); if k >= 0: i.set_blend_shape_value(k, v)

static func _sem_sombra(n: Node) -> Node3D:
	for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if n is GeometryInstance3D: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func por(n: Node3D, p: Vector3, g := 0.0, e := 1.0) -> Node3D: n.position = p; n.rotation.y = g; n.scale *= e; add_child(n); return n

func _chao() -> void:
	var chao := MeshInstance3D.new(); var pl := PlaneMesh.new(); pl.size = Vector2(500, 500); chao.mesh = pl; var mc := ShaderMaterial.new(); mc.shader = load("res://sombras/chao.gdshader"); mc.set_shader_parameter("ruido", Verde.ruido()); chao.material_override = mc; chao.position.y = -0.03; add_child(chao)
	add_child(Rua.montar(1.4, 120))
	add_child(Verde.gramado(Vector2(30, 12), func(p): return p.z < 1.35 and p.z > -3.0 and absf(p.x + 5.0) > 0.95, 24000, Vector3(0, 0, -4)))
	var m := Malha.new()
	for k in 6: m.caixa("concreto", Vector3(-5.0 + r.randf_range(-0.05, 0.05), 0.01, -2.3 + k * 0.68), Vector3(1.7, 0.09, 0.56), 0.03)
	add_child(m.no())

func _casa() -> void:
	var c := Casa.new().montar("cal:e4bf62", "cal:3f8f80"); por(c, Vector3(-3.4, 0, -10.5))
	var m := Malha.new()                                   # barrado e molduras
	m.caixa("cal:b9553a", Vector3(-6.95, 0.57, -5.89), Vector3(5.9, 0.72, 0.03), 0.01)
	for q in [[-7.8, 2.8, 0.75, 2.5], [-2.65 - 0.6, 1.9, 0.2, 2.5]]:
		var x: float = q[0]; var w: float = q[1]
		for s in [-1, 1]: m.caixa("cal:f4ecdc", Vector3(x + s * (w / 2 + 0.065), (q[2] + q[3]) / 2, -5.88), Vector3(0.13, q[3] - q[2] + 0.13, 0.05), 0.01)
		m.caixa("cal:f4ecdc", Vector3(x, q[3] + 0.06, -5.88), Vector3(w + 0.26, 0.13, 0.05), 0.01)
	add_child(_sem_sombra(m.no("molduras")))
	for x in [-9.0, -6.6]: por(_sem_sombra(Moveis.cortina(0.6, 1.8, "pano:f3e3c4")), Vector3(x, 0.8, -6.25))
	for x in [-7.8, -3.2]: var l := OmniLight3D.new(); l.light_color = Color("ffbf74"); l.light_energy = 1.6; l.omni_range = 6.0; por(l, Vector3(x, 2.1, -8.0))

func _jardim() -> void:
	for q in [[3, Vector3(6.6, 0, -4.9), 6.5, Color("5d7f35"), Color.TRANSPARENT], [12, Vector3(-13.0, 0, -4.2), 6.2, Color("e3ac28"), Color("f7d667")]]: por(Verde.arvore(q[0], q[2], q[3], q[4]), q[1])
	var k := 0                                             # canteiros cheios junto da varanda
	for x in [-9.8, -9.0, -8.2, -7.4, -6.6, -2.9, -2.1, -1.3]:
		por(Verde.arbusto(40 + k, Vector3(0.95, 0.5 + 0.18 * (k % 3), 0.6), Color("5f8a3c"), Color(FLORES[k % 5])), Vector3(x, 0, -3.05 + 0.1 * (k % 2))); k += 1
	for q in [[3.3, 0.0, 0.8, 1.5], [3.3, 1.0, 0.8, 1.3], [3.2, 1.8, 1.0, 0.8], [3.75, 2.1, 0.9, 0.5]]:   # primavera subindo no pilar
		por(Verde.arbusto(60 + k, Vector3(q[2], q[3], 0.6), Color("4f7a35"), Color("d2387c")), Vector3(q[0], q[1], -3.35)); k += 1
	for q in [[-5.95, "potted_plant_01", 0.9], [-4.05, "potted_plant_02", 1.2], [-9.6, "potted_plant_01", 1.0]]: por(Moveis.pronto(q[1], "", q[2]), Vector3(q[0], 0.215, -3.75))
	var m := Malha.new()
	for x in [-8.2, -4.9, -1.6]:                           # samambaias penduradas no beiral
		m.tubo("preto", [Vector3(x, 2.62, -3.6), Vector3(x, 2.25, -3.6)], 0.005, 5); m.torno("cal_barro", [Vector2(0, 2.0), Vector2(0.11, 2.0), Vector2(0.15, 2.22), Vector2(0, 2.22)], Transform3D(Basis.IDENTITY, Vector3(x, 0, -3.6)), 16)
		por(_sem_sombra(Verde.arbusto(80 + k, Vector3(0.7, 0.55, 0.7), Color("6f9a41"))), Vector3(x, 1.85, -3.6)); k += 1
	add_child(_sem_sombra(m.no("vasos")))

func _mesa() -> void:
	var o := Vector3(1.7, 0, -1.35); var m := Malha.new(); var y := 0.79
	por(Moveis.mesa(2.2, 0.95, "carvalho"), o)
	m.caixa("pano:f4ead8", o + Vector3(0, y, 0), Vector3(2.0, 0.012, 1.0), 0.004)
	for s in [-1, 1]:                                      # toalha xadrez
		m.caixa("pano:f4ead8", o + Vector3(0, y - 0.13, s * 0.5), Vector3(2.0, 0.27, 0.012), 0.004)
	for i in 10:
		m.caixa("pano:c9483a", o + Vector3(-0.9 + i * 0.2, y + 0.005, 0), Vector3(0.08, 0.008, 1.004), 0.0)
		for s in [-1, 1]: m.caixa("pano:c9483a", o + Vector3(-0.9 + i * 0.2, y - 0.13, s * 0.504), Vector3(0.08, 0.27, 0.01), 0.0)
	y += 0.012; var T := func(x, z): return Transform3D(Basis.IDENTITY, o + Vector3(x, y, z))
	for q in [[-0.75, 0.3], [-0.2, 0.32], [0.4, 0.32], [-0.75, -0.3], [-0.1, -0.32], [0.5, -0.3]]:     # pratos com comida
		m.torno("esmalte", [Vector2(0, 0.004), Vector2(0.08, 0.004), Vector2(0.125, 0.02), Vector2(0.12, 0.024), Vector2(0, 0.01)], T.call(q[0], q[1]), 24)
		m.torno("cor:f6f0df", [Vector2(0.05, 0.01), Vector2(0.04, 0.035), Vector2(0, 0.045)], T.call(q[0] - 0.03, q[1]), 12); m.torno("cor:5a3322", [Vector2(0.045, 0.01), Vector2(0.035, 0.03), Vector2(0, 0.034)], T.call(q[0] + 0.045, q[1] + 0.02), 12)
	m.torno("vidro", [Vector2(0.06, 0), Vector2(0.075, 0.12), Vector2(0.05, 0.22), Vector2(0.06, 0.25)], T.call(0.12, 0.05), 20); m.torno("cor:f0962e", [Vector2(0, 0.01), Vector2(0.055, 0.01), Vector2(0.07, 0.12), Vector2(0.055, 0.18), Vector2(0, 0.18)], T.call(0.12, 0.05), 20)
	for q in [[-0.45, 0.12, "e9632f"], [0.25, 0.3, "f0962e"], [0.75, 0.1, "f0962e"], [-0.35, -0.25, "7c1f3a"]]: m.torno("cor:" + q[2], [Vector2(0, 0.0), Vector2(0.028, 0.0), Vector2(0.034, 0.1), Vector2(0, 0.1)], T.call(q[0], q[1]), 14)
	m.torno("cor:7a4526", [Vector2(0, 0.05), Vector2(0.16, 0.05), Vector2(0.17, 0.13), Vector2(0.14, 0.16), Vector2(0.05, 0.15), Vector2(0.045, 0.08)], T.call(-0.42, -0.02), 28); m.torno("esmalte_jade", [Vector2(0, 0), Vector2(0.07, 0), Vector2(0.03, 0.03), Vector2(0.2, 0.045), Vector2(0, 0.05)], T.call(-0.42, -0.02), 28)
	m.torno("cal_barro", [Vector2(0, 0), Vector2(0.11, 0), Vector2(0.17, 0.08), Vector2(0.16, 0.08), Vector2(0, 0.05)], T.call(0.72, -0.05), 24)
	for i in 9: var a := i * 2.4; var d := 0.03 * sqrt(i) * 1.2; m.torno("cor:" + ["e8902c", "c9382f", "e6c23a", "6f9a3a"][i % 4], [Vector2(0, -0.042), Vector2(0.03, -0.03), Vector2(0.042, 0), Vector2(0.03, 0.03), Vector2(0, 0.04)], T.call(0.72 + cos(a) * d, -0.05 + sin(a) * d).translated(Vector3(0, 0.1 - d * 0.3, 0)), 12)
	m.torno("cor:3f7d3a", [Vector2(0, 0), Vector2(0.1, 0.02), Vector2(0.15, 0.1), Vector2(0.15, 0.13), Vector2(0, 0.13)], T.call(0.18, -0.12), 24); m.torno("cor:d8354a", [Vector2(0.14, 0.131), Vector2(0, 0.133)], T.call(0.18, -0.12), 24)
	add_child(_sem_sombra(m.no("comida")))
	for q in [[-0.75, 0.85, PI], [0.5, 0.85, PI], [-0.75, -0.8, 0.0], [0.45, -0.8, 0.0]]: por(_cadeira(["2f9c8f", "e8b22e", "d9563f", "4f7fc4"][(0 if q[0] < 0 else 1) + (2 if q[1] < 0 else 0)]), o + Vector3(q[0], 0, q[1]), q[2])
	por(Objetos._desenhar(Objetos.pecas.churrasqueira, Color.WHITE), Vector3(3.95, 0, -3.0+0.6), 0.0)
	var c := Malha.new(); for i in 7: c.caixa("cor:" + ["7a3524", "93492c", "5e2a1c"][i % 3], Vector3(3.73 + 0.075 * i, 0.85, -2.45 + 0.12 * (i % 3 - 1)), Vector3(0.06, 0.035, 0.16), 0.012)
	add_child(_sem_sombra(c.no("carne")))
	var f := CPUParticles3D.new(); f.amount = 16; f.lifetime = 3.5; f.preprocess = 4.0; f.direction = Vector3(0.2, 1, 0); f.spread = 12; f.gravity = Vector3(0.12, 0.05, 0); f.initial_velocity_min = 0.35; f.initial_velocity_max = 0.6; f.scale_amount_min = 0.5; f.scale_amount_max = 1.2
	var qm := QuadMesh.new(); qm.size = Vector2(0.5, 0.5); var fm := StandardMaterial3D.new(); fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.colors = PackedColorArray([Color(0.95, 0.92, 0.88, 0.22), Color(0.95, 0.92, 0.88, 0.0)]); gt.gradient = gr; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(0.5, 0.0); fm.albedo_texture = gt; qm.material = fm; f.mesh = qm; por(f, Vector3(3.95, 1.0, -2.4))

func _fio(a: Vector3, b: Vector3, barriga: float, n := 14) -> Array:
	var p := []; for i in n + 1: var t := i / float(n); p.append(a.lerp(b, t) - Vector3(0, barriga * 4 * t * (1 - t), 0))
	return p

func _festa() -> void:
	var m := Malha.new(); var cores := ["e4483d", "f2bd2e", "2f9c8f", "3f6fc4", "ef7f3a", "d2387c"]; var n := 0
	for q in [[Vector3(-9.8, 2.6, -3.35), Vector3(-3.4, 2.62, -3.35), 0.3], [Vector3(-3.4, 2.62, -3.35), Vector3(0.0, 2.6, -3.35), 0.25], [Vector3(-0.2, 2.6, -3.3), Vector3(6.2, 3.2, -1.2), 0.4]]:
		var p := _fio(q[0], q[1], q[2], 22); m.tubo("papel", p, 0.006, 5)
		for i in range(1, 22):
			var c: Vector3 = p[i]; var d: Vector3 = (p[i + 1] - p[i - 1]).normalized() * 0.085; var h := Vector3(0, -0.24, 0); var nn := d.cross(Vector3.UP).normalized(); var mt: String = "folha:" + cores[n % 6]; n += 1
			m.tri(mt, [c - d, c + d, c + d + h], [nn, nn, nn], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]); m.tri(mt, [c - d, c + d + h, c + h * 0.68], [nn, nn, nn], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]); m.tri(mt, [c - d, c + h * 0.68, c - d + h], [nn, nn, nn], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	for q in [[Vector3(-9.8, 2.62, -3.42), Vector3(3.0, 2.62, -3.42), 0.12, 32], [Vector3(3.0, 2.6, -3.4), Vector3(6.3, 3.0, -2.6), 0.3, 9], [Vector3(-0.2, 2.6, -3.4), Vector3(6.2, 3.1, 0.4), 0.45, 15]]:   # varal de lâmpadas
		var p := _fio(q[0], q[1], q[2], q[3]); m.tubo("preto", p, 0.006, 5)
		for c: Vector3 in p.slice(1, -1): m.torno("luz1:ffe0a0", [Vector2(0, -0.075), Vector2(0.024, -0.055), Vector2(0.03, -0.035), Vector2(0.012, 0), Vector2(0, 0)], Transform3D(Basis.IDENTITY, c), 10)
	m.tubo("nogueira", [Vector3(6.2, 0, 0.4), Vector3(6.2, 3.2, 0.4)], 0.035, 8)
	add_child(m.no("festa"))
	for x in [-8.0, -4.6, -1.2, 1.8]: var l := OmniLight3D.new(); l.light_color = Color("ffb765"); l.light_energy = 0.35; l.omni_range = 7.5; por(l, Vector3(x, 2.45, -2.6 if x < 1 else -0.9))

func _miudezas() -> void:
	por(Objetos._desenhar(Objetos.pecas.rede, Color("3f7467"), true), Vector3(1.6, 0.215, -4.7), 0.0, 1.0)
	por(Objetos._desenhar(Objetos.pecas.vitrola, Color("d8a23f")), Vector3(-2.2, 0.215, -5.3))
	for q in [[0, -1.0, 0.7], [1, -0.2, 0.5]]: por(Moveis.quadro(q[0], q[2], q[2] * 1.25), Vector3(q[1] - 0.2, 1.75, -5.9))
	var m := Malha.new()
	var P := func(x: float, y: float) -> Vector3: return Vector3(-4.15 + x * 0.96, y, -2.55 + x * 0.12)   # bicicleta
	for x in [0.0, 1.02]:
		var a := []; var b := []; for i in 29: var g := i * TAU / 28; a.append(P.call(x + cos(g) * 0.33, 0.34 + sin(g) * 0.33))
		m.tubo("borracha", a, 0.018, 8)
		for i in 10: var g := i * PI / 10; m.tubo("aco", [P.call(x + cos(g) * 0.32, 0.34 + sin(g) * 0.32), P.call(x - cos(g) * 0.32, 0.34 - sin(g) * 0.32)], 0.002, 4)
	for q in [[[0.0, 0.34], [0.4, 0.32], [0.85, 0.78], [0.3, 0.8], [0.0, 0.34]], [[0.4, 0.32], [0.27, 0.93]], [[1.02, 0.34], [0.82, 0.98]]]: m.tubo("verniz:2f9c8f", q.map(func(c): return P.call(c[0], c[1])), 0.018, 8)
	m.tubo("preto", [P.call(0.95, 1.02), P.call(0.82, 1.0), P.call(0.72, 1.03)], 0.014, 8); m.caixa("couro", P.call(0.26, 0.95), Vector3(0.25, 0.05, 0.13), 0.02)
	var b := Malha.new(); b.torno("cor:f2bd2e", range(13).map(func(i): return Vector2(sin(PI * i / 12.0) * 0.15, -cos(PI * i / 12.0) * 0.15)), Transform3D.IDENTITY, 24)
	b.torno("cor:2f6fc4", [Vector2(0.1515, -0.04), Vector2(0.1525, 0), Vector2(0.1515, 0.04)], Transform3D(Basis(Vector3.BACK, 0.5), Vector3.ZERO), 24); bola.add_child(b.no("bola")); add_child(bola)
	m.caixa("cor:e4483d", Vector3(3.6, 0.2, -1.0), Vector3(0.6, 0.36, 0.38), 0.04); m.caixa("esmalte", Vector3(3.6, 0.4, -1.0), Vector3(0.63, 0.07, 0.41), 0.03)   # caixa térmica
	for x in [-5.35, -5.1]: m.caixa("cor:3f6fc4", Vector3(x, 0.23, -3.65), Vector3(0.09, 0.02, 0.24), 0.01)
	m.caixa("pano:7a5a3c", Vector3(-4.2, 0.23, -5.55), Vector3(0.95, 0.02, 0.5), 0.006)
	add_child(m.no("miudezas"))

func _pessoa(a: Dictionary, p: Vector3, g: float, an: String, t := 0.0, mao := "") -> Morador:
	var m := Morador.new(); add_child(m); m.vestir(a); m.position = p; m.rotation.y = g; m.tocar(an, 0); m.anim.seek(t, true); m._na_mao(mao); _feicao(m, "sorrir", 0.9); turma.append(m); return m

func _ap(b: int, c: int, cab: int, ro: int, ac: int, pele: String, fio: String, cima: String, baixo: String, f := "jovem") -> Dictionary: return {"base": b, "corpo": c, "cabelo": cab, "roupa": ro, "acess": ac, "pele": pele, "corcabelo": fio, "corroupa": cima, "corbaixo": baixo, "fase": f}

func _gente() -> void:
	var s := func(x: float, z: float, g: float, esc := 1.0) -> Vector3: return Vector3(x, 0.0, z) + Vector3(sin(g), 0, cos(g)) * 0.42 * esc + Vector3(0, 0.0, 0)
	_pessoa(_ap(1, 2, 0, 0, 2, "#8d5a3b", "#1f1917", "#e4483d", "#39424f", "adulto"), Vector3(4.75, 0, -2.2), -1.65, "Interact", 0.6)
	_pessoa(_ap(0, 1, 7, 0, 3, "#a06a48", "#2e1a12", "#2f9c8f", "#5f638f"), Vector3(-2.5, 0, -1.5), 0.9, "Dance", 0.5)
	_pessoa(_ap(1, 0, 1, 2, 0, "#6b4028", "#17110f", "#f2bd2e", "#3b4a6b"), Vector3(-1.55, 0, -1.2), -1.2, "Dance", 1.3)
	_pessoa(_ap(1, 1, 2, 3, 1, "#c99470", "#4a2b1b", "#7a4b8f", "#4d4438"), Vector3(-3.5, 0.215, -4.15), 0.25, "Tocar", 0.4, "tocar")
	_pessoa(_ap(0, 2, 3, 2, 1, "#b98058", "#6a5a50", "#d2387c", "#4a5a80", "idoso"), s.call(0.95, -2.15, 0.15), 0.15, "Sitting_Talking", 0.7)
	_pessoa(_ap(1, 1, 0, 2, 0, "#d3a27e", "#6a4a30", "#3f6fc4", "#5d5040", "idoso"), s.call(2.15, -2.15, -0.2), -0.2, "Sitting_Talking", 2.0)
	_pessoa(_ap(0, 0, 6, 0, 3, "#6b4028", "#17110f", "#ef7f3a", "#f0e6d0"), Vector3(0.05, 0, -0.75), 1.35, "Idle_Talking", 1.0)
	criancas.append(_pessoa(_ap(1, 0, 2, 0, 0, "#a06a48", "#2e1a12", "#3f6fc4", "#e4483d", "crianca"), Vector3.ZERO, 0, "Jog_Fwd", 0.2))
	criancas.append(_pessoa(_ap(0, 0, 6, 0, 0, "#7d4e33", "#17110f", "#d2387c", "#2f9c8f", "crianca"), Vector3.ZERO, 0, "Jog_Fwd", 0.5))

## Vira-lata caramelo, feito de cascas suaves.
func _cao(p: Vector3, g: float) -> void:
	var m := Malha.new(); var C := "cor:c98a4a"; var anel := func(c: Vector3, rx: float, ry: float, n: Vector3) -> Array:
		var x := Vector3.UP.cross(n).normalized(); var y := n.cross(x); var a := []; for i in 18: var t := i * TAU / 18; a.append(c + x * cos(t) * rx + y * sin(t) * ry)
		return a
	var tr := func(l: Array) -> Array: return l.map(func(q): return anel.call(q[0], q[1], q[2], q[3].normalized()))
	var F := Vector3.BACK
	m.casca(C, tr.call([[Vector3(0, 0.4, -0.3), 0.02, 0.02, F], [Vector3(0, 0.4, -0.28), 0.085, 0.09, F], [Vector3(0, 0.4, -0.18), 0.105, 0.115, F], [Vector3(0, 0.41, 0.0), 0.095, 0.105, F], [Vector3(0, 0.4, 0.16), 0.11, 0.135, F], [Vector3(0, 0.43, 0.25), 0.09, 0.11, F], [Vector3(0, 0.5, 0.31), 0.065, 0.075, Vector3(0, 0.7, 0.7)], [Vector3(0, 0.58, 0.35), 0.06, 0.065, Vector3(0, 0.7, 0.7)]]), true, true)
	m.casca(C, tr.call([[Vector3(0, 0.64, 0.27), 0.03, 0.03, F], [Vector3(0, 0.64, 0.3), 0.075, 0.07, F], [Vector3(0, 0.64, 0.36), 0.085, 0.08, F], [Vector3(0, 0.625, 0.42), 0.065, 0.062, F], [Vector3(0, 0.605, 0.47), 0.042, 0.04, F], [Vector3(0, 0.6, 0.54), 0.034, 0.032, F], [Vector3(0, 0.6, 0.565), 0.015, 0.015, F]]), true, true)
	for s in [-1, 1]:
		m.casca("cor:9a5f2e", tr.call([[Vector3(s * 0.055, 0.7, 0.33), 0.03, 0.015, Vector3(s * 0.3, 1, 0)], [Vector3(s * 0.085, 0.72, 0.34), 0.03, 0.014, Vector3(s, 0.1, 0.01)], [Vector3(s * 0.105, 0.66, 0.36), 0.026, 0.01, Vector3(s * 0.3, -1, 0.1)], [Vector3(s * 0.11, 0.62, 0.37), 0.006, 0.004, Vector3(0, -1, 0.1)]]), true, true)
		m.torno("cor:17110f", [Vector2(0, -0.011), Vector2(0.011, 0), Vector2(0, 0.011)], Transform3D(Basis.IDENTITY, Vector3(s * 0.04, 0.655, 0.43)), 10)
		for z in [0.17, -0.22]: m.tubo(C, [Vector3(s * 0.065, 0.38, z), Vector3(s * 0.068, 0.22, z + (0.0 if z > 0 else -0.04)), Vector3(s * 0.068, 0.03, z + 0.005)], 0.027, 10); m.caixa("cor:f0e2c8", Vector3(s * 0.068, 0.022, z + 0.02), Vector3(0.06, 0.044, 0.09), 0.02)
	m.torno("cor:17110f", [Vector2(0, -0.014), Vector2(0.016, 0), Vector2(0, 0.012)], Transform3D(Basis.IDENTITY, Vector3(0, 0.615, 0.57)), 10); m.caixa("cor:d9626f", Vector3(0, 0.565, 0.545), Vector3(0.026, 0.05, 0.01), 0.004)
	var q := Malha.new(); q.tubo(C, [Vector3.ZERO, Vector3(0, 0.1, -0.09), Vector3(0, 0.22, -0.08), Vector3(0, 0.27, -0.02)], 0.02, 8); rabo = q.no("rabo"); rabo.position = Vector3(0, 0.45, -0.28)
	m.tubo("cor:e4483d", range(17).map(func(i): return Vector3(cos(i * TAU / 16) * 0.075, 0.535 + sin(i * TAU / 16) * 0.045, 0.325 - sin(i * TAU / 16) * 0.05)), 0.011, 6)
	var n := m.no("caramelo"); n.add_child(rabo); por(n, p, g)

func _cadeira(cor: String) -> Node3D:
	var m := Malha.new(); var t := "mad:" + cor
	for x in [-0.19, 0.19]:
		m.tubo(t, [Vector3(x, 0, 0.19), Vector3(x, 0.44, 0.17)], 0.017, 8); m.tubo(t, [Vector3(x, 0, -0.21), Vector3(x, 0.45, -0.18), Vector3(x, 0.9, -0.25)], 0.017, 8)
	m.caixa(t, Vector3(0, 0.45, 0), Vector3(0.44, 0.035, 0.42), 0.014)
	for y in [0.62, 0.74, 0.86]: m.caixa(t, Vector3(0, y, -0.2 - (y - 0.45) * 0.1), Vector3(0.4, 0.07, 0.018), 0.008)
	return m.no("cadeira")

## Vizinhança ao fundo: só o que aparece por cima dos telhados e ao lado da casa.
func _bairro() -> void:
	por(_sem_sombra(Casa.new().montar("cal:84b8a2", "cal:e4bf62")), Vector3(14.5, 0, -11.0))
	for k in 5: por(_sem_sombra(Verde.arvore(3 + k, r.randf_range(7, 9), Color(["4f7434", "5d7f35"][k % 2]))), Vector3(-19 + k * 9.0, 0, r.randf_range(-27, -22)))
	for q in [[-70, -170, 95, 24], [10, -190, 110, 32], [95, -165, 90, 22]]:
		var e := SphereMesh.new(); e.radius = 1; e.height = 2; e.radial_segments = 40; e.rings = 16; var n := MeshInstance3D.new(); n.mesh = e; n.material_override = Materiais.pegar("cor:7d9a72"); n.scale = Vector3(q[2], q[3], 50); n.position = Vector3(q[0], -3, q[1]); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)
