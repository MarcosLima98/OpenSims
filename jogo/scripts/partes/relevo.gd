extends Parte
## Aba da reforma para subir, descer e aplainar o terreno do quintal, arrastando sobre os quadrados.
const MODOS := {"subir": "Subir", "descer": "Descer", "aplainar": "Aplainar"}
func _init() -> void: aba_obra = "Terreno"; ordem = 15

func obra_itens(item: Callable) -> String:
	for k in MODOS: item.call(MODOS[k], null, jogo.obra.f.get("f") == k, Desenho.new(k), {"f": k, "dono": self})
	if jogo.andar_visto != 0: return "Volte para o térreo para mexer no terreno."
	return {"subir": "Clique ou arraste no quintal para subir um degrau. Repita para subir mais.", "descer": "Clique ou arraste no quintal para descer um degrau. Repita para descer mais.",
		"aplainar": "Arraste: tudo fica na altura do ponto onde você começou. Comece na calçada para voltar ao normal."}.get(jogo.obra.f.get("f", ""), "Faça morros e baixadas no quintal. A casa e os móveis continuam em chão plano.")

func _lote() -> Lote: return jogo.cidade.lotes[int(eu.casa)]
func obra_marcas(_m: StandardMaterial3D) -> Array:
	if jogo.andar_visto != 0: return []
	var l := _lote()
	return jogo.obra._quadrados().map(func(q): var c := Vector2(q[0] + 0.5, q[1] + 0.5); return Transform3D(Basis(Quaternion(Vector3.UP, l.inclinacao(c.x, c.y))) * Basis.IDENTITY.scaled(Vector3(0.94, 0.03, 0.94)), Vector3(c.x, l.altura(c.x, c.y) + 0.09, c.y)))

func obra_soltar() -> void:
	if jogo.andar_visto != 0: jogo.som("nao"); return
	var qs: Array = jogo.obra._quadrados(); if not qs: return
	var p: Vector2 = jogo.obra.ini.round() if jogo.obra.ini != Vector2.INF else jogo.obra.g.round()
	enviar({"t": "construir", "op": "relevo", "modo": jogo.obra.f.f, "lista": qs, "altura": int(_lote().relevo.get(Vector2i(p), 0))}); jogo.som("por")

class Desenho extends Control:
	var q: String
	func _init(k: String) -> void: q = k; custom_minimum_size = Vector2(66, 60)
	func _draw() -> void:
		var h: float = {"subir": -22.0, "descer": 14.0, "aplainar": 0.0}[q]; var p := PackedVector2Array([Vector2(5, 54)])
		for i in 15: var t := i / 14.0; p.append(Vector2(5 + 56 * t, 34 + h * pow(sin(PI * t), 2)))
		p.append(Vector2(61, 54)); draw_colored_polygon(p, Color("7f9a4c")); draw_polyline(p.slice(1, 16), Color("4f6a2c"), 3.0, true)
		if q == "aplainar": return
		var c := Vector2(33, 6 if q == "subir" else 18); var s := -1.0 if q == "subir" else 1.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, 6 * s), c + Vector2(-7, -3 * s), c + Vector2(7, -3 * s)]), Color("b9553a"))
