class_name Rua
## Rua, meio-fio e calçada ao longo de x. A borda do lote fica em z = z0.
static func montar(z0: float, comp: float) -> Node3D:
	var n := Node3D.new(); var m := Malha.new(); var X := comp / 2
	var larg := 2.4; var a := z0 + larg; var pista := 7.0
	for lado in 2:                                 # calçada deste lado e do outro
		var cz := z0 + larg / 2 if lado == 0 else a + pista + larg / 2
		var i := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(comp, larg - 0.15); i.mesh = p; var mt := ShaderMaterial.new(); mt.shader = load("res://sombras/calcada.gdshader"); mt.set_shader_parameter("ruido", Verde.ruido()); i.material_override = mt; i.position = Vector3(0, 0.13, cz - 0.075 if lado == 0 else cz + 0.075); n.add_child(i)
		for k in int(comp / 1.0): m.caixa("concreto", Vector3(-X + k + 0.5, 0.045, a - 0.075 if lado == 0 else a + pista + 0.075), Vector3(0.992, 0.19, 0.15), 0.025)
	m.quad("asfalto", Vector3(-X, 0, a), Vector3(X, 0, a), Vector3(X, 0, a + pista), Vector3(-X, 0, a + pista), Vector3.UP)
	for k in int(comp / 4.0): m.quad("faixa", Vector3(-X + k * 4, 0.004, a + pista / 2 - 0.06), Vector3(-X + k * 4 + 2, 0.004, a + pista / 2 - 0.06), Vector3(-X + k * 4 + 2, 0.004, a + pista / 2 + 0.06), Vector3(-X + k * 4, 0.004, a + pista / 2 + 0.06), Vector3.UP)
	n.add_child(m.no("rua")); return n
static func poste() -> Node3D:
	var m := Malha.new(); m.torno("grafite", [Vector2(0.15, 0), Vector2(0.15, 0.06), Vector2(0.09, 0.12), Vector2(0.075, 0.7), Vector2(0.055, 0.8), Vector2(0.045, 3.6)], Transform3D.IDENTITY, 16)
	var p := []
	for k in 13: var g := PI * k / 12.0; p.append(Vector3(0, 3.55 + sin(g) * 0.42, 0.42 - cos(g) * 0.42))
	m.tubo("grafite", p, 0.03, 10); var t := Transform3D(Basis.IDENTITY, Vector3(0, 3.25, 0.84)); m.torno("grafite", [Vector2(0.02, 0.32), Vector2(0.06, 0.28), Vector2(0.2, 0.12), Vector2(0.27, 0.1), Vector2(0.26, 0.085)], t, 24); m.torno("luz_poste", [Vector2(0.17, 0.09), Vector2(0.16, 0.0), Vector2(0.09, -0.07), Vector2(0, -0.09)], t, 20); return m.no("poste")
