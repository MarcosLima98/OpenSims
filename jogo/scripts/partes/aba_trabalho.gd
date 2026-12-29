extends Parte
## Carreiras e o emprego atual.
func _init() -> void: aba = "Trabalho"; ordem = 40

func _emp(d: Dictionary) -> Callable: return func(): d["t"] = "emprego"; ui.quer.emit("enviar", d)
func painel(p: VBoxContainer) -> void:
	var t: Variant = eu.trab
	if t == null:
		p.add_child(ui.corrido("Escolha uma carreira. Dá para trocar quando quiser.", 340))
		for k in cat.carreiras: var c: Dictionary = cat.carreiras[k]; p.add_child(ui.risco()); var h = ui.hor(); p.add_child(h); h.add_child(ui.rot(c.nome, 16, Tela.TINTA, true)); h.add_child(ui.mola()); h.add_child(ui.ficha("Entrar", false, _emp({"op": "entrar", "carreira": k}))); p.add_child(ui.corrido("%s Das %dh às %dh, %d por hora. Usa %s." % [c.desc, c.turno[0], c.turno[1], c.niveis[0].hora, cat.habilidades[c.hab].nome], 340, 13))
		return
	var c: Dictionary = cat.carreiras[t.c]; p.add_child(ui.rot(t.cargo, 19, Tela.TINTA, true)); p.add_child(ui.corrido("%s, das %dh às %dh, folga %s. %d por hora." % [c.ramos[t.r].nome if t.r else c.nome, c.turno[0], c.turno[1], " e ".join(c.folgas.map(func(q): return Interface.DIAS[int(q)])) if c.folgas else "nenhuma", t.hora], 340))
	var h = ui.hor(10); p.add_child(h); h.add_child(ui.rot("Reconhecimento", 14)); h.add_child(ui.barra(t.p)); h.add_child(ui.rot("%d%%" % int(t.p), 13, Tela.SUAVE))
	if t.escolher:
		p.add_child(ui.rot("Escolha seu caminho nesta carreira:", 14, Tela.BARRO, true)); for k in c.ramos: var q = ui.hor(); p.add_child(q); var v = ui.vert(0); q.add_child(v); v.add_child(ui.rot(c.ramos[k].nome, 15, Tela.TINTA, true)); v.add_child(ui.corrido(c.ramos[k].desc, 250, 13)); q.add_child(ui.mola()); q.add_child(ui.ficha("Seguir", true, _emp({"op": "ramo", "v": k})))
	elif t.prox != null: p.add_child(ui.corrido("Próximo cargo: %s. %s." % [t.prox.nome, "Habilidade pronta" if eu.hab[c.hab] >= t.prox.pede else "Pede %s %d (você tem %d)" % [cat.habilidades[c.hab].nome, t.prox.pede, int(eu.hab[c.hab])]], 340, 14))
	elif t.topo: p.add_child(ui.corrido("Você chegou ao topo da carreira!", 340))
	var f = ui.flui(); p.add_child(f); for k in cat.ritmos: f.add_child(ui.ficha(cat.ritmos[k].nome, t.ritmo == k, _emp({"op": "ritmo", "v": k}), cat.ritmos[k].desc))
	var g = ui.flui(); p.add_child(g); g.add_child(ui.ficha("Ir trabalhar", false, _emp({"op": "ir"}))); g.add_child(ui.ficha("Vai sozinho: " + ("sim" if t.auto else "não"), false, _emp({"op": "auto", "v": not t.auto}))); g.add_child(ui.ficha("Sair do emprego", false, func(): ui.confirmar("Sair do emprego?", "Você deixa o cargo de %s. Se voltar um dia, recomeça um nível abaixo." % t.cargo, "Sair do emprego", _emp({"op": "sair"}))))
