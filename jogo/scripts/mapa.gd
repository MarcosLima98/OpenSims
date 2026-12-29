class_name Mapa extends Control
## O mapa da cidade: mostra os lugares e leva o personagem até eles.
var ui: Interface; var perto = -1
const CORES := {"praca": "d8a23f", "cooperativa": "7fa08f", "garagem": "c97a55", "teatro": "b86a80", "radio": "6d86a5", "clinica": "8fb7b5", "biblioteca": "b98f5c", "mercado": "d9925f", "parque": "86a860"}
func _process(_d: float) -> void: queue_redraw()
func _draw() -> void:
	var M: Dictionary = ui.cat.mapa; var k: float = size.x / M.larg; draw_style_box(ui._raio(Color("b9c79a"), 14), Rect2(Vector2.ZERO, size))
	for l in [[3.0, Color("e2d6bc")], [2.0, Color("7f7b76")]]:
		for v in M.avenidas: draw_rect(Rect2((v - l[0]) * k, M.ruas[0] * k, l[0] * 2 * k, (M.ruas[-1] - M.ruas[0]) * k), l[1])
		for r in M.ruas: draw_rect(Rect2(0, (r - l[0]) * k, size.x, l[0] * 2 * k), l[1])
	for r in M.ruas: draw_string(ui.forte, Vector2(size.x * 0.36, r * k + 5), M.nomes.get(str(int(r)), ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f7efdd"))
	for l in ui.lotes.values():
		var meu: bool = l.id == ui.eu.casa; var c = Color("b9553a") if meu else Color(CORES.get(l.lugar, "d8a23f")) if l.lugar else Color("cfd8b4") if l.vago else Color("f3e8d0"); var q = Rect2((l.x + 0.4) * k, (l.z + 0.4) * k, 13.2 * k, 15.2 * k)
		var s = ui._raio(c, 8); if perto == int(l.id): s.set_border_width_all(3); s.border_color = Color("22443c")
		draw_style_box(s, q); var ls = [""]
		for p in str(l.nome).split(" "):
			if ls[-1].length() + p.length() > 10 and ls[-1]: ls.append(p)
			else: ls[-1] = (ls[-1] + " " + p).strip_edges()
		for i in ls.size(): draw_string(ui.forte if meu or l.lugar else ui.fonte, q.position + Vector2(0, q.size.y / 2 + 5 + (i - (ls.size() - 1) / 2.0) * 16), ls[i], HORIZONTAL_ALIGNMENT_CENTER, q.size.x, 12, Color("fbf5e8") if meu else Color("22443c"))
	for c in ui.carros.values(): draw_set_transform(Vector2(c.x, c.z) * k, -c.rot); draw_style_box(ui._raio(Color(ui.cat.pinturas[int(c.cor)]), 3), Rect2(-5, -10, 10, 20)); draw_set_transform(Vector2.ZERO)
	for m in ui.gente.values(): var e: bool = m.id == ui.voce; var p = Vector2(m.no.position.x, m.no.position.z) * k; draw_circle(p, 9 if e else 6, Color("fbf5e8"), true, -1, true); draw_circle(p, 6.5 if e else 4, Color("b9553a") if e else Color("22443c") if m.npc else Color("4a6a9a"), true, -1, true)
func _gui_input(ev: InputEvent) -> void:
	if not ev is InputEventMouse: return
	var q: Vector2 = ev.position / size.x * ui.cat.mapa.larg; perto = -1; for l in ui.lotes.values(): if Rect2(l.x, l.z, 14, 16).has_point(q): perto = int(l.id)
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and perto >= 0: var l: Dictionary = ui.lotes[perto]; ui.fechar_janela(); ui.quer.emit("ir_lote", l)
