class_name Cidade extends Node3D
## A cidade inteira: terreno, ruas, lotes, bosque, postes acesos à noite e consulta de alturas.
var cat := {}; var lotes = {}; var de_objeto = {}; var soltos = {}; var LARG = 160; var PROF = 100; var ocupado = {}; var luzes: Array[OmniLight3D] = []; var t_luz = 0.0; var noite = 0.0; var arvores = {}

func montar(c: Dictionary) -> void:
	cat = c; Lote.cat = c; Objetos.cat = c; LARG = c.mapa.larg; PROF = c.mapa.prof
	if Objetos.pecas.is_empty(): Objetos.pecas = JSON.parse_string(FileAccess.get_file_as_string("res://arte/pecas.json"))
	for i in 10: var l = OmniLight3D.new(); l.light_color = Color("ffc98a"); l.omni_attenuation = 1.2; l.light_specular = 0.3; l.visible = false; add_child(l); luzes.append(l)
	var chao = MeshInstance3D.new(); var pl = PlaneMesh.new(); pl.size = Vector2(900, 900); chao.mesh = pl; var mc = ShaderMaterial.new(); mc.shader = load("res://sombras/chao.gdshader"); mc.set_shader_parameter("ruido", Verde.ruido()); mat_chao = mc; mc.set_shader_parameter("tamanho", Vector2(LARG, PROF)); var mr := ShaderMaterial.new(); mr.shader = mc.shader; mr.set_shader_parameter("ruido", Verde.ruido()); Lote.mat_relevo = mr; chao.material_override = mc; chao.position = Vector3(LARG / 2.0, -0.02, PROF / 2.0); add_child(chao); _ruas(); _morros()

func na_rua(x: float, z: float, folga := 2.0) -> bool:
	for r in cat.mapa.ruas: if absf(z - r) <= folga: return true
	var r0: float = cat.mapa.ruas[0]; var r1: float = cat.mapa.ruas[-1]
	if z > r0 and z < r1: for a in cat.mapa.avenidas: if absf(x - a) <= folga: return true
	return false

func _calcada(a: Vector2, b: Vector2) -> void:           # retângulo de pedrinhas
	var i = MeshInstance3D.new(); var p = PlaneMesh.new(); p.size = b - a; i.mesh = p; i.position = Vector3((a.x + b.x) / 2, 0.09, (a.y + b.y) / 2); i.material_override = calc if b.x - a.x > b.y - a.y else calc2; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i)
var calc := ShaderMaterial.new(); var calc2 = ShaderMaterial.new()

func _ruas() -> void:
	for q in [calc, calc2]: q.shader = load("res://sombras/calcada.gdshader"); q.set_shader_parameter("ruido", Verde.ruido())
	calc2.set_shader_parameter("de_pe", true)
	var m = Malha.new(); var R: Array = cat.mapa.ruas; var V: Array = cat.mapa.avenidas; var z0: float = R[0]; var z1: float = R[-1]; var X0 = -160.0; var X1 = LARG + 160.0
	var plano = func(mat: String, x: float, z: float, w: float, d: float, y := 0.0): m.quad(mat, Vector3(x, y, z), Vector3(x + w, y, z), Vector3(x + w, y, z + d), Vector3(x, y, z + d), Vector3.UP, Vector2(x, z))
	for r in R: plano.call("asfalto", X0, r - 2.0, X1 - X0, 4.0)
	for v in V: plano.call("asfalto", v - 2.0, z0 + 2, 4.0, z1 - z0 - 4)
	for r in R:
		for s in [-1, 1]:
			var cortes: Array = V if (r == z0 and s > 0) or (r == z1 and s < 0) else []; var x = X0
			for fim in cortes.map(func(v): return v - 2.0) + [X1]:
				_calcada(Vector2(x, r + (2.12 if s > 0 else -3.0)), Vector2(fim, r + (3.0 if s > 0 else -2.12)))
				var u = maxf(x, -30.0); while u < minf(fim, LARG + 30.0): var w = minf(2.0, fim - u); m.caixa("concreto", Vector3(u + w / 2, 0.03, r + s * 2.06), Vector3(w - 0.008, 0.13, 0.13), 0.018); u += w
				x = fim + 4.0
	for v in V: for s in [-1, 1]:
		_calcada(Vector2(v + (2.12 if s > 0 else -3.0), z0 + 3), Vector2(v + (3.0 if s > 0 else -2.12), z1 - 3)); var u = z0 + 2.0; while u < z1 - 2: m.caixa("concreto", Vector3(v + s * 2.06, 0.03, u + 1), Vector3(0.13, 0.13, 1.992), 0.018); u += 2.0
	for r in R:
		var u = -60.0
		while u < LARG + 60:
			if V.all(func(v): return absf(u + 0.8 - v) > 4.8): plano.call("faixa", u, r - 0.05, 1.6, 0.1, 0.006)
			u += 3.0
	for v in V: var u = z0 + 6; while u < z1 - 6: plano.call("faixa", v - 0.05, u, 0.1, 1.6, 0.006); u += 3.0
	for r in R: for v in V:
		var d = 1.0 if r == z0 else -1.0; for i in 6: plano.call("faixa", v - 1.85 + i * 0.64, r + d * 3.4 - 0.7, 0.36, 1.4, 0.007)
		for s in [-1, 1]: for i in 6: plano.call("faixa", v + s * 3.7 - 0.7, r - 1.85 + i * 0.64, 1.4, 0.36, 0.007)
	add_child(m.no("ruas", false))

func _entradas(l: Lote) -> void:                           # entrada de carro e vagas
	var d = l.dados; var m = Malha.new(); var f: float = d.z + 16.0 if d.norte else d.z; var s = -1.0 if d.norte else 1.0
	for x in [14.55, 15.45]: for i in 9: m.caixa("concreto", Vector3(d.x + x, 0.0, f + s * (i + 0.5)), Vector3(0.5, 0.06, 0.95), 0.015)
	m.caixa("concreto", Vector3(d.x + 15.0, 0.0, f - s * 0.5), Vector3(1.9, 0.05, 1.0), 0.01)
	if d.baias:
		var z: float = d.z + 12.0 if d.norte else d.z; m.caixa("asfalto", Vector3(d.x + 3.0, -0.01, z + 2), Vector3(6, 0.05, 4), 0.0); m.caixa("asfalto", Vector3(d.x + 3.0, -0.01, f - s * 0.5), Vector3(6, 0.05, 1), 0.0)
		for i in 4: m.quad("faixa", Vector3(d.x - 0.04 + i * 2, 0.022, z + 0.1), Vector3(d.x + 0.04 + i * 2, 0.022, z + 0.1), Vector3(d.x + 0.04 + i * 2, 0.022, z + 3.9), Vector3(d.x - 0.04 + i * 2, 0.022, z + 3.9), Vector3.UP)
	add_child(m.no("entrada"))

func _morros() -> void:
	var m = Malha.new(); var r = RandomNumberGenerator.new(); r.seed = 4
	for i in 30:
		var a = i * TAU / 30; if absf(sin(a)) < 0.22: continue
		var c = Vector3(LARG / 2.0 + cos(a) * 260, -10, PROF / 2.0 + sin(a) * 210); var h = r.randf_range(28, 58); var w = r.randf_range(55, 95); var f = r.randf() * 9; var p = []
		for k in 10: var g = PI / 2 * k / 9.0; p.append(range(28).map(func(q): var t: float = q * TAU / 28; var e = 1.0 + 0.13 * sin(t * 3 + f) + 0.07 * sin(t * 7 + f * 2); return c + Vector3(cos(t) * cos(g) * w * e, sin(g) * h * (1 + 0.06 * sin(t * 4 + f)), sin(t) * cos(g) * w * 0.8 * e)))
		m.casca("morro", p)
	var n = m.no("morros", false); add_child(n)

# ---------- dados do servidor ----------
func lote(d: Dictionary) -> void:
	var id = int(d.id); var novo = not lotes.has(id)
	if novo: var l = Lote.new(); lotes[id] = l; add_child(l)
	var era: Array = lotes[id].relevo.keys(); lotes[id].receber(d); refaz_ocupado = true
	if era or lotes[id].relevo: _mascarar()
	if novo: _entradas(lotes[id])

## O gramado da cidade some onde o lote tem relevo: ali quem aparece é a malha do lote.
var tem_relevo := false
func _mascarar() -> void:
	var img := Image.create(LARG, PROF, false, Image.FORMAT_R8); tem_relevo = false
	for l: Lote in lotes.values(): for q: Vector2i in l.quadrados_do_relevo(): img.set_pixel(q.x, q.y, Color.WHITE); tem_relevo = true
	mat_chao.set_shader_parameter("mascara", ImageTexture.create_from_image(img))

## Onde o raio encontra o terreno. Desce em passos curtos e depois afina o ponto.
func no_terreno(o: Vector3, d: Vector3) -> Vector3:
	if d.y > -0.01: return Vector3.INF
	var t: float = maxf(0.0, (o.y - 2.1) / -d.y); var fim: float = (o.y + 1.6) / -d.y; var antes := t; var passo_: float = maxf(0.15, (fim - t) / 300.0)
	while t < fim:
		var p := o + d * t
		if p.y <= altura(p.x, p.z):
			for i in 10:
				var meio := (antes + t) / 2; var q := o + d * meio
				if q.y <= altura(q.x, q.z): t = meio
				else: antes = meio
			return o + d * t
		antes = t; t += passo_
	return Vector3.INF

func objeto(o: Array) -> void:
	tirar(int(o[0])); var l = int(o[5]); de_objeto[int(o[0])] = l
	if lotes.has(l): lotes[l].por_objeto(o); lotes[l].regrama = true
	if lotes.has(l):
		if cat.objetos[o[1]].get("escada", false): lotes[l].refazer_andares()
	else:
		var n = Objetos.criar(o[1], int(o[6]), o[7]); add_child(n); n.transform = Objetos.lugar(o[1], o[2], o[3], 0); soltos[int(o[0])] = {"id": int(o[0]), "tipo": o[1], "x": int(o[2]), "z": int(o[3]), "rot": 0, "cor": int(o[6]), "est": o[7], "no": n, "dentro": false}
		if o[1] in ["arvore", "ipe", "palmeira", "arbusto"]: n.rotation.y = fmod(o[0] * 2.4, TAU); n.scale = Vector3.ONE * (0.85 + fmod(o[0] * 0.37, 0.4))
		elif o[1] == "poste": n.rotation.y = 0.0 if na_rua(o[2], o[3] + 4.0, 3.5) else PI
	refaz_ocupado = true

func tirar(id: int) -> void:
	if not de_objeto.has(id): return
	var l: int = de_objeto[id]; de_objeto.erase(id); refaz_ocupado = true
	if lotes.has(l):
		var o: Dictionary = lotes[l].achar(id); lotes[l].tirar_objeto(id)
		if not o.is_empty() and cat.objetos[o.tipo].get("escada", false): lotes[l].refazer_andares()
	elif soltos.has(id): soltos[id].no.queue_free(); soltos.erase(id)

func achar(id: int) -> Dictionary:
	var l: int = de_objeto.get(id, -2); return lotes[l].achar(id) if lotes.has(l) else soltos.get(id, {})

func todos() -> Array:
	var r = soltos.values()
	for l in lotes.values(): r.append_array(l.todos_objetos())
	return r

var refaz_ocupado := true
func refazer() -> void:
	if not refaz_ocupado: return
	refaz_ocupado = false; ocupado.clear()
	for o in soltos.values(): _ocupa(o)
	for l in lotes.values(): for o in l.objetos.values(): _ocupa(o)
func _ocupa(o: Dictionary) -> void:
	if cat.objetos[o.tipo].get("passa", false): return
	var t = Objetos.tamanho(o.tipo, o.rot); for x in int(t.x): for z in int(t.y): ocupado[Vector2i(o.x + x, o.z + z)] = o.id

func lote_em(x: float, z: float) -> Lote:
	for l: Lote in lotes.values(): if x >= l.dados.x and x < l.dados.x + 14 and z >= l.dados.z and z < l.dados.z + 16: return l
	return null

func na_agua(x: float, z: float) -> bool: var l = lote_em(x, z); return l != null and cat.pisos.get(l.forro_de.get(Vector2i(floori(x), floori(z)), ""), {}).get("agua", false)

func altura(x: float, z: float, andar := 0) -> float:
	var l = lote_em(x, z); if l: return l.altura_em(x, z, andar)
	return 0.09 if na_rua(x, z, 3.0) and not na_rua(x, z, 2.0) else 0.0

func carro_passa(x: int, z: int) -> bool:
	if x < 0 or z < 0 or x >= LARG or z >= PROF or ocupado.has(Vector2i(x, z)): return false
	var l = lote_em(x + 0.5, z + 0.5); if not l: return true
	if not l.dados.baias: return false
	var zl: float = z - l.dados.z if l.dados.norte else 15 - (z - l.dados.z); return x - l.dados.x < 6 and zl >= 12

func na_entrada(x: float, z: float) -> bool:
	for l in lotes.values(): if x > l.dados.x + 13.8 and x < l.dados.x + 16.2 and z > l.dados.z - 1 and z < l.dados.z + 17: return true
	return false

## O chão some sobre o porão que está sendo visto e nos vãos das escadas que descem.
func _abrir_chao() -> void:
	var r := PackedVector4Array()
	for l: Lote in lotes.values():
		if l.visto < 0: r.append(Vector4(l.dados.x, l.dados.z, l.dados.x + 14, l.dados.z + 16)); continue
		if not l.furos: continue
		var a := Vector2i(999, 999); var b := Vector2i(-1, -1)
		for q: Vector2i in l.furos: a = a.min(q); b = b.max(q)
		if (b.x - a.x + 1) * (b.y - a.y + 1) == l.furos.size(): r.append(Vector4(a.x, a.y, b.x + 1, b.y + 1))
	r.resize(mini(r.size(), 8)); while r.size() < 8: r.append(Vector4.ZERO)
	mat_chao.set_shader_parameter("buracos", r)

## Abre o lote que a câmera olha, esconde interiores distantes, planta a grama por perto e acende as luzes mais próximas.
func passo(dt: float, cam: Vector3, foco: Vector3, dist: float, por_fora: bool, reforma: int) -> void:
	refazer(); _abrir_chao(); var planta = true
	for id in lotes:
		var l: Lote = lotes[id]; var c = Vector2(l.dados.x + 7, l.dados.z + 8); var d = c.distance_to(Vector2(foco.x, foco.z)); var ali = absf(foco.x - c.x) < 7.6 and absf(foco.z - c.y) < 8.6; var abre = (ali and not por_fora and dist < 34) or reforma == id
		if ver_telhado and reforma == id: abre = false
		l.ver(cam, abre, dt, visto, abre or (d < 24 and dist < 30)); if l.grama: l.grama.visible = d < 46 and l.visto >= 0
		if l.regrama and planta and d < 40: planta = false; _gramar(l)
	t_luz -= dt
	if noite > 0.05 and t_luz <= 0:
		t_luz = 0.4; var perto = []
		for o in todos():
			var lz: Variant = cat.objetos[o.tipo].get("luz")
			if lz and o.no.is_visible_in_tree():
				var p = o.no.global_position + Vector3(0, lz[0], 0)
				if o.tipo == "poste": p += Basis(Vector3.UP, o.no.rotation.y) * Vector3(0, -0.1, 0.84)
				perto.append([p.distance_squared_to(foco), p, lz[1]])
		for l: Lote in lotes.values().reduce(func(r, x): return r + x.niveis(), []):
			if l.dentro_vis and l.cobertos and l.is_visible_in_tree():
				var a = Vector2.ZERO
				for q in l.cobertos: a += Vector2(q) + Vector2(0.5, 0.5)
				a /= l.cobertos.size(); perto.append([Vector2(foco.x, foco.z).distance_squared_to(a) * 0.5, Vector3(a.x, 2.1 + l.andar * Lote.PE, a.y), 7.5])
		perto.sort_custom(func(a, b): return a[0] < b[0])
		for i in luzes.size():
			luzes[i].visible = i < perto.size()
			if i < perto.size(): luzes[i].position = perto[i][1]; luzes[i].omni_range = perto[i][2] * 1.15
	for l in luzes:
		l.light_energy = 2.6 * noite
		if noite <= 0.05: l.visible = false

func _gramar(l: Lote) -> void:
	l.regrama = false
	if l.grama: l.grama.queue_free()
	var x0: float = l.dados.x; var z0: float = l.dados.z
	var livre = func(p: Vector3) -> bool:
		var q = Vector2i(floori(p.x), floori(p.z)); if l.cobertos.has(q) or l.forro_de.has(q) or l.furos.has(q) or na_rua(p.x, p.z, 3.05) or ocupado.has(q) and not de_folha.has(ocupado[q]): return false
		var fx: float = p.x - x0; if fx > 14.25 and fx < 15.75 and (p.z - z0 if l.dados.norte else 16 - (p.z - z0)) > 6.8: return false
		return not (l.dados.baias and fx < 6.1 and (p.z - z0 if l.dados.norte else 16 - (p.z - z0)) > 11.9)
	l.grama = Verde.gramado(Vector2(16, 18), livre, 11000, Vector3(x0 + 8, 0, z0 + 8), int(x0 + z0), l.morro if l.relevo else Callable()); l.add_child(l.grama)
var de_folha := {}; var mat_chao: ShaderMaterial; var visto := 0; var ver_telhado := false
