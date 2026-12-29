extends Parte
## Tela inicial: escolher, criar, renomear, duplicar e apagar cidades, e voltar para uma cópia de segurança.
var atual := "mundo"; var nome := "Minha cidade"; var lembra := true
func _init() -> void: ordem = 5
func _ready() -> void:
	if OS.has_environment("OPENSIM_MUNDO"): lembra = false; atual = OS.get_environment("OPENSIM_MUNDO").get_file().get_basename()
	else: atual = jogo.ajuste.get_value("cidade", "atual", atual); nome = jogo.ajuste.get_value("cidade", "nome", nome)
	if not FileAccess.file_exists(arquivo()) and atual != "mundo" and lembra: atual = "mundo"; nome = "Minha cidade"

func pasta() -> String: return jogo._mundo().get_base_dir()
func arquivo() -> String: return pasta().path_join(atual + ".json")
func lugar() -> String: return "local" if atual == "mundo" else "cidade:" + atual
func escolher(id: String, n: String) -> void:
	atual = id; nome = n
	if lembra: jogo.ajuste.set_value("cidade", "atual", id); jogo.ajuste.set_value("cidade", "nome", n); jogo.ajuste.save("user://ajustes.cfg")

## Pede uma operação ao Python. Devolve {"ok": ...} ou {"erro": "..."}.
func pedir(args: Array) -> Dictionary:
	if args[0] in ["voltar", "apagar", "renomear"] and jogo._porta_em_uso(jogo._porta()): return {"erro": "Feche a cidade que está aberta neste computador antes de mexer nas cidades salvas."}
	var r: Array = jogo._saida(PackedStringArray(["-m", "servidor.cidades", pasta()] + args)); var d: Variant = JSON.parse_string(r[1].get_slice("\n", r[1].get_slice_count("\n") - 1))
	return d if d is Dictionary else {"erro": "Não consegui abrir a lista de cidades."}

func no_inicio(v: VBoxContainer) -> void:
	var h := ui.hor(8); v.add_child(h); var t := ui.rot(nome, 17, Tela.JADE, true); t.clip_text = true; t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(t); h.add_child(ui.ficha("Trocar de cidade", false, func(): abrir(), "", 15))

func _faz(args: Array, depois := Callable()) -> void:
	var r := pedir(args); if depois.is_valid() and not r.has("erro"): depois.call(r.ok)
	abrir(r.get("erro", ""))

func abrir(aviso := "") -> void:
	var r := pedir(["listar"]); if r.has("erro"): aviso = r.erro
	var v := ui.janela("Suas cidades", 720); var l := ui.vert(10); v.add_child(ui.rolagem(l, Vector2(720, 330))); var lista: Array = r.get("ok", [])
	if lista.is_empty() and aviso == "": l.add_child(ui.corrido("A primeira cidade nasce quando você clicar em jogar. Aqui você pode criar outras.", 690, 15, Tela.SUAVE))
	for c in lista: l.add_child(_cartao(c))
	if aviso: v.add_child(ui.corrido(aviso, 720, 15, Tela.BARRO))
	var h := ui.hor(); v.add_child(h); var e := ui.campo("Nome da cidade nova"); e.max_length = 32; e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(e)
	var cria := func() -> void: if e.text.strip_edges(): _faz(["criar", e.text], func(id): escolher(id, e.text.strip_edges()))
	h.add_child(ui.ficha("Criar cidade", true, cria)); e.text_submitted.connect(func(_t): cria.call())
	_atualiza_inicio()

func _atualiza_inicio() -> void: if ui.tela_ini: var m: Control = ui.modal; ui.modal = null; ui.inicio(); if m: ui.modal = m; m.move_to_front()

func _cartao(c: Dictionary) -> Control:
	var caixa := ui.vert(4); var h := ui.hor(10); caixa.add_child(h); h.add_child(ui.rot(c.nome, 18, Tela.TINTA, true)); h.add_child(ui.mola()); h.add_child(ui.rot(c.quando, 13, Tela.SUAVE))
	var quem: String = ", ".join(PackedStringArray(c.gente)) if c.gente else "ninguém mora aqui ainda"
	caixa.add_child(ui.corrido("O arquivo está estragado. Ao jogar, volto para a cópia mais nova." if c.estragada else "Dia %d. Família: %s." % [c.dia, quem], 690, 14, Tela.BARRO if c.estragada else Tela.SUAVE))
	var b := ui.hor(6); caixa.add_child(b); var essa: bool = c.id == atual
	b.add_child(ui.ficha("Escolhida" if essa else "Escolher", essa, func(): escolher(c.id, c.nome); abrir()))
	b.add_child(ui.ficha("Mudar o nome", false, func(): _renomear(c))); b.add_child(ui.ficha("Duplicar", false, func(): _faz(["duplicar", c.id]))); b.add_child(ui.ficha("Cópias de segurança", false, func(): copias(c)))
	var apaga: Button = ui.ficha("Apagar", false, func(): pass); b.add_child(apaga)
	apaga.pressed.connect(func():
		if apaga.text == "Apagar": apaga.text = "Apagar mesmo?"; return
		_faz(["apagar", c.id], func(_o): if essa: escolher("mundo", "Minha cidade")))
	caixa.add_child(HSeparator.new()); return caixa

func _renomear(c: Dictionary) -> void:
	var v := ui.janela("Mudar o nome", 420); var e := ui.campo("Nome da cidade"); e.text = c.nome; e.max_length = 32; v.add_child(e)
	var vai := func() -> void: if e.text.strip_edges(): _faz(["renomear", c.id, e.text], func(_o): if c.id == atual: escolher(atual, e.text.strip_edges()))
	v.add_child(ui.forte_botao("Guardar", vai)); e.text_submitted.connect(func(_t): vai.call())

func copias(c: Dictionary, aviso := "") -> void:
	var r := pedir(["copias", c.id]); var v := ui.janela("Cópias de " + str(c.nome), 560); v.add_child(ui.corrido("O jogo guarda uma cópia ao abrir a cidade e a cada meia hora. Voltar para uma cópia não perde nada: a cidade de agora também é guardada.", 560, 15, Tela.SUAVE))
	var l := ui.vert(8); v.add_child(ui.rolagem(l, Vector2(560, 260))); for q in r.get("ok", []): var h := ui.hor(10); l.add_child(h); h.add_child(ui.rot(q.quando, 16)); h.add_child(ui.rot("feita por você" if q.mao else "", 13, Tela.SUAVE)); h.add_child(ui.mola()); h.add_child(ui.ficha("Voltar para esta", false, func(): var x := pedir(["voltar", c.id, q.id]); copias(c, x.get("erro", "Pronto. A cidade voltou para " + q.quando + "."))))
	if r.has("erro"): aviso = r.erro
	elif not r.ok: l.add_child(ui.corrido("Nenhuma cópia ainda.", 540, 15, Tela.SUAVE))
	if aviso: v.add_child(ui.corrido(aviso, 560, 15, Tela.BARRO))
	var h2 := ui.hor(); v.add_child(h2); h2.add_child(ui.ficha("Guardar uma cópia agora", true, func(): var x := pedir(["copiar", c.id]); copias(c, x.get("erro", "Cópia guardada.")))); h2.add_child(ui.ficha("Ver as cidades", false, func(): abrir()))
