class_name Tela extends CanvasLayer
## Interface: papel creme, verde-jade e folhas que se enchem conforme as necessidades.
const PAPEL := Color("fbf5e8"); const TINTA := Color("22443c"); const SUAVE := Color("7a8478"); const BARRO := Color("b9553a"); const JADE := Color("3f7467"); const MOSTARDA := Color("d8a23f")
const NEC := {"fome": "Fome", "energia": "Energia", "higiene": "Higiene", "lazer": "Lazer", "companhia": "Companhia"}
signal escolheu(acao: Dictionary)
signal cancelou(i: int)
var fonte := SystemFont.new(); var forte := SystemFont.new(); var folhas := {}; var nome := Label.new(); var humor := Label.new(); var hora := Label.new(); var dia := Label.new(); var dinheiro := Label.new(); var arco: Control; var minuto := 600.0
var menu: PanelContainer; var fila := HBoxContainer.new(); var dica := Label.new(); var raiz := Control.new()

class Folha extends Control:
	var valor := 0.8; var mostra := 0.8; var rotulo := ""; var fonte: Font
	func _init() -> void: custom_minimum_size = Vector2(66, 72); mouse_filter = Control.MOUSE_FILTER_PASS
	func _process(dt: float) -> void: mostra = lerpf(mostra, valor, 1.0 - exp(-dt * 4.0)); queue_redraw()
	func _contorno(k: float) -> PackedVector2Array:
		var p := PackedVector2Array(); var c := Vector2(33, 27)
		for i in 33: var t := i / 32.0; p.append(c + (Vector2(lerpf(-25, 25, t), -sin(PI * pow(t, 0.8)) * 15.0) * k).rotated(-0.62))
		for i in range(1, 32): var t := 1.0 - i / 32.0; p.append(c + (Vector2(lerpf(-25, 25, t), sin(PI * pow(t, 0.8)) * 15.0) * k).rotated(-0.62))
		return p
	func _draw() -> void:
		var cor := JADE if mostra > 0.45 else MOSTARDA if mostra > 0.22 else BARRO; draw_colored_polygon(_contorno(1.0), Color("e6dcc4"))
		var y := lerpf(48.0, 5.0, clampf(mostra, 0.0, 1.0)); var corte := PackedVector2Array([Vector2(-5, y), Vector2(72, y - 1.5), Vector2(72, 60), Vector2(-5, 60)])
		for p in Geometry2D.intersect_polygons(_contorno(1.0), corte): if p.size() > 2: draw_colored_polygon(p, cor)
		var n := Vector2(cos(-0.62), sin(-0.62)); draw_line(Vector2(33, 27) - n * 24, Vector2(33, 27) + n * 18, Color(1, 1, 1, 0.45), 1.5, true)
		for s in [-6.0, 3.0]:
			for l in [-1, 1]: draw_line(Vector2(33, 27) + n * s, Vector2(33, 27) + n * (s + 8) + n.orthogonal() * l * 7.5, Color(1, 1, 1, 0.3), 1.2, true)
		draw_string(fonte, Vector2(0, 66), rotulo, HORIZONTAL_ALIGNMENT_CENTER, 66, 12, TINTA)

class Arco extends Control:
	var tela: Tela
	func _init() -> void: custom_minimum_size = Vector2(74, 42)
	func _process(_d: float) -> void: queue_redraw()
	func _draw() -> void:
		var h: float = fposmod(tela.minuto / 60.0, 24.0); var de_dia := h >= 6.0 and h < 18.0; var t := fposmod(h - (6.0 if de_dia else 18.0), 24.0) / 12.0; var c := Vector2(37, 37)
		draw_arc(c, 28, PI, TAU, 40, Color("e0d3b6"), 5.0, true); draw_arc(c, 28, PI, PI + PI * t, 40, MOSTARDA if de_dia else Color("5d7391"), 5.0, true)
		var p := c + Vector2(-cos(PI * t), -sin(PI * t)) * 28; draw_circle(p, 9, PAPEL, true, -1, true); draw_circle(p, 7, MOSTARDA if de_dia else Color("5d7391"), true, -1, true)

func caixa(r := 16, cor := PAPEL, borda := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = cor; s.set_corner_radius_all(r); s.corner_detail = 10; s.content_margin_left = borda + 4; s.content_margin_right = borda + 4; s.content_margin_top = borda; s.content_margin_bottom = borda; s.shadow_color = Color(0.1, 0.16, 0.13, 0.22); s.shadow_size = 12; s.shadow_offset = Vector2(0, 4); return s

func texto(l: Label, tam: int, cor := TINTA, negrito := false) -> Label: l.add_theme_font_size_override("font_size", tam); l.add_theme_color_override("font_color", cor); l.add_theme_font_override("font", forte if negrito else fonte); return l

func _ready() -> void:
	fonte.font_names = PackedStringArray(["Nunito", "Ubuntu", "Cantarell", "Noto Sans"]); forte.font_names = fonte.font_names; forte.font_weight = 700; fonte.font_weight = 500
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT); raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(raiz); montar()

func montar() -> void: pass

# ---------- peças de montar painéis ----------
func rot(t: String, tam := 15, cor := TINTA, negrito := false) -> Label: var l := texto(Label.new(), tam, cor, negrito); l.text = t; return l
func corrido(t: String, larg: float, tam := 14, cor := SUAVE) -> Label: var l := rot(t, tam, cor); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = larg; return l
func vert(sep := 6) -> VBoxContainer: var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep); return v
func hor(sep := 8) -> HBoxContainer: var h := HBoxContainer.new(); h.add_theme_constant_override("separation", sep); return h
func flui(sep := 6) -> HFlowContainer: var h := HFlowContainer.new(); h.add_theme_constant_override("h_separation", sep); h.add_theme_constant_override("v_separation", sep); return h
func cartao(borda := 14, r := 20) -> PanelContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", caixa(r, PAPEL, borda)); return p
func mola() -> Control: var c := Control.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return c
func risco() -> ColorRect: var r := ColorRect.new(); r.color = Color("e6dcc4"); r.custom_minimum_size.y = 1; return r
func prender(c: Control, canto: Control.LayoutPreset, x := 0.0, y := 0.0) -> void:
	c.set_anchors_preset(canto); c.offset_left = x; c.offset_right = x; c.offset_top = y; c.offset_bottom = y
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if canto in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_RIGHT] else Control.GROW_DIRECTION_BOTH if canto in [Control.PRESET_CENTER_TOP, Control.PRESET_CENTER_BOTTOM, Control.PRESET_CENTER] else Control.GROW_DIRECTION_END
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if canto in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_BOTTOM] else Control.GROW_DIRECTION_BOTH if canto in [Control.PRESET_CENTER, Control.PRESET_CENTER_LEFT, Control.PRESET_CENTER_RIGHT] else Control.GROW_DIRECTION_END

func ficha(t: String, liga: bool, faz: Callable, dica_ := "", tam := 14) -> Button:
	var b := Button.new(); b.text = t; b.tooltip_text = dica_; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_override("font", forte); b.add_theme_font_size_override("font_size", tam); b.pressed.connect(faz)
	for e in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new(); s.bg_color = JADE if liga else Color("ece1c8") if e != "hover" else Color("e0d2b2"); if e == "disabled": s.bg_color = Color("f1ead9")
		s.set_corner_radius_all(10); s.corner_detail = 8; s.content_margin_left = 11; s.content_margin_right = 11; s.content_margin_top = 5; s.content_margin_bottom = 6; b.add_theme_stylebox_override(e, s)
	for e in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(e, PAPEL if liga else TINTA)
	b.add_theme_color_override("font_disabled_color", Color("b9b09a")); return b

func forte_botao(t: String, faz: Callable) -> Button:
	var b := ficha(t, true, faz, "", 16)
	for e in ["normal", "hover", "pressed"]: var s: StyleBoxFlat = b.get_theme_stylebox(e).duplicate(); s.bg_color = BARRO if e != "hover" else BARRO.lightened(0.1); s.content_margin_top = 9; s.content_margin_bottom = 10; b.add_theme_stylebox_override(e, s)
	return b

func bolinha(cor: Color, liga: bool, faz: Callable, tam := 28) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(tam, tam); b.focus_mode = Control.FOCUS_NONE; b.pressed.connect(faz)
	for e in ["normal", "hover", "pressed"]: var s := StyleBoxFlat.new(); s.bg_color = cor; s.set_corner_radius_all(tam); s.corner_detail = 12; s.set_border_width_all(3 if liga else 0); s.border_color = TINTA; b.add_theme_stylebox_override(e, s)
	return b

func barra(v: float, cor: Color = Color.TRANSPARENT, larg := 120.0) -> ProgressBar:
	var b := ProgressBar.new(); b.show_percentage = false; b.max_value = 100; b.value = v; b.custom_minimum_size = Vector2(larg, 9); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var f := StyleBoxFlat.new(); f.bg_color = Color("e6dcc4"); f.set_corner_radius_all(5); var c := f.duplicate(); c.bg_color = cor if cor.a > 0 else JADE if v > 45 else MOSTARDA if v > 22 else BARRO; b.add_theme_stylebox_override("background", f); b.add_theme_stylebox_override("fill", c); return b

func campo(dica_: String, maximo := 80) -> LineEdit:
	var l := LineEdit.new(); l.placeholder_text = dica_; l.max_length = maximo; l.add_theme_font_override("font", fonte); l.add_theme_font_size_override("font_size", 16); l.add_theme_color_override("font_color", TINTA); l.add_theme_color_override("font_placeholder_color", Color("b0a78f")); l.add_theme_color_override("caret_color", TINTA); l.context_menu_enabled = false
	for e in ["normal", "focus"]: var s := StyleBoxFlat.new(); s.bg_color = Color("fffdf7"); s.set_corner_radius_all(10); s.set_border_width_all(2); s.border_color = Color("e0d3b6") if e == "normal" else MOSTARDA; s.content_margin_left = 12; s.content_margin_right = 12; s.content_margin_top = 7; s.content_margin_bottom = 7; l.add_theme_stylebox_override(e, s)
	return l

func rolagem(dentro: Control, tam: Vector2) -> ScrollContainer: var r := ScrollContainer.new(); r.custom_minimum_size = tam; r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; dentro.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(dentro); return r

## Janela no meio da tela, com fundo escurecido. Devolve a coluna onde entra o conteúdo.
var modal: Control
func janela(titulo: String, larg := 760.0) -> VBoxContainer:
	fechar_janela(); fechar(); modal = ColorRect.new(); (modal as ColorRect).color = Color(0.08, 0.13, 0.11, 0.45); modal.set_anchors_preset(Control.PRESET_FULL_RECT); raiz.add_child(modal)
	var c := cartao(20, 24); modal.add_child(c); prender(c, Control.PRESET_CENTER); var v := vert(12); v.custom_minimum_size.x = larg; c.add_child(v); var h := hor(); v.add_child(h); h.add_child(rot(titulo, 24, TINTA, true)); h.add_child(mola()); h.add_child(ficha("Fechar", false, fechar_janela)); return v
func fechar_janela() -> void: if modal: modal.queue_free(); modal = null

func botao(t: String, cheio := false) -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_override("font", forte); b.add_theme_font_size_override("font_size", 15)
	for e in ["normal", "hover", "pressed"]:
		var c := JADE if cheio else PAPEL
		if e == "hover": c = c.lightened(0.08) if cheio else Color("efe4cb")
		b.add_theme_stylebox_override(e, caixa(14, c, 9))
	for e in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(e, PAPEL if cheio else TINTA)
	return b

func fechar() -> void: if menu: menu.queue_free(); menu = null

func abrir(pos: Vector2, titulo: String, acoes: Array) -> void:
	fechar(); menu = PanelContainer.new(); menu.add_theme_stylebox_override("panel", caixa(18, PAPEL, 10)); raiz.add_child(menu); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 2); menu.add_child(v)
	var t := texto(Label.new(), 17, TINTA, true); t.text = titulo; v.add_child(t); var r := ColorRect.new(); r.color = BARRO; r.custom_minimum_size = Vector2(28, 3); r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; v.add_child(r); var sp := Control.new(); sp.custom_minimum_size.y = 5; v.add_child(sp)
	for a in acoes:
		if a.has("nao") and a.nao != "": a["nota"] = a.nao
		var b := Button.new(); b.disabled = a.get("nao", "") != ""; b.add_theme_color_override("font_disabled_color", Color("b9b09a")); b.focus_mode = Control.FOCUS_NONE; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size = Vector2(maxf(210, 60 + a.nome.length() * 8.2 + a.get("nota", "").length() * 7.5), 36); b.text = a.nome; b.add_theme_font_override("font", fonte); b.add_theme_font_size_override("font_size", 16)
		var n := StyleBoxFlat.new(); n.bg_color = Color(0, 0, 0, 0); n.content_margin_left = 10; n.set_corner_radius_all(10); var hv := n.duplicate(); hv.bg_color = Color("dfe8da"); b.add_theme_stylebox_override("normal", n); b.add_theme_stylebox_override("hover", hv); b.add_theme_stylebox_override("pressed", hv)
		for e in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(e, TINTA)
		if a.has("nota"): var l := texto(Label.new(), 13, SUAVE); l.text = a.nota; b.add_child(l); l.set_anchors_preset(Control.PRESET_CENTER_RIGHT); l.grow_horizontal = Control.GROW_DIRECTION_BEGIN; l.offset_right = -10; l.offset_top = -10
		b.pressed.connect(func(): fechar(); escolheu.emit(a)); v.add_child(b)
	await get_tree().process_frame
	if menu: menu.position = Vector2(minf(pos.x + 14, raiz.size.x - menu.size.x - 16), clampf(pos.y - 30, 16, raiz.size.y - menu.size.y - 16))
