extends Parte
## O que aparece quando a conexão cai e volta, e a troca de computador por um código curto.
var cortina: Control; var esperando := false; var erro_codigo: Label
func _init() -> void: sistema = "mudanca"; ordem = 90

# ---------- queda ----------
func caiu() -> void:
	if cortina: return
	var f := ColorRect.new(); f.color = Color(0.08, 0.13, 0.11, 0.45); f.set_anchors_preset(Control.PRESET_FULL_RECT); ui.raiz.add_child(f); cortina = f
	var c = ui.cartao(20, 22); f.add_child(c); ui.prender(c, Control.PRESET_CENTER); var v = ui.vert(10); c.add_child(v); v.add_child(ui.rot("A conexão caiu", 24, Tela.TINTA, true)); v.add_child(ui.corrido("Estou tentando voltar para a cidade. Seu personagem continua guardado lá.", 400, 16))
	var h = ui.hor(); h.alignment = BoxContainer.ALIGNMENT_END; v.add_child(h); h.add_child(ui.ficha("Sair da cidade", false, func(): ui.quer.emit("voltar", null), "", 15))
	f.modulate.a = 0; var w = f.create_tween(); w.tween_interval(0.7); w.tween_property(f, "modulate:a", 1.0, 0.25)      # uma queda rápida nem chega a aparecer

func voltou() -> void: if cortina: cortina.queue_free(); cortina = null
func saiu() -> void: esperando = false

# ---------- neste computador: gerar o código ----------
func no_menu(f: Container) -> void: f.add_child(ui.ficha("Usar em outro computador", false, func(): ui.fechar_janela(); esperando = true; enviar({"t": "codigo", "token": jogo.ficha})))

func eu_mudou() -> void:
	var d: Variant = eu.sis.get(sistema); if not esperando or d == null: return
	esperando = false; var v = ui.janela("Usar em outro computador", 520); var onde := "No outro computador, entre nesta mesma cidade pelo endereço %s." % jogo.lugar
	if jogo.lugar == "local": onde = "No outro computador, entre nesta cidade pelo endereço que apareceu na conversa quando você a abriu." if jogo.aberta_para_amigos else "Esta cidade está aberta só neste computador. Saia, escolha \"Jogar e receber amigos\" e gere outro código."
	v.add_child(ui.corrido(onde + " Na tela de criar personagem, escolha \"Já moro nesta cidade\" e digite:", 520, 16)); var h = ui.hor(14); v.add_child(h); h.add_child(ui.rot(d.codigo, 40, Tela.BARRO, true)); var b = ui.ficha("Copiar", false, func(): DisplayServer.clipboard_set(d.codigo)); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(b)
	v.add_child(ui.corrido("O código vale uma vez, por 10 minutos. Não mostre para outras pessoas: quem digitar passa a usar o seu personagem. Depois, os dois computadores podem entrar com ele, um de cada vez.", 520, 14))

# ---------- no outro computador: usar o código ----------
func criacao() -> void: ui.tela_cria.get_child(0).add_child(ui.ficha("Já moro nesta cidade", false, pedir_codigo, "Traz o seu personagem de outro computador"))

func pedir_codigo() -> void:
	var v = ui.janela("Trazer meu personagem", 480); v.add_child(ui.corrido("No computador em que você já joga, entre nesta cidade, abra o Menu e escolha \"Usar em outro computador\". Digite aqui o código que aparecer.", 480, 16)); var h = ui.hor(); v.add_child(h); var e = ui.campo("Código, como 7KQM-2XRB", 20); e.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(e); erro_codigo = ui.corrido("", 480, 15, Tela.BARRO); v.add_child(erro_codigo)
	var ir = func(): if e.text.strip_edges(): erro_codigo.text = ""; enviar({"t": "entrar", "codigo": e.text})
	h.add_child(ui.ficha("Entrar", true, ir, "", 16)); e.text_submitted.connect(func(_t): ir.call()); e.grab_focus()

## Mostra o erro na janela do código. Devolve false se ela não está aberta.
func erro(t: String) -> bool:
	if not is_instance_valid(erro_codigo) or erro_codigo.is_queued_for_deletion() or not ui.modal: return false
	erro_codigo.text = t; return true
