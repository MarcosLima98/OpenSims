extends Parte
## Na reforma: copiar cômodos, guardar a casa e trocar por uma casa pronta.
var mao := {}                 # planta que está na mão, pronta para colar
var vulto: Node3D
func _init() -> void: aba_obra = "Prontas"; ordem = 20

func obra_itens(item: Callable) -> String:
	var f: Dictionary = jogo.obra.f; if f.get("f") != "colar": _largar()
	item.call("Copiar cômodo", null, f.get("f") == "copiar", _marca("copiar"), {"f": "copiar", "dono": self})
	item.call("Guardar casa", null, false, _marca("guardar"), {"f": "guardar", "dono": self, "agora": guardar_casa})
	for p in Planta.todas(): item.call(p.nome, Planta.preco(p), false, _mini(p, Vector2(66, 60)), {"f": "pronta", "dono": self, "agora": ver.bind(p)})
	if f.get("f") == "colar": return "Clique para colar, por %d. R gira, G guarda este cômodo, Esc larga." % Planta.preco(mao)
	if f.get("f") == "copiar": return "Arraste sobre o que você quer copiar: paredes, pisos e móveis."
	return "Copie um cômodo da sua casa ou escolha uma planta pronta."

func _mini(p: Dictionary, tam: Vector2) -> Control: var d := Planta.Desenho.new(); d.p = p; d.custom_minimum_size = tam; return d
func _marca(q: String) -> Control:
	var p := Panel.new(); p.custom_minimum_size = Vector2(52, 52); p.add_theme_stylebox_override("panel", ui._raio(Tela.JADE if q == "copiar" else Tela.MOSTARDA, 10)); var d := Control.new(); d.set_anchors_preset(Control.PRESET_FULL_RECT); d.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(d)
	d.draw.connect(func():
		var c := Tela.PAPEL
		if q == "copiar": d.draw_rect(Rect2(12, 12, 20, 20), c, false, 2.5); d.draw_rect(Rect2(20, 20, 20, 20), c)
		else: d.draw_colored_polygon([Vector2(26, 11), Vector2(42, 25), Vector2(10, 25)], c); d.draw_rect(Rect2(14, 25, 24, 15), c))
	return p

func _meu() -> Lote: return jogo.cidade.lotes[int(eu.casa)]
func _meus() -> Array: return _meu().nivel(jogo.andar_visto).objetos.values()
func _casa_atual() -> Dictionary: return Planta.casa(_meu())

func _largar() -> void: mao = {}; if vulto: vulto.queue_free(); vulto = null
func _pegar(p: Dictionary) -> void:
	_largar(); mao = p; vulto = Node3D.new(); jogo.obra.add_child(vulto)
	for o in p.objetos: if cat.objetos.has(o[0]): var n: Node3D = Objetos.criar(o[0], o[4], "vazio" if o[0] == "canteiro" else ""); vulto.add_child(n); n.transform = Objetos.lugar(o[0], o[1], o[2], o[3])

func guardar_casa() -> void: _pedir_nome("Guardar esta casa", "Casa de " + str(gente[voce].nome), _casa_atual())
func _pedir_nome(titulo: String, sugestao: String, p: Dictionary) -> void:
	if Planta.vazia(p): return ui.aviso("Ainda não tem nada construído aqui.")
	var v := ui.janela(titulo, 420); var c := ui.campo("Nome", 32); c.text = sugestao; v.add_child(c)
	var faz := func(): var n := c.text.strip_edges(); if n: ui.fechar_janela(); ui.aviso("Guardado em Prontas." if Planta.guardar(p, n) else "Não consegui guardar."); jogo.obra.pintar()
	c.text_submitted.connect(func(_t): faz.call()); v.add_child(ui.forte_botao("Guardar", faz)); c.grab_focus(); c.select_all()

func ver(p: Dictionary) -> void:
	var casa: bool = p.get("casa", false); var v := ui.janela(p.nome, 520); var h := ui.hor(18); v.add_child(h); h.add_child(_mini(p, Vector2(230, 260))); var d := ui.vert(8); d.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(d)
	if p.get("texto") is String: d.add_child(ui.corrido(p.texto, 260, 15))
	var custo := Planta.preco(p); var faltam: int = p.objetos.filter(func(o): return not cat.objetos.has(o[0])).size(); par(d, "Preço", Interface.milhar(custo)); par(d, "Móveis", str(p.objetos.size()))
	if faltam: d.add_child(ui.corrido("%d coisas são de mods que esta cidade não tem e vão ficar de fora." % faltam, 260))
	if casa:
		var volta := 0; for o in _meu().todos_objetos(): volta += roundi(cat.objetos[o.tipo].preco * 0.7)
		par(d, "Venda dos seus móveis", "+" + Interface.milhar(volta)); par(d, "Total", Interface.milhar(custo - volta)); d.add_child(ui.corrido("Substitui a sua casa inteira. Você pode voltar atrás com Desfazer.", 260))
		var b := ui.forte_botao("Trocar de casa", func(): ui.fechar_janela(); trocar(p)); b.disabled = custo - volta > eu.dinheiro; d.add_child(b); if b.disabled: d.add_child(ui.rot("Faltam pitangas.", 14, Tela.BARRO))
	else: d.add_child(ui.forte_botao("Colocar", func(): ui.fechar_janela(); _pegar(p); jogo.obra.ferramenta({"f": "colar", "dono": self})))
	if p.minha: d.add_child(ui.ficha("Apagar", false, func(): ui.confirmar("Apagar " + p.nome, "A planta guardada some do seu computador. A sua casa não muda.", "Apagar", func(): DirAccess.remove_absolute(ProjectSettings.globalize_path(p.arq)); jogo.obra.pintar())))

func trocar(p: Dictionary) -> void: _enviar(Planta.para_lote(p, jogo.obra.lote().norte), 0, 0, true)
func _enviar(p: Dictionary, x: int, z: int, limpar: bool) -> void: enviar({"t": "colar", "x": x, "z": z, "limpar": limpar, "planta": {"paredes": p.paredes, "pisos": p.pisos, "objetos": p.objetos}.merged({"telhado": p.telhado} if p.has("telhado") else {})}); jogo.som("por")

# ---------- na casa ----------
func _canto() -> Vector2i: var g: Vector2 = jogo.obra.g; return Vector2i(roundi(g.x - mao.l / 2.0), roundi(g.y - mao.p / 2.0))
func _dentro(c: Vector2i) -> bool: var l: Dictionary = jogo.obra.lote(); return c.x >= l.x and c.y >= l.z and c.x + mao.l <= l.x + 14 and c.y + mao.p <= l.z + 16

func obra_marcas(m: StandardMaterial3D) -> Array:
	var ts := []; var f: String = jogo.obra.f.f
	if f == "copiar" and jogo.obra.ini != Vector2.INF: for q in jogo.obra._quadrados(): ts.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.96, 0.03, 0.96)), Vector3(q[0] + 0.5, 0.08, q[1] + 0.5)))
	elif f == "colar" and mao:
		var c := _canto(); vulto.position = Vector3(c.x, 0.06, c.y); if not _dentro(c): m.albedo_color = Color(0.85, 0.25, 0.18, 0.5)
		for a in mao.paredes: var h: bool = a[0] == "h"; ts.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1, 1.4, 0.2) if h else Vector3(0.2, 1.4, 1)), Vector3(c.x + a[1] + (0.5 if h else 0.0), 0.7, c.y + a[2] + (0.0 if h else 0.5))))
		for q in mao.pisos: ts.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.96, 0.03, 0.96)), Vector3(c.x + q[0] + 0.5, 0.08, c.y + q[1] + 0.5)))
	return ts

func obra_soltar() -> void:
	var l: Dictionary = jogo.obra.lote()
	if jogo.obra.f.f == "copiar":
		var qs: Array = jogo.obra._quadrados(); if not qs or jogo.obra.ini == Vector2.INF: return
		var p := Planta.copiar(l, _meus(), qs[0][0], qs[0][1], qs[-1][0] + 1, qs[-1][1] + 1)
		if Planta.vazia(p): ui.aviso("Não tem nada para copiar aí."); return
		_pegar(p); jogo.som("clique"); jogo.obra.ferramenta({"f": "colar", "dono": self})
	elif mao:
		var c := _canto()
		if _dentro(c): _enviar(Planta.subir(mao, jogo.andar_visto), c.x - l.x, c.y - l.z, false)
		else: jogo.som("nao")

func tecla(ev: InputEventKey) -> bool:
	if not jogo.obra.ativa or jogo.obra.f.get("f") != "colar" or not mao: return false
	if ev.keycode == KEY_R: _pegar(Planta.girar(mao)); return true
	if ev.keycode == KEY_G: _pedir_nome("Guardar este cômodo", "Cômodo", mao); return true
	return false
func obra_fechou() -> void: _largar()
