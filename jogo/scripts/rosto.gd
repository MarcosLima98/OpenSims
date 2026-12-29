class_name Rosto
## Ajusta o rosto dos corpos prontos ao estilo do jogo: olhos maiores e abertos, sobrancelha leve e um sorriso de repouso.
## Roda uma vez por corpo e guarda o resultado; os arquivos .glb não mudam.
const PARTES := ["rosto", "olhos", "cilios", "sobrancelha", "dentes"]
const OLHO := 1.16          # quanto o olho cresce
const ABRE := [0.06, 0.34]  # quanto a pálpebra sobe, em piscadas; o segundo é dos homens jovens, que vêm de olho quase fechado
const TESTA := [0.12, 0.6]  # quanto a sobrancelha sobe
const REPOUSO := 0.3        # sorriso de quem não está fazendo nada
const RISO := 1.35          # força do sorriso cheio
static var _feitos := {}

## malhas: {nome: MeshInstance3D}. chave identifica o corpo, a base e a idade.
static func ajustar(malhas: Dictionary, chave: String) -> void:
	if not _feitos.has(chave):
		var t0 := Time.get_ticks_msec()
		var centros := _centros(malhas.olhos.mesh); var arq := chave.get_file().get_basename(); var b := 1 if arq in ["corpo_10", "corpo_11", "corpo_12"] else 0; var f := {}
		for n: String in PARTES: if malhas.has(n): f[n] = _malha(malhas[n].mesh, centros, n, b)
		_feitos[chave] = f; if OS.has_environment("ROTEIRO"): print("MEDE rosto ", chave.get_file(), " ms ", Time.get_ticks_msec() - t0)
	for n: String in _feitos[chave]: if malhas.has(n): malhas[n].mesh = _feitos[chave][n]

static func _centros(m: Mesh) -> Array:
	var r := []; var vs: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for s in [-1.0, 1.0]:
		var a := Vector3.INF; var b := -Vector3.INF
		for v in vs: if v.x * s > 0: a = a.min(v); b = b.max(v)
		r.append([(a + b) / 2.0, (b.y - a.y) / 2.0])
	return r

static func _malha(m: ArrayMesh, centros: Array, nome: String, b: int) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var alvos := m.surface_get_blend_shape_arrays(0); var absoluto := m.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var qual := {}; var dv := []; var dn := []
	for k in m.get_blend_shape_count(): qual[String(m.get_blend_shape_name(k))] = k; dv.append(alvos[k][Mesh.ARRAY_VERTEX]); dn.append(alvos[k][Mesh.ARRAY_NORMAL])
	var nv := vs.duplicate(); var nn := ns.duplicate(); var alt: float = (centros[0][0].y + centros[1][0].y) / 2.0; var raio: float = centros[0][1]
	var ov := []; var on := []
	for k in dv.size(): ov.append((dv[k] as PackedVector3Array).duplicate()); on.append((dn[k] as PackedVector3Array).duplicate())
	for i in vs.size():
		var v := vs[i]; var c: Array = centros[0 if v.x < 0 else 1]; var o: Vector3 = c[0]; var d := v.distance_to(o)
		var w := 1.0 if nome == "olhos" else 1.0 - smoothstep(raio * 1.25, raio * 2.7, d); var esc := 1.0 + (OLHO - 1.0) * w; var p := o + (v - o) * esc; var n := ns[i]
		var ds := []; var dns := []
		for k in dv.size(): ds.append((dv[k][i] - v if absoluto else dv[k][i]) * esc); dns.append(dn[k][i] - n if absoluto else dn[k][i])
		if nome != "olhos":
			p -= ds[qual.piscar] * ABRE[b]; ds[qual.piscar] *= 1.0 + ABRE[b]
			p += ds[qual.sorrir] * REPOUSO; n += dns[qual.sorrir] * REPOUSO
			var cima := smoothstep(alt + raio * 0.6, alt + raio * 1.3, v.y); p += ds[qual.surpresa] * TESTA[b] * cima
			if b == 1: p.y += raio * 0.3 * cima * (1.0 - smoothstep(raio * 0.8, raio * 2.2, absf(v.x))) * (1.0 - smoothstep(alt + raio * 3.0, alt + raio * 4.5, v.y))      # abranda a testa franzida
			ds[qual.sorrir] *= RISO; dns[qual.sorrir] *= RISO
		nv[i] = p; nn[i] = n.normalized()
		for k in dv.size(): ov[k][i] = p + ds[k] if absoluto else ds[k]; on[k][i] = nn[i] + dns[k] if absoluto else dns[k]
	a[Mesh.ARRAY_VERTEX] = nv; a[Mesh.ARRAY_NORMAL] = nn
	for k in dv.size(): alvos[k][Mesh.ARRAY_VERTEX] = ov[k]; alvos[k][Mesh.ARRAY_NORMAL] = on[k]
	var im := ImporterMesh.new(); im.set_blend_shape_mode(m.blend_shape_mode)
	for k in m.get_blend_shape_count(): im.add_blend_shape(m.get_blend_shape_name(k))
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, alvos, {}, m.surface_get_material(0), "")
	im.generate_lods(25.0, 60.0, []); return im.get_mesh()
