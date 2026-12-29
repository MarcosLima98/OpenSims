class_name Rosto
## Ajusta o rosto dos corpos prontos ao estilo do jogo: olhos maiores e abertos, sobrancelha leve e um sorriso de repouso.
## Roda uma vez por corpo e guarda o resultado; os arquivos .glb não mudam.
const PARTES := ["rosto", "olhos", "cilios", "sobrancelha", "dentes"]
const OLHO := 1.16          # quanto o olho cresce
const ABRE := [0.02, 0.26]  # quanto a pálpebra sobe, em piscadas; o segundo é dos homens jovens, que vêm de olho quase fechado
const TESTA := [0.12, 0.6]  # quanto a sobrancelha sobe
const REPOUSO := 0.3        # sorriso de quem não está fazendo nada
const RISO := 1.35          # força do sorriso cheio
## O que muda de uma pessoa para outra. Cada uma vai de -1 a 1 e vira uma forma da malha, sem custo por pessoa.
const FEICOES := ["nariz_largo", "nariz_grande", "nariz_arrebitado", "boca_larga", "labio_cheio", "queixo_longo", "queixo_largo", "bochecha", "olho_puxado", "olhos_afastados", "sobrancelha_alta"]
static var _feitos := {}

## O mesmo número dá sempre o mesmo rosto, em qualquer computador e em qualquer idade.
## Quem nasceu na cidade traz genes: para cada feição, o número da pessoa de quem ela veio.
static func feicoes(malhas: Dictionary, semente: int, genes := []) -> void:
	var valores := _sorteio(semente)
	if genes.size() == FEICOES.size(): for k in genes.size(): valores[k] = _sorteio(int(genes[k]))[k]
	for q in FEICOES.size():
		var f: String = FEICOES[q]; var v: float = valores[q]
		for n: String in PARTES:
			if not malhas.has(n): continue
			var i: MeshInstance3D = malhas[n]; var k := i.find_blend_shape_by_name(f); if k >= 0: i.set_blend_shape_value(k, v)

static func _sorteio(semente: int) -> Array:
	var r := RandomNumberGenerator.new(); r.seed = semente * 7919 + 17
	return FEICOES.map(func(f): return clampf(r.randfn(0.0, 0.5), -0.35 if f in ["queixo_longo", "nariz_grande"] else -0.8, 0.8))

## Pontos de referência do rosto, medidos em raios do olho a partir da altura dos olhos.
static func _pontos(m: Mesh, centros: Array) -> Dictionary:
	var a := m.surface_get_arrays(0); var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var r: float = centros[0][1]; var alt: float = centros[1][0].y; var o := Vector3(0, alt, 0)
	var nariz := Vector3(0, 0, -9); var boca := Vector3.ZERO; var nb := 0; var queixo := Vector3(0, 9, 0); var baixo := 9.0
	for i in vs.size():
		var u := (vs[i] - o) / r; baixo = minf(baixo, u.y)
		if absf(u.x) < 0.5 and u.y < 0.0 and u.y > -5.0 and u.z > nariz.z: nariz = u
		if uv[i].x > 0.895 and uv[i].x < 0.925 and uv[i].y > 0.49 and uv[i].y < 0.54: boca += u; nb += 1
	boca /= maxi(nb, 1); boca.x = 0
	for v in vs: var u := (v - o) / r; if absf(u.x) < 0.5 and u.z > nariz.z - 4.0 and u.y > -11.0 and u.y < queixo.y: queixo = u
	return {"r": r, "o": o, "fundo": (nariz.z - 8.0) * r, "nariz": nariz, "boca": boca, "queixo": queixo.y, "baixo": baixo, "olho": absf(centros[1][0].x) / r, "olho_z": centros[1][0].z / r}

static func _perto(u: Vector3, c: Vector3, raio: float) -> float: var d := (u - c).length_squared() / (raio * raio); return exp(-d) if d < 6.0 else 0.0

## Quanto o ponto anda em cada feição, na ordem de FEICOES.
static func _feicao(p: Vector3, q: Dictionary, nome: String) -> Array:
	var r: float = q.r; var u: Vector3 = (p - q.o) / r; var N: Vector3 = q.nariz; var B: Vector3 = q.boca; var s := signf(u.x); var Z := Vector3.ZERO; var olho := Vector3(q.olho * s, 0, q.olho_z)
	var af := 1.0 if nome == "olhos" else 1.0 - smoothstep(1.5, 3.2, u.distance_to(olho)); var afasta := Vector3(s * 0.3 * af, 0, 0) * r
	if nome == "olhos": return [Z, Z, Z, Z, Z, Z, Z, Z, Z, afasta, Z]
	if u.z < N.z - 8.0: return [Z, Z, Z, Z, Z, Z, Z, Z, Z, Z, Z]
	var n := _perto(u, N - Vector3(0, 0, 0.6), 1.35); var b := exp(-pow((u.y - B.y) / 1.0, 2.0) - pow(u.x / 2.6, 2.0)) * smoothstep(N.z - 4.0, N.z - 2.2, u.z)
	var fim := smoothstep(maxf(q.queixo - 1.6, q.baixo + 0.05), q.queixo - 0.1, u.y)      # some antes do pescoço, para não abrir a emenda
	var frente := smoothstep(N.z - 6.5, N.z - 4.0, u.z); var longo := smoothstep(B.y - 0.4, q.queixo + 0.4, u.y) * fim * frente; var largo := smoothstep(B.y + 2.0, B.y - 1.0, u.y) * fim * smoothstep(N.z - 8.0, N.z - 5.5, u.z)
	var ma := _perto(u, Vector3(2.7 * s, N.y - 0.1, N.z - 2.3), 1.6); var canto := _perto(u, olho + Vector3(0.95 * s, 0, 0.1), 0.75); var testa := exp(-pow((u.y - 1.7) / 0.9, 2.0)) * frente
	return [Vector3(u.x * 0.55 * n, 0, 0) * r, Vector3(0, -0.22, 0.75) * n * r, Vector3(0, 0.55, 0.06) * n * r, Vector3(u.x * 0.3 * b, 0, 0) * r, Vector3(0, (u.y - B.y) * 0.6, 0.28) * b * r, Vector3(0, -1.15 * longo, 0) * r, Vector3(u.x * 0.21 * largo, 0, 0) * r, Vector3(0.6 * s, 0.08, 0.45) * ma * r, Vector3(0, 0.36 * canto, 0) * r, afasta, Vector3(0, 0.42 * testa, 0) * r]

## malhas: {nome: MeshInstance3D}. chave identifica o corpo, a base e a idade.
static func ajustar(malhas: Dictionary, chave: String) -> void:
	if not _feitos.has(chave):
		var t0 := Time.get_ticks_msec()
		var centros := _centros(malhas.olhos.mesh); var arq := chave.get_file().get_basename(); var b := 1 if arq in ["corpo_10", "corpo_11", "corpo_12"] else 0; var f := {}; var q := _pontos(malhas.rosto.mesh, centros)
		for n: String in PARTES: if malhas.has(n): f[n] = _malha(malhas[n].mesh, centros, n, b, q)
		_feitos[chave] = f; if OS.has_environment("ROTEIRO"): print("MEDE rosto ", chave.get_file(), " ms ", Time.get_ticks_msec() - t0)
	for n: String in _feitos[chave]: if malhas.has(n): malhas[n].mesh = _feitos[chave][n]

static func _centros(m: Mesh) -> Array:
	var r := []; var vs: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for s in [-1.0, 1.0]:
		var a := Vector3.INF; var b := -Vector3.INF
		for v in vs: if v.x * s > 0: a = a.min(v); b = b.max(v)
		r.append([(a + b) / 2.0, (b.y - a.y) / 2.0])
	return r

static func _malha(m: ArrayMesh, centros: Array, nome: String, b: int, q: Dictionary) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var alvos := m.surface_get_blend_shape_arrays(0); var absoluto := m.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var qual := {}; var dv := []; var dn := []
	for k in m.get_blend_shape_count(): qual[String(m.get_blend_shape_name(k))] = k; dv.append(alvos[k][Mesh.ARRAY_VERTEX]); dn.append(alvos[k][Mesh.ARRAY_NORMAL])
	var nv := vs.duplicate(); var nn := ns.duplicate(); var alt: float = (centros[0][0].y + centros[1][0].y) / 2.0; var raio: float = centros[0][1]
	var ov := []; var on := []
	for k in dv.size(): ov.append((dv[k] as PackedVector3Array).duplicate()); on.append((dn[k] as PackedVector3Array).duplicate())
	var fv := []; for f in FEICOES: var z := PackedVector3Array(); z.resize(vs.size()); fv.append(z)
	for i in vs.size():
		var v := vs[i]; var c: Array = centros[0 if v.x < 0 else 1]; var o: Vector3 = c[0]; var d := v.distance_to(o)
		var w := 1.0 if nome == "olhos" else 1.0 - smoothstep(raio * 1.25, raio * 2.7, d); var esc := 1.0 + (OLHO - 1.0) * w; var p := o + (v - o) * esc; var n := ns[i]
		var ds := []; var dns := []
		for k in dv.size(): ds.append((dv[k][i] - v if absoluto else dv[k][i]) * esc); dns.append(dn[k][i] - n if absoluto else dn[k][i])
		if nome != "olhos":
			p -= ds[qual.piscar] * ABRE[b]; ds[qual.piscar] *= 1.0 + ABRE[b]
			p += ds[qual.sorrir] * REPOUSO; n += dns[qual.sorrir] * REPOUSO
			var cima := smoothstep(alt + raio * 0.6, alt + raio * 1.3, v.y); p += ds[qual.surpresa] * TESTA[b] * cima
			p.y += raio * [0.16, 0.62][b] * cima * (1.0 - smoothstep(raio * 0.8, raio * 2.2, absf(v.x))) * (1.0 - smoothstep(alt + raio * 3.0, alt + raio * 4.5, v.y))      # abranda a testa franzida
			ds[qual.sorrir] *= RISO; dns[qual.sorrir] *= RISO
		if absoluto: for k in fv.size(): fv[k][i] = p
		if nome == "olhos" or v.z > q.fundo:
			var fs := _feicao(p, q, nome); for k in fs.size(): if fs[k] != Vector3.ZERO: fv[k][i] += fs[k]
		nv[i] = p; nn[i] = n.normalized()
		for k in dv.size(): ov[k][i] = p + ds[k] if absoluto else ds[k]; on[k][i] = nn[i] + dns[k] if absoluto else dns[k]
	a[Mesh.ARRAY_VERTEX] = nv; a[Mesh.ARRAY_NORMAL] = nn
	for k in dv.size(): alvos[k][Mesh.ARRAY_VERTEX] = ov[k]; alvos[k][Mesh.ARRAY_NORMAL] = on[k]
	var im := ImporterMesh.new(); im.set_blend_shape_mode(m.blend_shape_mode)
	for k in m.get_blend_shape_count(): im.add_blend_shape(m.get_blend_shape_name(k))
	var parado := PackedVector3Array(); parado.resize(vs.size())
	for k in FEICOES.size():
		var x: Array = alvos[0].duplicate(); x[Mesh.ARRAY_VERTEX] = fv[k]; x[Mesh.ARRAY_NORMAL] = nn if absoluto else parado; if x[Mesh.ARRAY_TANGENT] != null and absoluto: x[Mesh.ARRAY_TANGENT] = a[Mesh.ARRAY_TANGENT]
		alvos.append(x); im.add_blend_shape(FEICOES[k])
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, alvos, {}, m.surface_get_material(0), "")
	im.generate_lods(25.0, 60.0, []); return im.get_mesh()
