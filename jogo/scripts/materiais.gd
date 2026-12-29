class_name Materiais
## Tabela única de materiais do jogo. "tex" é a pasta em arte/materiais; sem ela, fica a cor lisa.
static var _feitos := {}; static var noturnos: Array = []; static var LISTA_VIVA := {}
const LISTA := {
	"cal": {"tex": "beige_wall_001", "tinta": "efe5d2", "pinta": 1.0, "esc": 2.4, "rug": 1.0},
	"cal_jade": {"tex": "beige_wall_001", "tinta": "4f7d70", "pinta": 1.0, "esc": 2.4},
	"cal_barro": {"tex": "beige_wall_001", "tinta": "c27a55", "pinta": 1.0, "esc": 2.4},
	"cal_mostarda": {"tex": "beige_wall_001", "tinta": "d9a950", "pinta": 1.0, "esc": 2.4},
	"cal_azul": {"tex": "beige_wall_001", "tinta": "7f9db0", "pinta": 1.0, "esc": 2.4},
	"int_creme": {"tex": "beige_wall_001", "tinta": "eadfca", "pinta": 1.0, "esc": 2.4, "relevo": 0.5},
	"int_salvia": {"tex": "beige_wall_001", "tinta": "a9b79c", "pinta": 1.0, "esc": 2.4, "relevo": 0.5},
	"int_barro": {"tex": "beige_wall_001", "tinta": "cf9474", "pinta": 1.0, "esc": 2.4, "relevo": 0.5},
	"int_nevoa": {"tex": "beige_wall_001", "tinta": "c3cfd2", "pinta": 1.0, "esc": 2.4, "relevo": 0.5},
	"azulejo": {"tex": "interior_tiles", "tinta": "dfeae4", "esc": 1.6, "pinta": 1.0, "rug": 0.5},
	"taco": {"tex": "herringbone_parquet", "tinta": "ffffff", "esc": 1.8, "rug": 0.85},
	"granilite": {"tex": "terrazzo_tiles", "tinta": "ddd2c0", "pinta": 0.85, "esc": 1.8, "rug": 0.7},
	"ceramica": {"tex": "terracotta_floor_tiles", "tinta": "ffffff", "esc": 1.8},
	"nogueira": {"tex": "european_walnut_veneer_05", "tinta": "87563a", "pinta": 0.85, "esc": 1.2, "liso": "7a4f35"},
	"carvalho": {"tex": "ash_veneer", "tinta": "e8c69a", "esc": 1.2, "liso": "c79a68"},
	"deque": {"tex": "brown_planks_05", "tinta": "ffffff", "esc": 1.6, "liso": "8a6042"},
	"telha": {"tex": "clay_roof_tiles_02", "tinta": "ffffff", "esc": 2.0, "liso": "a9583c"},
	"asfalto": {"tex": "clean_asphalt", "tinta": "d0d0d4", "esc": 3.0, "liso": "5a5a5c"},
	"concreto": {"tex": "brushed_concrete", "tinta": "cfc6b6", "pinta": 0.9, "esc": 2.0, "liso": "b5b0a6"},
	"linho": {"tex": "rough_linen", "tinta": "e9dfcc", "pinta": 1.0, "esc": 0.5},
	"linho_jade": {"tex": "rough_linen", "tinta": "3f7467", "pinta": 1.0, "esc": 0.5},
	"linho_barro": {"tex": "rough_linen", "tinta": "b9603f", "pinta": 1.0, "esc": 0.5},
	"linho_mostarda": {"tex": "rough_linen", "tinta": "d8a23f", "pinta": 1.0, "esc": 0.5},
	"boucle": {"tex": "wool_boucle", "tinta": "e6dccb", "pinta": 1.0, "esc": 0.4},
	"tronco": {"tex": "bark_brown_02", "tinta": "ffffff", "esc": 1.0, "liso": "6d5846"},
	"concreto_porao": {"tex": "brushed_concrete", "tinta": "8f867a", "pinta": 0.9, "esc": 2.0, "liso": "857d72"},
	"morro": {"tinta": "71844a", "rug": 1.0},
	"terra": {"tex": "brown_mud_leaves_01", "tinta": "ffffff", "esc": 1.5, "liso": "5d4433"},
	"esmalte": {"tinta": "f4f1ea", "rug": 0.18}, "esmalte_jade": {"tinta": "3f7467", "rug": 0.25},
	"armario": {"tinta": "5f7f74", "rug": 0.5}, "pedra": {"tinta": "ece7de", "rug": 0.22},
	"branco": {"tinta": "f3eee4", "rug": 0.55}, "preto": {"tinta": "202224", "rug": 0.45}, "borracha": {"tinta": "1b1c1e", "rug": 0.85},
	"latao": {"tinta": "c99a4b", "rug": 0.32, "metal": 1.0}, "aco": {"tinta": "c8cbce", "rug": 0.26, "metal": 1.0}, "grafite": {"tinta": "3a3d40", "rug": 0.4, "metal": 0.7},
	"couro": {"tex": "brown_leather", "tinta": "ffffff", "esc": 0.6, "liso": "8a5b3d", "rug": 0.7}, "lataria_lisa": {"tinta": "b5482f", "rug": 0.25},
	"palhinha": {"tex": "rough_linen", "tinta": "c99a5e", "pinta": 1.0, "esc": 0.25}, "tapete": {"tex": "wool_boucle", "tinta": "b98a68", "pinta": 1.0, "esc": 0.6},
	"papel": {"tinta": "faf5ea", "rug": 0.9}, "faixa": {"tinta": "e9e3d2", "rug": 0.8},
}
static func _tex(pasta: String, qual: String) -> Texture2D:
	var p := "res://arte/materiais/%s/%s.jpg" % [pasta, qual]
	return load(p) if ResourceLoader.exists(p) else null

static func pegar(k: String) -> Material:
	if _feitos.has(k): return _feitos[k]
	var m: Material
	if ":" in k:
		var tipo := k.get_slice(":", 0); var cor := Color(k.get_slice(":", 1))
		if tipo in ["luz1", "luz2"]:                 # acende à noite, ou fica sempre aceso
			var e := StandardMaterial3D.new(); e.albedo_color = cor; e.roughness = 0.5; e.emission_enabled = true; e.emission = cor.lerp(Color("ffcf90"), 0.4 if tipo == "luz1" else 0.0); e.emission_energy_multiplier = 0.0 if tipo == "luz1" else 1.2; m = e
			if tipo == "luz1": noturnos.append(e)
		elif tipo == "folha":
			var f := StandardMaterial3D.new(); f.albedo_color = cor; f.roughness = 0.75; f.backlight_enabled = true; f.backlight = cor * 0.4; f.cull_mode = BaseMaterial3D.CULL_DISABLED; m = f
		elif tipo == "agua":
			var a := ShaderMaterial.new(); a.shader = load("res://sombras/agua.gdshader"); a.set_shader_parameter("ruido", Verde.ruido()); a.set_shader_parameter("fundo", cor); m = a
		else:
			var b: Dictionary = {"cal": LISTA.cal, "telha": LISTA.telha, "int": LISTA.int_creme, "pano": LISTA.linho, "mad": LISTA.nogueira, "tapete": LISTA.tapete, "piso": LISTA.concreto, "boucle": LISTA.boucle, "couro": LISTA.couro, "veludo": {"rug": 0.62}}.get(tipo, {"rug": 0.5}).duplicate(); b.tinta = cor.to_html(false); b.liso = b.tinta
			if tipo == "verniz": b.rug = 0.16
			if b.has("tex"): b.pinta = 1.0
			LISTA_VIVA[k] = b; m = _solido(b)
	elif k.begins_with("vidro"):
		var v := StandardMaterial3D.new(); v.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; v.albedo_color = Color(0.62, 0.75, 0.76, 0.16); v.roughness = 0.03; v.metallic_specular = 0.9; v.cull_mode = BaseMaterial3D.CULL_DISABLED; m = v
		if k == "vidro_aceso": v.emission_enabled = true; v.emission = Color("ffbe70"); v.emission_energy_multiplier = 0.0; v.set_meta("forca", 0.16); noturnos.append(v)
	elif k == "espelho":
		var e := StandardMaterial3D.new(); e.albedo_color = Color("dfe6e6"); e.metallic = 1.0; e.roughness = 0.03; m = e
	elif k == "lanterna":
		var e := StandardMaterial3D.new(); e.albedo_color = Color("8f1c14"); e.roughness = 0.12; e.emission_enabled = true; e.emission = Color("a01810"); e.emission_energy_multiplier = 0.35; m = e
	elif k == "luz_farol":
		var e := StandardMaterial3D.new(); e.albedo_color = Color("f7f4ea"); e.roughness = 0.08; e.metallic = 0.3; m = e
	elif k.begins_with("luz"):
		var e := StandardMaterial3D.new(); e.albedo_color = Color("fff1d6"); e.emission_enabled = true; e.emission = Color("ffd9a0"); e.emission_energy_multiplier = 0.0; m = e; noturnos.append(e)
	else:
		m = _solido(LISTA.get(k, {"tinta": "ff00ff"}))
	_feitos[k] = m
	return m

static func _solido(d: Dictionary) -> Material:
	var m: Material
	var s := ShaderMaterial.new(); s.shader = load("res://sombras/solido.gdshader")
	var c: Texture2D = _tex(d.get("tex", ""), "cor") if d.has("tex") else null
	if c:
		s.set_shader_parameter("cor_tex", c); s.set_shader_parameter("normal_tex", _tex(d.tex, "normal")); s.set_shader_parameter("arm_tex", _tex(d.tex, "arm"))
	s.set_shader_parameter("tinta", Color(d.tinta if c or not d.has("liso") else d.liso))
	s.set_shader_parameter("so_luz", d.get("pinta", 0.0) if c else 0.0); s.set_shader_parameter("escala", d.get("esc", 1.0)); s.set_shader_parameter("aspereza", d.get("rug", 0.9 if c == null else 1.0))
	s.set_shader_parameter("metal", d.get("metal", 0.0)); s.set_shader_parameter("relevo", d.get("relevo", 1.0)); m = s
	return m
