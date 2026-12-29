extends Parte
## Os planos do dia.
func _init() -> void: aba = "Planos"; ordem = 10

func painel(p: VBoxContainer) -> void:
	p.add_child(ui.rot("Planos de hoje", 17, Tela.TINTA, true))
	for q in eu.planos: var a: Dictionary = cat.acoes.get(q.acao, cat.sociais.get(q.acao, {"nome": q.acao})); par(p, a.nome, ("encomenda, " if q.get("trab", false) else "") + ("feito" if q.feito >= q.meta else "%d de %d, vale %d" % [q.feito, q.meta, q.premio]), q.feito >= q.meta)
