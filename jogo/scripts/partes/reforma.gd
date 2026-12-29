extends Parte
## Desfazer e refazer na reforma, pelos botões ou com Ctrl+Z e Ctrl+Y.
var bts := {}
func _init() -> void: sistema = "reforma"

func botoes(onde: Container) -> void:
	for q in [["desfazer", "Desfazer", "Ctrl+Z"], ["refazer", "Refazer", "Ctrl+Y"]]: var b: Button = ui.ficha(q[1], false, pedir.bind(q[0])); b.tooltip_text = q[2]; b.add_theme_color_override("font_disabled_color", Color("b9b09a")); onde.add_child(b); bts[q[0]] = b
	eu_mudou()

func pode(q: String) -> bool: return eu.get("sis", {}).get(sistema, {}).get(q, 0) > 0
func eu_mudou() -> void: for q in bts: if is_instance_valid(bts[q]): bts[q].disabled = not pode(q)
func pedir(q: String) -> void:
	if pode(q): enviar({"t": q}); jogo.som("por")
	else: jogo.som("nao")

func tecla(ev: InputEventKey) -> bool:
	if not jogo.obra.ativa or not ev.is_command_or_control_pressed() or not ev.keycode in [KEY_Z, KEY_Y]: return false
	pedir("refazer" if ev.keycode == KEY_Y or ev.shift_pressed else "desfazer"); return true
