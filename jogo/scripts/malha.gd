class_name Malha
## Construtor de malhas com vários materiais. As UVs ficam em metros.
var partes := {}

func _st(mat: String) -> SurfaceTool:
	if not partes.has(mat):
		var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); partes[mat] = s
	return partes[mat]

func tri(mat: String, p: Array, n: Array, uv: Array) -> void:
	var s := _st(mat)
	var g: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
	var ordem := [0, 1, 2] if g.dot(n[0] + n[1] + n[2]) < 0.0 else [0, 2, 1]
	for i in ordem:
		s.set_normal(n[i]); s.set_uv(uv[i]); s.add_vertex(p[i])

## Quadrilátero plano; u e v seguem os lados em metros.
func quad(mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, uv0 := Vector2.ZERO, gira := false) -> void:
	var w := a.distance_to(b); var h := b.distance_to(c)
	var uv := [uv0, uv0 + Vector2(w, 0), uv0 + Vector2(w, h), uv0 + Vector2(0, h)]
	if gira: uv = uv.map(func(q): return Vector2(q.y, q.x))
	tri(mat, [a, b, c], [n, n, n], [uv[0], uv[1], uv[2]]); tri(mat, [a, c, d], [n, n, n], [uv[0], uv[2], uv[3]])

## Caixa com quina arredondada (raio r). veio: eixo do comprimento da madeira, 0 x, 1 y, 2 z.
func caixa(mat: String, centro: Vector3, tam: Vector3, r := 0.008, veio := -1, t := Transform3D.IDENTITY) -> void:
	var m := tam / 2.0; r = min(r, m[m.min_axis_index()] * 0.95)
	var dentro := m - Vector3.ONE * r
	var seg := 1 if r < 0.012 else 3
	var desl := Vector2(absf(sin(centro.x * 7.1 + centro.z * 3.3)) * 3.0, absf(sin(centro.y * 5.7 + centro.x)) * 3.0)
	if veio < 0: veio = tam.max_axis_index()
	for e in 3:
		for lado: float in [-1.0, 1.0]:
			var i := (e + 1) % 3; var j := (e + 2) % 3
			# malha do cubo projetada na esfera das quinas
			var ls: Array[float] = []
			for eixo in [i, j]: pass
			var li := _linhas(m[i], r, seg); var lj := _linhas(m[j], r, seg)
			for a in li.size() - 1:
				for b in lj.size() - 1:
					var p := []; var n := []; var uv := []
					for q in [[a, b], [a + 1, b], [a + 1, b + 1], [a, b + 1]]:
						var v := Vector3.ZERO; v[e] = lado * m[e]; v[i] = li[q[0]]; v[j] = lj[q[1]]
						var base := v.clamp(-dentro, dentro)
						var nn := (v - base).normalized() if r > 0.0001 else Vector3.ZERO
						if r <= 0.0001: nn[e] = lado
						var pos := base + nn * r if r > 0.0001 else v
						p.append(t * (pos + centro)); n.append((t.basis * nn).normalized())
						var u := Vector2(pos[i], pos[j]) + desl
						if veio == j: u = Vector2(u.y, u.x)
						uv.append(u)
					tri(mat, [p[0], p[1], p[2]], [n[0], n[1], n[2]], [uv[0], uv[1], uv[2]])
					tri(mat, [p[0], p[2], p[3]], [n[0], n[2], n[3]], [uv[0], uv[2], uv[3]])

func _linhas(m: float, r: float, seg: int) -> Array[float]:
	var l: Array[float] = []
	if r <= 0.0001: return [-m, m] as Array[float]
	for k in seg + 1: l.append(-m + r * (1.0 - tan((1.0 - float(k) / seg) * PI / 4.0)))
	for k in seg + 1: l.append(m - r * (1.0 - tan(float(k) / seg * PI / 4.0)))
	return l

## Casca lisa: anéis com o mesmo número de pontos. fecha liga o último ponto ao primeiro.
func casca(mat: String, aneis: Array, fecha := true, tampas := false, uv_esc := 1.0, para := Vector3.ZERO) -> void:
	var na := aneis.size(); var np: int = aneis[0].size(); var N := []; var U := []; var dv := 0.0
	var meio := Vector3.ZERO
	for a in aneis:
		for p: Vector3 in a: meio += p / float(na * np)
	for i in na:
		var l := []; var u := []; var du := 0.0
		if i > 0: dv += (aneis[i][0] as Vector3).distance_to(aneis[i - 1][0])
		for j in np:
			l.append(Vector3.ZERO)
			if j > 0: du += (aneis[i][j] as Vector3).distance_to(aneis[i][j - 1])
			u.append(Vector2(du, dv) * uv_esc)
		N.append(l); U.append(u)
	var quads := []; var votos := 0.0
	for i in na - 1:
		for j in (np if fecha else np - 1):
			var k := (j + 1) % np
			var P := [aneis[i][j], aneis[i + 1][j], aneis[i + 1][k], aneis[i][k]]
			var g: Vector3 = (P[2] - P[0]).cross(P[3] - P[1])
			votos += g.dot(para) if para != Vector3.ZERO else g.dot((P[0] + P[2]) / 2.0 - meio)
			quads.append([i, j, k, P])
			N[i][j] += g; N[i + 1][j] += g; N[i + 1][k] += g; N[i][k] += g
	var s := 1.0 if votos >= 0.0 else -1.0
	for q in quads:
		var i: int = q[0]; var j: int = q[1]; var k: int = q[2]; var P: Array = q[3]
		var n := [N[i][j], N[i + 1][j], N[i + 1][k], N[i][k]].map(func(v): return v.normalized() * s)
		var uv := [U[i][j], U[i + 1][j], U[i + 1][k] if k else U[i + 1][j] + Vector2(0.1, 0), U[i][k] if k else U[i][j] + Vector2(0.1, 0)]
		if P[0].distance_squared_to(P[1]) + P[2].distance_squared_to(P[3]) < 1e-10: continue
		tri(mat, [P[0], P[1], P[2]], [n[0], n[1], n[2]], [uv[0], uv[1], uv[2]])
		tri(mat, [P[0], P[2], P[3]], [n[0], n[2], n[3]], [uv[0], uv[2], uv[3]])
	if tampas:
		for ponta in [0, na - 1]:
			var c := Vector3.ZERO
			for p: Vector3 in aneis[ponta]: c += p / np
			var n := (c - meio).normalized()
			var pl: Vector3 = (aneis[ponta][1] - aneis[ponta][0]).cross(aneis[ponta][np / 2] - aneis[ponta][0]).normalized()
			n = pl if pl.dot(n) > 0 else -pl
			for j in np:
				var k := (j + 1) % np
				tri(mat, [c, aneis[ponta][j], aneis[ponta][k]], [n, n, n], [Vector2.ZERO, Vector2(0.1, 0), Vector2(0.1, 0.1)])

## Superfície aberta (pano, colchão) virada para uma direção.
func casca_orientada(mat: String, aneis: Array, para: Vector3) -> void: casca(mat, aneis, false, false, 1.0, para)

## Sólido de revolução em volta de y: perfil de pontos (raio, altura).
func torno(mat: String, perfil: Array, t := Transform3D.IDENTITY, n := 24, esc := Vector2.ONE) -> void:
	var aneis := []
	for p: Vector2 in perfil:
		var a := []
		for k in n: a.append(t * Vector3(cos(k * TAU / n) * p.x * esc.x, p.y, sin(k * TAU / n) * p.x * esc.y))
		aneis.append(a)
	casca(mat, aneis)

func tubo(mat: String, pts: Array, r: float, n := 10) -> void:
	var aneis := []; var lado := Vector3.UP
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if absf(d.dot(lado)) > 0.95: lado = Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.FORWARD
		var u := d.cross(lado).normalized(); var v := d.cross(u).normalized(); lado = -v if false else lado
		var a := []
		for k in n: a.append(pts[i] + (u * cos(k * TAU / n) + v * sin(k * TAU / n)) * r)
		aneis.append(a)
	casca(mat, aneis, true, true)

func pronta() -> ArrayMesh:
	var m := ArrayMesh.new()
	for k in partes:
		var s: SurfaceTool = partes[k]
		s.index(); s.generate_tangents(); s.commit(m)
		m.surface_set_material(m.get_surface_count() - 1, Materiais.pegar(k))
	return m

func no(nome := "", sombra := true) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = pronta(); i.name = nome if nome else "malha"
	if not sombra: i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return i
