class_name Parte extends Node
## Uma parte do jogo que vive no próprio arquivo, em scripts/partes. O jogo encontra sozinho: basta criar o arquivo.
## Serve para uma aba do painel, itens nos menus, uma tecla ou o lado visual de um sistema do servidor.
var aba := ""                 # nome da aba no painel do personagem; vazio se não tiver
var ordem := 100              # quem vem primeiro nas abas e nos menus
var aba_obra := ""            # nome da aba na reforma; vazio se não tiver
var sistema := ""             # apelido do sistema do servidor que esta parte mostra
var jogo: Node; var ui: Interface
var cat: Dictionary: get = _cat
var eu: Dictionary: get = _dados_eu
var gente: Dictionary: get = _gente
var carros: Dictionary: get = _carros
var lotes: Dictionary: get = _lotes
var voce: int: get = _voce
func _cat() -> Dictionary: return ui.cat
func _dados_eu() -> Dictionary: return ui.eu
func _gente() -> Dictionary: return ui.gente
func _carros() -> Dictionary: return ui.carros
func _lotes() -> Dictionary: return ui.lotes
func _voce() -> int: return ui.voce

# ---------- aba ----------
## O painel só é refeito quando este valor muda.
func chave() -> Variant: return [eu.planos, eu.trab, eu.tanques, eu.rel, eu.casa, eu.fila.size(), eu.sis.get(sistema), gente.size()]
func painel(_p: VBoxContainer) -> void: pass

# ---------- menus: acrescente itens como {"nome", "nota", "nao", "faz"} ----------
func no_objeto(_o: Dictionary, _itens: Array) -> void: pass
func na_pessoa(_g: Dictionary, _itens: Array) -> void: pass
func no_carro(_c: Dictionary, _itens: Array) -> void: pass
## Clicou no chão, em x e z.
func no_chao(_x: float, _z: float, _itens: Array) -> void: pass
## Tela inicial, antes de entrar em uma cidade.
func no_inicio(_v: VBoxContainer) -> void: pass
func no_menu(_botoes: Container) -> void: pass

# ---------- reforma ----------
## Põe os itens da aba com item.call(nome, preço, ligado, desenho, ferramenta) e devolve a dica.
## A ferramenta é um dicionário com "f" e "dono": self. Se tiver "agora", só chama essa função.
func obra_itens(_item: Callable) -> String: return ""
## Marcas da ferramenta no chão, para cada quadro. Pode mudar a cor em m.
func obra_marcas(_m: StandardMaterial3D) -> Array: return []
## Soltou o botão do mouse. O começo do arrasto está em jogo.obra.ini e o fim em jogo.obra.g.
func obra_soltar() -> void: pass
func obra_fechou() -> void: pass

# ---------- cidade ----------
## Entrou na cidade. dados é o que publico() do sistema devolveu, ou null.
func entrou(_dados: Variant) -> void: pass
func saiu() -> void: pass
## O sistema mandou uma mensagem com contar().
func recebeu(_dados: Variant) -> void: pass
## O painel do personagem mudou; o que painel() do sistema devolveu está em eu.sis[sistema].
func eu_mudou() -> void: pass
## Devolva true se usou a tecla.
func tecla(_ev: InputEventKey) -> bool: return false

func enviar(d: Dictionary) -> void: jogo.rede.enviar(d)
func par(p: VBoxContainer, a: String, b: String, ok := false) -> void: var h = ui.hor(); p.add_child(h); h.add_child(ui.rot(a, 15, Tela.JADE if ok else Tela.TINTA)); h.add_child(ui.mola()); h.add_child(ui.rot(b, 13, Tela.SUAVE))

static func todas() -> Array[Parte]:
	var r: Array[Parte] = []
	for f in ResourceLoader.list_directory("res://scripts/partes"):
		if f.ends_with(".gd"): var p: Parte = (load("res://scripts/partes/" + f) as GDScript).new(); p.name = f.get_basename(); r.append(p)
	r.sort_custom(func(a, b): return a.ordem < b.ordem if a.ordem != b.ordem else str(a.name) < str(b.name)); return r
