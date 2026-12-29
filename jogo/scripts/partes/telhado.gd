extends Parte
## Aba da reforma para escolher o tipo, a altura e a cor do telhado. É de graça.
func _init() -> void: aba_obra = "Telhado"; ordem = 10

## Na aba do telhado a casa aparece inteira, por fora.
var olhando := false
func _process(_dt: float) -> void:
	if olhando and not (jogo.obra.ativa and jogo.obra.aba == str(name)): olhando = false
	if jogo.cidade: jogo.cidade.ver_telhado = olhando

func _tem() -> Array: return jogo.obra.lote().telhado
func _por(i: int, v: Variant) -> void: var t := _tem().duplicate(); t[i] = v; enviar({"t": "construir", "op": "telhado", "telhado": t}); jogo.som("por"); jogo.obra.lote().telhado = t; jogo.obra.pintar()

func obra_itens(item: Callable) -> String:
	var T: Dictionary = jogo.cat.telhados; var t := _tem(); olhando = true
	for k in T.tipos: item.call(T.tipos[k], null, t[0] == k, Desenho.new(k, T.alturas[int(t[2])].inc, Color(T.cores[int(t[1])].cor)), {"f": "telhado", "agora": _por.bind(0, k)})
	if t[0] != "laje":
		for i in T.alturas.size(): item.call(T.alturas[i].nome, null, int(t[2]) == i, Desenho.new(t[0], T.alturas[i].inc, Color("8a7a66")), {"f": "telhado", "agora": _por.bind(2, i)})
		for i in T.cores.size(): item.call(T.cores[i].nome, null, int(t[1]) == i, Desenho.new("", 0, Color(T.cores[i].cor)), {"f": "telhado", "agora": _por.bind(1, i)})
	return "Escolha o tipo, a altura e a cor do telhado. É de graça."

class Desenho extends Control:
	var tipo: String; var inc: float; var cor: Color
	func _init(t: String, i: float, c: Color) -> void: tipo = t; inc = i; cor = c; custom_minimum_size = Vector2(66, 60)
	func _draw() -> void:
		if tipo == "": draw_style_box(_caixa(cor), Rect2(7, 4, 52, 52)); return
		var h := 10.0 + inc * 26.0; var y := 38.0; draw_rect(Rect2(12, y, 42, 18), Color("efe0c4"))
		if tipo == "laje": draw_rect(Rect2(8, y - 6, 50, 7), Color("cfc6b4"))
		elif tipo == "lado": draw_colored_polygon(PackedVector2Array([Vector2(6, y), Vector2(33, y - h), Vector2(60, y)]), cor)
		elif tipo == "duas": draw_colored_polygon(PackedVector2Array([Vector2(6, y), Vector2(6, y - h), Vector2(60, y - h), Vector2(60, y)]), cor)
		else: draw_colored_polygon(PackedVector2Array([Vector2(6, y), Vector2(22, y - h), Vector2(44, y - h), Vector2(60, y)]), cor)
	func _caixa(c: Color) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(10); return s
