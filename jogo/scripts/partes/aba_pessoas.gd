extends Parte
## Quem está na cidade, e o menu ao clicar em alguém.
func _init() -> void: aba = "Pessoas"; ordem = 20

func _laco(r: float) -> String: return "rixa" if r < -20 else "conhecidos" if r < 15 else "colegas" if r < 40 else "amigos" if r < 70 else "grandes amigos"
func painel(p: VBoxContainer) -> void:
	var l = gente.values().filter(func(m): return m.id != voce); l.sort_custom(func(a, b): return eu.rel.get(str(a.id), 0) > eu.rel.get(str(b.id), 0)); p.add_child(ui.rot("Quem está na cidade", 17, Tela.TINTA, true))
	for m in l: var r: float = eu.rel.get(str(m.id), 0); par(p, m.nome + ("" if m.npc else "  (jogador)" if not m.dono else "  (sua família)" if m.dono == voce or m.dono == gente[voce].dono else "  (família)"), "%s, %d" % [_laco(r), r])

func na_pessoa(g: Dictionary, l: Array) -> void:
	if g.id == voce: l.append_array([{"nome": "Seguir com a câmera", "faz": func(): jogo.seguir = true}, {"nome": "Mudar aparência", "faz": func(): jogo._trocar_aparencia()}]); return
	var r: float = eu.rel.get(str(g.id), 0)
	for k in cat.sociais:
		var c: Dictionary = cat.sociais[k]; if (c.get("so_jogador", false) and (g.npc or g.casa == eu.casa or eu.casa == null)) or r > c.get("max", 100): continue
		l.append({"nome": c.nome, "nao": "amizade %d" % c.min if r < c.min else jogo._falta(c), "faz": func(): jogo.rede.enviar({"t": "acao", "tipo": "social", "acao": k, "alvo": g.id})})
