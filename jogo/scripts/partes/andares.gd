extends Parte
## Escolhe o andar que aparece: segue a pessoa, ou Page Up e Page Down.
const NOMES := {-1: "Porão", 0: "Térreo", 1: "1º andar", 2: "2º andar"}
var caixa: PanelContainer; var nome: Label; var antes := 0
func _init() -> void: ordem = 6

func _montar() -> void:
	caixa = ui.cartao(8); ui.hud.add_child(caixa); ui.prender(caixa, Control.PRESET_CENTER_RIGHT, -20, 0); var v := ui.vert(6); caixa.add_child(v)
	v.add_child(ui.ficha("Subir", false, func(): mudar(1))); nome = ui.rot("", 15, Tela.JADE, true); nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(nome); v.add_child(ui.ficha("Descer", false, func(): mudar(-1)))

func _lote() -> Lote: return jogo.cidade.lotes.get(int(eu.casa)) if jogo.obra.ativa else jogo.cidade.lote_em(jogo.foco.x, jogo.foco.z)
## Na reforma, todos os andares possíveis; fora dela, só os que a casa tem.
func _tem(a: int) -> bool:
	var l := _lote(); if l == null or not NOMES.has(a): return a == 0
	return a == 0 or jogo.obra.ativa or l.andares.has(a) and not l.andares[a].dados.pisos.is_empty()

func mudar(d: int) -> void:
	if not _tem(jogo.andar_visto + d): return
	jogo.andar_visto += d; jogo.seguir = false; jogo.por_fora = false

func tecla(ev: InputEventKey) -> bool:
	if ev.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]: mudar(1 if ev.keycode == KEY_PAGEUP else -1); return true
	return false

func _process(dt: float) -> void:
	if not jogo.na_cidade or not jogo.cidade: return
	if caixa == null: _montar()
	if jogo.seguir and not jogo.obra.ativa and gente.has(voce): jogo.andar_visto = gente[voce].no.andar
	elif not _tem(jogo.andar_visto): jogo.andar_visto = 0
	if not jogo.seguir and not jogo.reapresentar and antes != jogo.andar_visto: jogo.foco.y += (jogo.andar_visto - antes) * Lote.PE
	if antes != jogo.andar_visto:
		antes = jogo.andar_visto
		if jogo.obra.ativa: jogo.obra.ferramenta({})
	caixa.visible = _tem(1) or _tem(-1); nome.text = NOMES[jogo.andar_visto]
func saiu() -> void: jogo.andar_visto = 0; antes = 0
