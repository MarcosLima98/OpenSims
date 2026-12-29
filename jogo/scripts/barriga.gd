class_name Barriga
## A barriga da gravidez, feita empurrando a malha do corpo e da roupa do mesmo jeito. Roda uma vez por roupa e tamanho.
const TAMANHO := [0.0, 0.05, 0.095, 0.135]       # em metros, para cada sinal, em um corpo magro
const FRENTE := 0.115                            # do eixo do corpo até a frente de uma barriga magra
static var _feitas := {}

static func por(malhas: Dictionary, esq: Skeleton3D, chave: String, sinal: int) -> void:
	if sinal <= 0: return
	var c := Vector3(0, esq.get_bone_global_rest(esq.find_bone("spine_02")).origin.y + 0.005, esq.get_bone_global_rest(esq.find_bone("spine_01")).origin.z); var t := 0.0
	for n: String in malhas:
		if not n.get_slice("_", 0) in ["pele", "cima", "baixo"]: continue
		var i: MeshInstance3D = malhas[n]; var k := "%s %s %d" % [chave, n, sinal]
		if not _feitas.has(k):
			if t == 0.0: t = _falta(malhas, c, TAMANHO[mini(sinal, 3)])
			_feitas[k] = _malha(i.mesh, c, t * (0.88 if n.begins_with("pele") else 1.0))      # a pele fica um pouco atrás do pano
		i.mesh = _feitas[k]

## Quem já tem barriga precisa crescer menos para chegar ao mesmo tamanho.
static func _falta(malhas: Dictionary, c: Vector3, t: float) -> float:
	var z := c.z
	for n: String in malhas:
		if not n.get_slice("_", 0) in ["cima", "baixo"]: continue
		for v: Vector3 in malhas[n].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: if absf(v.x) < 0.05 and absf(v.y - c.y) < 0.05: z = maxf(z, v.z)
	if OS.has_environment("ROTEIRO"): print("MEDE barriga altura ", c.y, " frente ", z - c.z)
	return clampf(FRENTE + t - (z - c.z), t * 0.55, t)

static func _malha(m: Mesh, c: Vector3, t: float) -> ArrayMesh:
	var r := ArrayMesh.new()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s); var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i in vs.size():
			var d := vs[i] - c; var w := exp(-pow(d.x / 0.135, 2.0) - pow(d.y / (0.115 if d.y > 0 else 0.095), 2.0)) * smoothstep(-0.03, 0.07, d.z)
			if w < 0.004: continue
			vs[i] += Vector3(d.x * 0.35 * w * t / 0.125, -0.012 * w, t * w); ns[i] = (ns[i] + Vector3(d.x, d.y, 0) * 22.0 * w * t).normalized()
		a[Mesh.ARRAY_VERTEX] = vs; a[Mesh.ARRAY_NORMAL] = ns; var oito: bool = a[Mesh.ARRAY_BONES] != null and a[Mesh.ARRAY_BONES].size() == vs.size() * 8
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if oito else 0); r.surface_set_material(s, m.surface_get_material(s))
	return r
