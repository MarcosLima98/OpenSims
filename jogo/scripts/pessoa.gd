class_name Pessoa extends Node3D
## Uma pessoa: veste os materiais, toca animações com transição e cuida de olhos, fala e expressão.
const LILA := {"pele": {"cor": "a06a48", "tex": "pele_f.jpg", "mistura": 0.72}, "olhos": {"tex": "brown_eye.png"}, "dentes": {"tex": "dentes.png", "rug": 0.25}, "blusa": {"tex": "shirt-knit.png", "normal": "shirt-knit-NORM.png", "cor": "d9a23c", "pinta": true}, "calca": {"tex": "Pants_wool.png", "cor": "3f6f63", "pinta": true}, "sapato": {"tex": "BootsAnkle.png", "normal": "BootsAnkle-norm.png", "cor": "7d4a33", "pinta": true, "rug": 0.45}, "cabelo": {"tex": "Hair_bun_brown.png", "cor": "2e1a12"}, "cilios": {"tex": "cilios.png", "cor": "14100e"}, "sobrancelha": {"tex": "sobrancelha.png", "cor": "2a1912"}}
const TEO := {"pele": {"cor": "8a583c", "tex": "pele_m.jpg", "mistura": 0.7}, "olhos": {"tex": "brown_eye.png"}, "dentes": {"tex": "dentes.png", "rug": 0.25}, "conjunto": {"tex": "conjunto.png", "normal": "conjunto_n.png"}, "sapato": {"tex": "sapato_m.png", "normal": "sapato_m_n.png", "rug": 0.5}, "cabelo": {"tex": "cabelo_m.png", "cor": "1d1411"}, "cilios": {"tex": "cilios_m.png", "cor": "14100e"}, "sobrancelha": {"tex": "sobrancelha_m.png", "cor": "1d1411"}}
var corpo: Node3D; var anim: AnimationPlayer; var malhas := {}; var atual := ""; var pisca := 2.0; var expressao := {"sorrir": 0.25}; var falando := false; var dormindo := false; var t := randf() * 10.0

static func _tex(n: String) -> Texture2D: return load("res://arte/pessoas/tex/" + n) if n and ResourceLoader.exists("res://arte/pessoas/tex/" + n) else null

func vestir(arq: String, m: Dictionary) -> Pessoa:
	corpo = (load("res://arte/pessoas/%s.glb" % arq) as PackedScene).instantiate(); add_child(corpo); anim = corpo.find_child("AnimationPlayer", true, false)
	for i: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
		malhas[String(i.name)] = i
		if m.has(String(i.name)): i.material_override = _material(String(i.name), m[String(i.name)])
	# o sufixo -loop do arquivo já vira repetição na importação
	return self

func _material(qual: String, d: Dictionary) -> Material: return material(qual, d)

static func material(qual: String, d: Dictionary) -> Material:
	if qual in ["cilios", "sobrancelha"]:
		var f := StandardMaterial3D.new(); f.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; f.albedo_texture = _tex(d.tex); f.albedo_color = Color(d.cor); f.cull_mode = BaseMaterial3D.CULL_DISABLED; f.roughness = 0.9; f.metallic_specular = 0.1; f.no_depth_test = false; f.render_priority = 1; return f
	if qual in ["pele", "cabelo", "olhos"]:
		var s := ShaderMaterial.new(); s.shader = load("res://sombras/%s.gdshader" % {"pele": "pele", "olhos": "olho"}.get(qual, "cabelo")); var tx := _tex(d.get("tex", ""))
		match qual:
			"pele": s.set_shader_parameter("pele_tex", tx); s.set_shader_parameter("tem_tex", tx != null); s.set_shader_parameter("tom", Color(d.cor)); s.set_shader_parameter("mistura", d.get("mistura", 0.7))
			"olhos": s.set_shader_parameter("olho_tex", tx)
			_: s.set_shader_parameter("fio", tx); s.set_shader_parameter("cor", Color(d.cor)); _solto(s, tx, Color(d.cor), "afro" in d.tex)
		return s
	var k := ShaderMaterial.new(); k.shader = load("res://sombras/roupa.gdshader"); k.set_shader_parameter("pano", _tex(d.get("tex", ""))); k.set_shader_parameter("cor", Color(d.get("cor", "ffffff"))); k.set_shader_parameter("pinta", 1.0 if d.get("pinta", false) else 0.0); k.set_shader_parameter("rug", d.get("rug", 0.88)); k.set_shader_parameter("ref", d.get("ref", 0.0))
	if d.has("normal"): k.set_shader_parameter("relevo_tex", _tex(d.normal)); k.set_shader_parameter("relevo", d.get("relevo", 1.0))
	return k

## Camadas de fios soltos por cima do cabelo: poucas nos lisos, mais altas no black power.
static func _solto(base: ShaderMaterial, tx: Texture2D, cor: Color, cacho: bool) -> void:
	var de := base; var n := 5 if cacho else 1
	for i in n:
		var s := ShaderMaterial.new(); s.shader = load("res://sombras/cabelo_solto.gdshader"); s.set_shader_parameter("fio", tx); s.set_shader_parameter("cor", cor); s.set_shader_parameter("cacho", 1.0 if cacho else 0.0)
		s.set_shader_parameter("altura", (i + 1) * (0.0065 if cacho else 0.0018)); s.set_shader_parameter("camada", (i + 1.0) / n); de.next_pass = s; de = s

func fazer(n: String, mistura := 0.3, veloc := 1.0) -> void:
	if n == atual: return
	atual = n; dormindo = false; anim.play(n, mistura, veloc)

func _process(dt: float) -> void:
	t += dt; pisca -= dt
	if pisca < -0.16: pisca = randf_range(1.6, 5.0)
	var v := {"piscar": 1.0 if dormindo else sin(clampf(-pisca / 0.16, 0, 1) * PI), "falar": maxf(0, sin(t * 11.0) * 0.5 + sin(t * 17.3) * 0.4) if falando else 0.0}
	for k in ["sorrir", "surpresa", "triste"]: v[k] = expressao.get(k, 0.0)
	for i: MeshInstance3D in malhas.values():
		for k in v: var b := i.find_blend_shape_by_name(k); if b >= 0: i.set_blend_shape_value(b, lerpf(i.get_blend_shape_value(b), v[k], 1.0 if k == "piscar" else minf(1.0, dt * 9.0)))
