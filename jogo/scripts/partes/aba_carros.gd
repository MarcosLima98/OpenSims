extends Parte
## Os carros da casa, a loja, a pintura e o menu ao clicar em um carro.
func _init() -> void: aba = "Carros"; ordem = 50
func chave() -> Variant: return [super.chave(), carros.values().map(func(c): return [c.id, c.cor, c.lote])]

func painel(p: VBoxContainer) -> void:
	if eu.casa == null: p.add_child(ui.corrido("Para ter um carro é preciso ter casa com vaga.", 340)); return
	var meus = carros.values().filter(func(c): return c.lote == eu.casa)
	for c in meus:
		var d: Dictionary = cat.carros[c.modelo]; var tq: float = eu.tanques.get(str(c.id), 100); var op = func(x: Dictionary): return func(): x.merge({"t": "carro", "id": c.id}); ui.quer.emit("enviar", x)
		p.add_child(ui.rot(d.nome, 18, Tela.TINTA, true)); var h = ui.hor(10); p.add_child(h); h.add_child(ui.rot("Tanque", 14)); h.add_child(ui.barra(tq)); h.add_child(ui.rot("%d%%" % tq, 13, Tela.SUAVE)); var f = ui.flui(); p.add_child(f)
		f.add_child(ui.ficha("Dirigir", true, func(): ui.quer.emit("enviar", {"t": "entrar_carro", "id": c.id}))); f.add_child(ui.ficha("Mostrar", false, func(): ui.quer.emit("mostrar", c))); f.add_child(ui.ficha("Abastecer", false, op.call({"op": "abastecer"}))); f.add_child(ui.ficha("Trazer (15)", false, op.call({"op": "guincho"}), "Leva o carro para a vaga de casa")); f.add_child(ui.ficha("Pintar", false, func(): janela_pintar(c))); f.add_child(ui.ficha("Vender", false, func(): ui.confirmar("Vender %s?" % d.nome, "Você recebe %d pitangas e não dá para desfazer." % int(d.preco * 0.6), "Vender", op.call({"op": "vender"})))); p.add_child(ui.risco())
	if meus.size() < 2: p.add_child(ui.forte_botao("Ver carros à venda", loja))


## Miniatura 3D de um carro dentro de um cartão.
func _foto_carro(k: String, cor: int, tam := Vector2(250, 140)) -> SubViewportContainer:
	var s = SubViewportContainer.new(); s.custom_minimum_size = tam; s.stretch = true; var p = SubViewport.new(); p.own_world_3d = true; p.size = tam; p.render_target_update_mode = SubViewport.UPDATE_ONCE; p.msaa_3d = Viewport.MSAA_4X; s.add_child(p); var n = Node3D.new(); p.add_child(n); var e = WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color("d5e0d6"); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("f3ead8"); e.environment.ambient_light_energy = 0.75; e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX; n.add_child(e)
	var l = DirectionalLight3D.new(); l.rotation_degrees = Vector3(-48, 28, 0); l.light_energy = 1.6; l.shadow_enabled = true; n.add_child(l); var c = Camera3D.new(); n.add_child(c); c.fov = 30; c.position = Vector3(4.2, 2.2, 5.8); c.look_at_from_position(c.position, Vector3(0, 0.55, 0)); var chao = Malha.new(); chao.quad("piso:cfc8b4", Vector3(-20, 0, -20), Vector3(20, 0, -20), Vector3(20, 0, 20), Vector3(-20, 0, 20), Vector3.UP); n.add_child(chao.no("chao")); n.add_child(Carro.new().do_catalogo(cat.carros[k], Color(cat.pinturas[cor]))); return s

func loja() -> void:
	var v = ui.janela("Garagem Pé na Tábua", 850); v.add_child(ui.corrido("Você tem %s pitangas. Entregamos na vaga ao lado da sua casa." % ui.milhar(eu.dinheiro), 850)); var g = GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 14); g.add_theme_constant_override("v_separation", 14); v.add_child(ui.rolagem(g, Vector2(850, 560))); var ks = cat.carros.keys(); ks.sort_custom(func(a, b): return cat.carros[a].preco < cat.carros[b].preco)
	for n in ks.size():
		var k: String = ks[n]; var d: Dictionary = cat.carros[k]; var est = {"cor": n % cat.pinturas.size()}; var c = PanelContainer.new(); c.add_theme_stylebox_override("panel", ui._fundo()); g.add_child(c); var q = ui.vert(6); c.add_child(q); var foto = ui.vert(0); q.add_child(foto); var cores = ui.hor(5)
		var pinta = func(eu_: Callable):
			for x in foto.get_children() + cores.get_children(): x.queue_free()
			foto.add_child(_foto_carro(k, est.cor)); for i in cat.pinturas.size(): cores.add_child(ui.bolinha(Color(cat.pinturas[i]), i == est.cor, func(): est.cor = i; eu_.call(eu_), 22))
		pinta.call(pinta); var h = ui.hor(); q.add_child(h); h.add_child(ui.rot(d.nome, 18, Tela.TINTA, true)); h.add_child(ui.mola()); h.add_child(ui.rot(ui.milhar(d.preco), 17, Tela.BARRO, true)); q.add_child(ui.corrido("%s %d lugares." % [d.desc, d.lugares], 245, 13)); q.add_child(cores)
		for m in [["Velocidade", d.vmax / 15.0], ["Arranque", d.acel / 7.5], ["Economia", (1.7 - d.get("gasto", 1.0)) * 0.9], ["Na grama", d.get("grama", 0.5)]]: var z = ui.hor(); q.add_child(z); var r = ui.rot(m[0], 13, Tela.SUAVE); r.custom_minimum_size.x = 76; z.add_child(r); z.add_child(ui.barra(m[1] * 100, Tela.JADE))
		var falta: float = d.preco - eu.dinheiro; var b = ui.forte_botao("Faltam " + ui.milhar(falta) if falta > 0 else "Comprar", func(): ui.quer.emit("enviar", {"t": "carro", "op": "comprar", "modelo": k, "cor": est.cor}); ui.fechar_janela()); b.disabled = falta > 0; q.add_child(b)
func janela_pintar(c: Dictionary) -> void:
	var v = ui.janela("Pintar " + cat.carros[c.modelo].nome, 380); var est = {"cor": int(c.cor)}; var foto = ui.vert(0); v.add_child(foto); var cores = ui.hor(6); v.add_child(cores)
	var pinta = func(eu_: Callable):
		for x in foto.get_children() + cores.get_children(): x.queue_free()
		foto.add_child(_foto_carro(c.modelo, est.cor, Vector2(380, 210))); for i in cat.pinturas.size(): cores.add_child(ui.bolinha(Color(cat.pinturas[i]), i == est.cor, func(): est.cor = i; eu_.call(eu_), 32))
	pinta.call(pinta); v.add_child(ui.forte_botao("Pintar por 60", func(): ui.quer.emit("enviar", {"t": "carro", "op": "pintar", "id": c.id, "cor": est.cor}); ui.fechar_janela()))

func no_carro(c: Dictionary, l: Array) -> void:
	var meu: bool = c.lote == eu.casa; var tem = gente.values().any(func(g): return g.no.carro == c.id and g.no.assento == 0); var entra = func(): jogo.rede.enviar({"t": "entrar_carro", "id": c.id})
	if meu and not tem: l.append({"nome": "Dirigir", "faz": entra})
	elif tem: l.append({"nome": "Pegar carona", "faz": entra})
	if meu: l.append({"nome": "Pintar", "nota": "custa 60", "nao": "faltam pitangas" if eu.dinheiro < 60 else "", "faz": func(): janela_pintar(c)}); l.append({"nome": "Encher o tanque", "nota": "%d%%" % eu.tanques.get(str(c.id), 100), "faz": func(): jogo.rede.enviar({"t": "carro", "op": "abastecer", "id": c.id})})
