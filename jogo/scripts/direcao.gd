class_name Direcao
## Direção do carro no computador de quem dirige. O servidor confere cada posição.
var v := 0.0; var dir = 0.0; var espera = 0.0; var bateu = 0.0; var cidade: Cidade

static func contorno(f: Dictionary, x: float, z: float, r: float, folga := 0.12) -> Array:
	var s = sin(r); var c = cos(r); var m: float = f.larg / 2.0 - folga; var n: float = f.comp / 2.0 - folga; var p = []
	for a in [-1, 0, 1]: for b in [-1.0, -0.5, 0.0, 0.5, 1.0]: p.append(Vector2(x + a * m * c + b * n * s, z - a * m * s + b * n * c))
	return p

func _livre(f: Dictionary, x: float, z: float, r: float) -> bool: return contorno(f, x, z, r).all(func(p): return cidade.carro_passa(floori(p.x), floori(p.y)))

func passo(c: Dictionary, d: Dictionary, dt: float, outros: Array, gente: Array, tq: float) -> bool:
	var f: Dictionary = d.forma; var tecla = func(a: Key, b: Key) -> bool: return Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b)
	var frente: bool = tecla.call(KEY_W, KEY_UP); var tras: bool = tecla.call(KEY_S, KEY_DOWN); var lado = int(tecla.call(KEY_A, KEY_LEFT)) - int(tecla.call(KEY_D, KEY_RIGHT))
	var teto: float = d.vmax * (1.0 if cidade.na_rua(c.x, c.z) or cidade.na_entrada(c.x, c.z) or cidade.lote_em(c.x, c.z) else d.get("grama", 0.5)); if tq <= 0: teto *= 0.35
	if Input.is_physical_key_pressed(KEY_SPACE): v = move_toward(v, 0, 14 * dt)
	elif frente: v += (12.0 if v < 0 else d.acel * (1 - maxf(0, v) / teto)) * dt
	elif tras: v -= (11.0 if v > 0 else 4.0) * dt
	else: v = move_toward(v, 0, 2.2 * dt)
	if v > teto: v = maxf(teto, v - 9 * dt)
	v = maxf(-3.5, v); var s = sin(c.rot); var k = cos(c.rot); var sg = 1.0 if v >= 0 else -1.0; var perto = false
	for p in gente: var dx: float = p.x - c.x; var dz: float = p.z - c.z; var a = (dx * s + dz * k) * sg; if a > 0 and a < f.comp / 2.0 + 0.7 + absf(v) * 0.45 and absf(dx * k - dz * s) < f.larg / 2.0 + 0.25: perto = true
	espera = espera + dt if perto else 0.0
	if perto: v = move_toward(v, 0, 22 * dt) if espera < 2.5 else clampf(v, -1.2, 1.2)
	dir += (lado * 0.62 / (1 + absf(v) * 0.13) - dir) * minf(1, dt * 7); var r: float = c.rot + v / (f.comp * 0.62) * tan(dir) * dt; var x: float = c.x + sin(r) * v * dt; var z: float = c.z + cos(r) * v * dt
	var bate = func(X: float, Z: float) -> bool: return outros.any(func(o): var q = Vector2(o.x - X, o.z - Z).length(); return q < 2.5 and q < Vector2(o.x - c.x, o.z - c.z).length() - 1e-4 and absf((o.x - c.x) * k - (o.z - c.z) * s) <= 1.65)
	bateu = maxf(0, bateu - dt); c.vel = v; c.dir = dir
	if _livre(f, x, z, r) and not bate.call(x, z): c.x = x; c.z = z; c.rot = fposmod(r, TAU); return false
	var forte = absf(v) > 2.5 and bateu <= 0
	if _livre(f, x, c.z, c.rot) and not bate.call(x, c.z): c.x = x; v *= 1 - 3 * dt
	elif _livre(f, c.x, z, c.rot) and not bate.call(c.x, z): c.z = z; v *= 1 - 3 * dt
	else: v *= -0.25
	if forte: bateu = 0.8
	return forte
