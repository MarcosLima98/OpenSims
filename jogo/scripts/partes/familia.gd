extends Parte
## A família do jogador: os retratos no canto da tela, a troca de quem ele controla e a chegada de gente nova.
var faixa: HBoxContainer; var retratos := {}; var visto: Variant; var criando := false

func _init() -> void: sistema = "familia"; ordem = 5

func entrou(_dados: Variant) -> void:
	faixa = ui.hor(8); faixa.alignment = BoxContainer.ALIGNMENT_BEGIN; ui.hud.add_child(faixa); ui.prender(faixa, Control.PRESET_BOTTOM_LEFT, 20, -20); visto = null

func saiu() -> void:
	if criando: _fim()
	if faixa: faixa.queue_free(); faixa = null
	retratos.clear()

func _familia() -> Dictionary: var f: Variant = eu.get("sis", {}).get(sistema); return f if f else {"gente": [], "cabe": false}
func _minha(g: Dictionary) -> bool: return gente.has(voce) and _mao(g) == _mao(gente[voce])
func _mao(g: Dictionary) -> int: return g.dono if g.dono else g.id

func eu_mudou() -> void:
	if not faixa: return
	var f := _familia(); var chave_: Array = [f.gente.map(func(m): return [m.id, [gente[int(m.id)].no.ap, gente[int(m.id)].fase, gente[int(m.id)].nome] if gente.has(int(m.id)) else null]), f.cabe]
	if str(chave_) != str(visto): visto = chave_; _montar(f)
	for m in f.gente: if retratos.has(int(m.id)): retratos[int(m.id)].mostrar(m, int(m.id) == voce)

func _montar(f: Dictionary) -> void:
	for c in faixa.get_children(): c.queue_free()
	retratos.clear()
	for i in f.gente.size():
		var id := int(f.gente[i].id); if not gente.has(id): visto = null; continue
		var r := Retrato.new().montar(ui, gente[id], i + 1); r.pressed.connect(func(): trocar(id)); faixa.add_child(r); retratos[id] = r
	if f.cabe: var b := ui.botao("+"); b.custom_minimum_size = Vector2(44, 44); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.tooltip_text = "Trazer alguém para a família"; b.pressed.connect(criar); faixa.add_child(b)

func trocar(id: int) -> void:
	if id == voce: jogo.seguir = true; return
	jogo.som("clique"); enviar({"t": "controlar", "id": id})

func tecla(ev: InputEventKey) -> bool:
	var n := ev.keycode - KEY_1; var g: Array = _familia().gente
	if n < 0 or n >= g.size() or ui.modal: return false
	trocar(int(g[n].id)); return true

func na_pessoa(g: Dictionary, l: Array) -> void:
	if g.id != voce and _minha(g): l.append({"nome": "Controlar " + g.nome.get_slice(" ", 0), "faz": func(): trocar(g.id)})

# ---------- gente nova ----------
func criar() -> void:
	if criando or jogo.meu_carro(): if not criando: ui.aviso("Saia do carro primeiro."); return
	criando = true; jogo.obra.fechar(); var ap := Interface.sortear(); var eu_no: Morador = gente[voce].no; var lado := Vector3(cos(eu_no.rotation.y), 0, -sin(eu_no.rotation.y)); var p := Morador.new(); jogo.add_child(p); jogo.previa = p
	p.vestir(ap); p.position = eu_no.position + lado * 0.9; p.rotation.y = eu_no.rotation.y; jogo.reapresentar = true; jogo.seguir = false; jogo.por_fora = true; jogo.foco = p.position + Vector3(0, 1, 0); jogo.dist = 4.5; jogo.incl = 0.12; jogo.giro = eu_no.rotation.y - 0.1
	ui.criacao(ap, "", {"titulo": "Quem vai morar com você?", "botao": "Trazer para casa", "t": "familiar", "fases": Criacao.NOMES.keys(), "de": gente[voce].nome.get_slice(" ", 0), "parentes": jogo.parte("lacos").possiveis, "cancelar": _fim})

func _fim() -> void:
	criando = false; if is_instance_valid(jogo.previa): jogo.previa.queue_free()
	jogo.previa = null; jogo.reapresentar = false; jogo.por_fora = false; jogo.seguir = true; jogo.dist = 14; jogo.incl = 0.6
	if ui.tela_cria: ui.entrar()

func recebeu(d: Variant) -> void:
	if d.has("novo") and criando: _fim(); jogo.som("festa")

## O rosto da pessoa em um círculo, com o humor em volta.
class Retrato extends Button:
	const LADO := 68.0
	var humor := 60.0; var meu := false; var faz := Label.new(); var foto := SubViewport.new(); var quadros := 12
	func montar(ui: Interface, g: Dictionary, n: int) -> Retrato:
		custom_minimum_size = Vector2(84, 98); focus_mode = Control.FOCUS_NONE
		for e in ["normal", "hover", "pressed"]: add_theme_stylebox_override(e, ui.caixa(16, PAPEL_ if e != "hover" else Color("efe4cb"), 4))
		var c := SubViewportContainer.new(); c.stretch = true; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.position = Vector2(8, 5); c.size = Vector2(LADO, LADO); add_child(c); c.material = _redondo()
		foto.own_world_3d = true; foto.msaa_3d = Viewport.MSAA_4X; foto.render_target_update_mode = SubViewport.UPDATE_ALWAYS; c.add_child(foto)
		var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("cfdccf"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("f3ead8"); e.environment.ambient_light_energy = 0.8; e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; foto.add_child(e)
		var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-30, 35, 0); l.light_energy = 1.5; foto.add_child(l)
		var p := Morador.new(); p.fase = g.fase; foto.add_child(p); p.vestir(g.no.ap); p.rotation.y = 0.25
		var cam := Camera3D.new(); foto.add_child(cam); cam.fov = 22; var cabeca: float = p.esq.get_bone_global_rest(p.esq.find_bone("Head")).origin.y + 0.07; cam.look_at_from_position(Vector3(0, cabeca + 0.03, 1.15), Vector3(0, cabeca, 0))
		var nome := ui.rot(g.nome.get_slice(" ", 0), 13, Tela.TINTA, true); nome.position = Vector2(2, 75); nome.size = Vector2(80, 20); nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; nome.clip_text = true; add_child(nome)
		set_meta("n", n); return self
	const PAPEL_ := Color("fbf5e8")
	static func _redondo() -> ShaderMaterial:
		var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = "shader_type canvas_item; void fragment() { float d = distance(UV, vec2(0.5)); COLOR = texture(TEXTURE, UV); COLOR.a = 1.0 - smoothstep(0.44, 0.455, d); }"; return m
	func mostrar(m: Dictionary, meu_: bool) -> void:
		humor = m.humor; meu = meu_; var baixo := "" if m.nivel > 35 else "\n%s em %d%%" % [Tela.NEC[m.pior], m.nivel]
		tooltip_text = "%s: %s%s%s" % [m.nome, Interface.humor_de(humor).to_lower(), "\n" + m.faz if m.faz else "", baixo] + ("" if meu else "\nClique ou aperte %d para controlar" % get_meta("n")); queue_redraw()
	func _process(_d: float) -> void:
		if quadros > 0: quadros -= 1; if quadros == 0: foto.render_target_update_mode = SubViewport.UPDATE_DISABLED
	func _draw() -> void:
		var c := Vector2(8 + LADO / 2, 5 + LADO / 2); var cor := Tela.JADE if humor >= 45 else Tela.MOSTARDA if humor >= 25 else Tela.BARRO
		draw_arc(c, LADO / 2 - 1, 0, TAU, 48, Color("e0d3b6"), 4.0, true); draw_arc(c, LADO / 2 - 1, -PI / 2, -PI / 2 + TAU * humor / 100.0, 48, cor, 4.0, true)
		if meu: draw_style_box(_borda(), Rect2(Vector2.ZERO, size))
	func _borda() -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.draw_center = false; s.set_corner_radius_all(16); s.set_border_width_all(3); s.border_color = Tela.BARRO; return s
