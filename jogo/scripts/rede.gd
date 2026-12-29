class_name Rede extends Node
## Conversa com a cidade: busca o catálogo e troca mensagens pelo mesmo protocolo da versão anterior.
signal chegou(tipo: String, dados: Array)
signal catalogo(cat: Dictionary)
signal caiu(motivo: String)
signal oscilou()                 # a conexão caiu, mas a volta está sendo tentada
const SILENCIO := 10.0           # a cidade fala 5 vezes por segundo; tanto silêncio quer dizer que o caminho quebrou
const DESISTE := 180.0
var firme := false; var calado := 0.0; var quedas := 0; var caiu_em := 0; var falta := -1.0
var base := ""; var ws = WebSocketPeer.new(); var ligado = false; var estava = false; var espera = 0.0; var tentativas = 0; var ping = 0.0

func abrir(endereco: String) -> void: base = endereco; tentativas = 0; _buscar()

func fechar() -> void: base = ""; firme = false; quedas = 0; falta = -1.0; ligado = false; estava = false; ws.close(); ws = WebSocketPeer.new()

func _buscar() -> void:
	var h = HTTPRequest.new(); h.timeout = 6.0; add_child(h)
	h.request_completed.connect(func(r: int, cod: int, _c: PackedStringArray, corpo: PackedByteArray):
		h.queue_free()
		if base == "": return
		var d: Variant = JSON.parse_string(corpo.get_string_from_utf8()) if r == OK and cod == 200 else null
		if d is Dictionary and d.has("objetos"): catalogo.emit(inteiros(d)); _ligar()
		else:
			tentativas += 1
			if tentativas > 40: caiu.emit("Não consegui falar com a cidade.")
			else: get_tree().create_timer(0.3).timeout.connect(func(): if base: _buscar()))
	if h.request(base + "/catalogo.json") != OK: h.queue_free(); caiu.emit("Endereço inválido.")

func _ligar() -> void:
	ws = WebSocketPeer.new(); ws.inbound_buffer_size = 1 << 23; ws.max_queued_packets = 8192
	ws.connect_to_url(base.replace("http", "ws") + "/ws"); ligado = true; estava = false; calado = 0.0

## Já dentro da cidade: a partir daqui, uma queda vira tentativa de voltar.
func dentro() -> void: firme = true; quedas = 0

func _queda() -> void:
	ligado = false; ws = WebSocketPeer.new()
	if not firme: caiu.emit("A conexão com a cidade caiu."); return
	if quedas == 0: caiu_em = Time.get_ticks_msec()
	elif Time.get_ticks_msec() - caiu_em > DESISTE * 1000: caiu.emit("Não consegui voltar para a cidade. Seu personagem continua guardado lá."); return
	falta = minf(0.5 * pow(2, quedas), 8.0); quedas += 1; oscilou.emit()

func enviar(d: Dictionary) -> void: if ligado and ws.get_ready_state() == WebSocketPeer.STATE_OPEN: ws.send_text(JSON.stringify(d))

func _process(dt: float) -> void:
	if falta >= 0: falta -= dt; if falta < 0: _ligar()
	if not ligado: return
	calado += minf(dt, 0.5)
	ws.poll(); var e = ws.get_ready_state()
	if e == WebSocketPeer.STATE_OPEN:
		if not estava: estava = true; chegou.emit("aberto", [])
		ping += dt; if ping > 25.0: ping = 0.0; enviar({"t": "ping"})
		while ligado and ws.get_available_packet_count(): calado = 0.0; var m: Variant = JSON.parse_string(ws.get_packet().get_string_from_utf8()); if m is Array and m: chegou.emit(str(m[0]), inteiros((m as Array).slice(1)))
	elif e == WebSocketPeer.STATE_CLOSED: _queda(); return
	if ligado and firme and calado > SILENCIO: _queda()

## O JSON do Godot lê todo número como decimal; aqui os inteiros voltam a ser inteiros.
static func inteiros(v: Variant) -> Variant:
	if v is float: return int(v) if v == floorf(v) and absf(v) < 1e15 else v
	if v is Array: for i in v.size(): v[i] = inteiros(v[i])
	elif v is Dictionary: for k in v: v[k] = inteiros(v[k])
	return v
