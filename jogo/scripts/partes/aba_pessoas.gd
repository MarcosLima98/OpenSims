extends Parte
## Quem está na cidade, e o menu ao clicar em alguém.
func _init() -> void: aba = "Pessoas"; ordem = 20

func _laco(r: float) -> String: return "rixa" if r < -20 else "conhecidos" if r < 15 else "colegas" if r < 40 else "amigos" if r < 70 else "grandes amigos"
func painel(p: VBoxContainer) -> void:
	var l = gente.values().filter(func(m): return m.id != voce); l.sort_custom(func(a, b): return eu.rel.get(str(a.id), 0) > eu.rel.get(str(b.id), 0)); p.add_child(ui.rot("Quem está na cidade", 17, Tela.TINTA, true))
	for m in l: var r: float = eu.rel.get(str(m.id), 0); par(p, m.nome + ("" if m.npc else "  (jogador)" if not m.dono else "  (sua família)" if m.dono == voce or m.dono == gente[voce].dono else "  (família)"), "%s, %d" % [_laco(r), r])

func _da_casa(g: Dictionary) -> bool: var m: Dictionary = gente[voce]; return (g.dono if g.dono else g.id) == (m.dono if m.dono else m.id)

func na_pessoa(g: Dictionary, l: Array) -> void:
	if g.id == voce: l.append_array([{"nome": "Seguir com a câmera", "faz": func(): jogo.seguir = true}, {"nome": "Mudar aparência", "faz": func(): jogo._trocar_aparencia()}]); return
	var r: float = eu.rel.get(str(g.id), 0)
	for k in cat.sociais:
		var c: Dictionary = cat.sociais[k]; if (c.get("so_jogador", false) and (g.npc or g.casa == eu.casa or eu.casa == null)) or r > c.get("max", 100): continue
		var fases: Array = c.get("so_fase", []); if fases and (not g.fase in fases or not _da_casa(g)): continue
		if not fases and "bebe" in [g.fase, gente[voce].fase] and not k in ["conversar", "abracar", "piada", "elogiar", "dancar_junto"]: continue
		if c.has("romance"):
			var falta: Variant = jogo.parte("lacos").romance(g, c); if falta == null: continue
			if falta: l.append({"nome": c.nome, "nao": falta, "faz": Callable()}); continue
		l.append({"nome": c.nome, "nao": "amizade %d" % c.min if r < c.min else jogo._falta(c), "nota": "custa %d" % c.custo if c.has("custo") and c.has("romance") else "", "faz": func(): jogo.rede.enviar({"t": "acao", "tipo": "social", "acao": k, "alvo": g.id})})
