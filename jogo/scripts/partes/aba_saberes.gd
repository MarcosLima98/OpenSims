extends Parte
## As habilidades do personagem.
func _init() -> void: aba = "Saberes"; ordem = 30
func chave() -> Variant: return eu.hab

func painel(p: VBoxContainer) -> void:
	p.add_child(ui.rot("O que você sabe fazer", 17, Tela.TINTA, true))
	for k in cat.habilidades: var v: float = eu.hab[k]; var h = ui.hor(10); p.add_child(h); var r = ui.rot(cat.habilidades[k].nome, 15); r.custom_minimum_size.x = 110; h.add_child(r); h.add_child(ui.barra(100.0 if v >= 10 else fmod(v, 1.0) * 100, Tela.JADE)); h.add_child(ui.rot("nível %d" % int(v), 13, Tela.SUAVE))
