class_name Criacao
## A tela de criar o personagem e de mudar a aparência. Para outros usos, novo traz "titulo", "botao", "t" (o pedido), "fases" (as idades possíveis), "parentes" (idade -> o que pode ser de quem está em "de") e "cancelar".
const NOMES := {"bebe": "Bebê", "crianca": "Criança", "adolescente": "Adolescente", "jovem": "Jovem", "adulto": "Adulto", "idoso": "Idoso"}
const PARENTES := {"nenhum": "Sem parentesco", "filho": "Filho ou filha", "irmao": "Irmão ou irmã", "pai": "Pai ou mãe", "par": "Marido ou esposa"}

static func montar(ui: Interface, ap: Dictionary, nome_fixo := "", novo := {}) -> void:
	if ui.tela_ini: ui.tela_ini.queue_free(); ui.tela_ini = null
	if ui.tela_cria: ui.tela_cria.queue_free()
	ui.hud.visible = false; ui.tela_cria = ui.cartao(20, 24); ui.raiz.add_child(ui.tela_cria); ui.tela_cria.position = Vector2(24, 24); var v = ui.vert(9); v.custom_minimum_size.x = 430; ui.tela_cria.add_child(v); var tracos = []; var opcoes = ui.vert(8); var en = ui.campo("Nome", 24)
	v.add_child(ui.rot(novo.get("titulo", "Quem vai morar aqui?") if not nome_fixo else "A aparência de " + nome_fixo, 26, Interface.BARRO, true)); if not nome_fixo: v.add_child(en)
	v.add_child(opcoes); var desenha = func(eu_: Callable):
		for c in opcoes.get_children(): c.queue_free()
		var linha = func(t: String, ch: String, vs: Array, cor: bool):
			var h = ui.hor(8); opcoes.add_child(h); var r = ui.rot(t, 14, Interface.TINTA, true); r.custom_minimum_size.x = 78; h.add_child(r); var fl = ui.flui(5); fl.custom_minimum_size.x = 340; h.add_child(fl)
			for i in vs.size():
				var val: Variant = "#" + vs[i] if cor else i
				var muda = func(): ap[ch] = val; ui.quer.emit("previa", ap); eu_.call(eu_)
				fl.add_child(ui.bolinha(Color(vs[i]), ap.get(ch) == val, muda) if cor else ui.ficha(vs[i], int(ap.get(ch, 0)) == i, muda, "", 13))
		if not nome_fixo:
			var h = ui.hor(8); opcoes.add_child(h); var r = ui.rot("Idade", 14, Interface.TINTA, true); r.custom_minimum_size.x = 78; h.add_child(r); var fl = ui.flui(5); fl.custom_minimum_size.x = 340; h.add_child(fl)
			for k in novo.get("fases", ["jovem", "adulto", "idoso"]): fl.add_child(ui.ficha(NOMES[k], ap.get("fase", "jovem") == k, func(): ap.fase = k; ui.quer.emit("previa", ap); eu_.call(eu_), "", 13))
		if novo.has("parentes"):
			var ps: Array = novo.parentes.call(ap.get("fase", "jovem")); if not ap.get("parente", "nenhum") in ps: ap.erase("parente")
			var h = ui.hor(8); opcoes.add_child(h); var r = ui.corrido("É de " + novo.de, 78, 14, Interface.TINTA); r.add_theme_font_override("font", ui.forte); h.add_child(r); var fl = ui.flui(5); fl.custom_minimum_size.x = 340; h.add_child(fl)
			for k in ps: fl.add_child(ui.ficha(PARENTES[k], ap.get("parente", "nenhum") == k, func(): ap.parente = k; eu_.call(eu_), "", 13))
		linha.call("Corpo", "base", ["Feminino", "Masculino"], false);
		if ap.get("fase", "jovem") in ["jovem", "adulto"]: linha.call("Porte", "corpo", Morador.CORPOS, false)
		var hr = ui.hor(8); opcoes.add_child(hr); var rr = ui.rot("Rosto", 14, Interface.TINTA, true); rr.custom_minimum_size.x = 78; hr.add_child(rr); hr.add_child(ui.ficha("Outro rosto", false, func(): ap["rosto"] = randi() % 10000; ap.erase("genes"); ui.quer.emit("previa", ap), "Sorteia nariz, boca, queixo e olhos", 13))
		linha.call("Pele", "pele", Interface.PELES, true); linha.call("Cabelo", "cabelo", Morador.CABELOS, false); linha.call("Cor", "corcabelo", Interface.CABS, true); linha.call("Acessório", "acess", Morador.ACESSORIOS, false); linha.call("Roupa", "roupa", Morador.ROUPAS, false); linha.call("Em cima", "corroupa", Interface.PANOS, true); linha.call("Embaixo", "corbaixo", Interface.PANOS, true)
	desenha.call(desenha); var err = ui.corrido("", 430, 14, Interface.BARRO); err.name = "erro"
	if not nome_fixo:
		v.add_child(ui.rot("Jeito de ser (escolha dois)", 14, Interface.TINTA, true)); var ft = ui.flui(5); ft.custom_minimum_size.x = 430; v.add_child(ft); var dt = func(eu_: Callable):
			for c in ft.get_children(): c.queue_free()
			for k in ui.cat.tracos: ft.add_child(ui.ficha(ui.cat.tracos[k].nome, k in tracos, func(): _traco(tracos, k); eu_.call(eu_), ui.cat.tracos[k].desc, 13))
		dt.call(dt)
	v.add_child(err); var h = ui.hor(); v.add_child(h); h.add_child(ui.ficha("Sortear", false, func(): ap.erase("genes"); ap.merge(Interface.sortear(int(ap.get("base", 0))), true); ui.quer.emit("previa", ap); desenha.call(desenha), "", 15)); h.add_child(ui.mola())
	if novo.has("cancelar"): h.add_child(ui.ficha("Cancelar", false, novo.cancelar, "", 15))
	h.add_child(ui.forte_botao(novo.get("botao", "Mudar para a cidade") if not nome_fixo else "Pronto", func():
		if nome_fixo: ui.quer.emit("aparencia", ap)
		elif en.text.strip_edges().length() < 2: err.text = "Escolha um nome com pelo menos 2 letras."
		elif tracos.size() != 2: err.text = "Escolha dois jeitos de ser."
		else: ui.quer.emit("enviar", {"t": novo.get("t", "criar"), "nome": en.text, "fase": ap.get("fase", "jovem"), "parente": ap.get("parente", "nenhum"), "ap": ap, "tracos": tracos})))

static func _traco(t: Array, k: String) -> void:
	if k in t: t.erase(k)
	else: t.append(k)
	if t.size() > 2: t.pop_front()
