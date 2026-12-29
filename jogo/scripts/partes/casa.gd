extends Parte
## Aba Casa: conta, limpeza, consertos e imprevistos.
func _init() -> void: aba = "Casa"; ordem = 45

func _sis(n: String) -> Dictionary: var v: Variant = eu.get("sis", {}).get(n); return v if v is Dictionary else {}
func chave() -> Variant: return [["contas", "limpeza", "consertos", "perigos"].map(_sis), eu.casa, eu.dinheiro >= _sis("contas").get("divida", 0)]
func _dias(n: int) -> String: return "hoje" if n <= 0 else "amanhã" if n == 1 else "em %d dias" % n
func _pede(t: String) -> Callable: return func(): enviar({"t": t})

func painel(p: VBoxContainer) -> void:
	if eu.casa == null: p.add_child(ui.corrido("Você ainda não tem casa. Faça amizade e alguém pode convidar você para morar junto.", 340)); return
	var c := _sis("contas"); var l := _sis("limpeza"); var q := _sis("consertos"); var g := _sis("perigos")
	if g.get("fogo", false): p.add_child(ui.corrido("Fogo na casa! Clique nas chamas para apagar.", 340, 16, Tela.BARRO))
	if c:
		if c.divida:
			par(p, "Conta da casa", Interface.milhar(c.divida)); p.add_child(ui.corrido("Energia cortada: aparelhos elétricos não funcionam até você pagar." if c.cortada else "Vence %s." % _dias(c.vence), 340, 14, Tela.BARRO if c.cortada or c.vence <= 0 else Tela.SUAVE))
			var b := ui.forte_botao("Pagar", _pede("pagar_conta")); b.disabled = eu.dinheiro < c.divida; p.add_child(b)
		else: par(p, "Contas em dia", "próxima " + _dias(c.prox), true)
		p.add_child(ui.ficha("Débito automático: sim" if c.auto else "Débito automático: não", c.auto, func(): enviar({"t": "debito", "v": not c.auto})))
	p.add_child(ui.risco())
	if l:
		par(p, "Limpeza", "limpa" if l.n == 0 else "%d sujeiras" % l.n if l.n > 1 else "1 sujeira", l.n == 0)
		if l.vindo: p.add_child(ui.rot("A faxina está a caminho.", 14, Tela.SUAVE))
		elif l.n: p.add_child(ui.ficha("Chamar faxina (%d)" % l.preco, false, _pede("faxina")))
	if q:
		par(p, "Aparelhos", "funcionando" if not q.lista else "%d com defeito" % q.lista.size(), not q.lista)
		var f := ui.flui(); if q.lista: p.add_child(f)
		for i in q.lista: var o: Dictionary = jogo.cidade.achar(i); if o: f.add_child(ui.ficha(cat.objetos[o.tipo].nome, false, func(): jogo._quer("mostrar", {"x": o.x, "z": o.z, "andar": o.andar})))
		if q.vindo: p.add_child(ui.rot("O técnico está a caminho.", 14, Tela.SUAVE))
		elif q.lista: p.add_child(ui.ficha("Chamar técnico (%d)" % q.preco, false, _pede("tecnico")))
	if g:
		p.add_child(ui.risco()); par(p, "Alarme", "instalado" if g.alarme else "não tem", g.alarme)
		p.add_child(ui.ficha("Incêndio e roubo: sim" if g.liga else "Incêndio e roubo: não", g.liga, func(): enviar({"t": "imprevistos", "v": not g.liga}), "Com alarme, os bombeiros chegam antes e ladrões fogem."))
