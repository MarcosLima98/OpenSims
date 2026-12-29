"""HTTP estático e WebSocket (RFC 6455) só com a biblioteca padrão."""
import asyncio
import base64
import hashlib
import struct
from pathlib import Path
from urllib.parse import unquote, urlsplit

GUID = b"258EAFA5-E914-47DA-95CA-C5AB0DC85B11"
MAX_MSG = 32 * 1024
MAX_SAIDA = 4 * 1024 * 1024
TIPOS = {".html": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8",
         ".css": "text/css; charset=utf-8", ".json": "application/json; charset=utf-8", ".svg": "image/svg+xml"}


class Fechado(Exception):
    pass


class WebSocket:
    def __init__(self, leitor, escritor):
        self.r, self.w = leitor, escritor
        self.fechado = False

    def enviar(self, texto):
        self._quadro(1, texto.encode())

    def _quadro(self, op, dados):
        if self.fechado or self.w.is_closing():
            return
        if self.w.transport.get_write_buffer_size() > MAX_SAIDA:   # cliente lento demais
            self.w.transport.abort()
            self.fechado = True
            return
        n = len(dados)
        cab = bytes([0x80 | op])
        if n < 126:
            cab += bytes([n])
        elif n < 65536:
            cab += b"\x7e" + struct.pack(">H", n)
        else:
            cab += b"\x7f" + struct.pack(">Q", n)
        self.w.write(cab + dados)

    async def receber(self):
        partes, tipo = b"", None
        while True:
            a, b = await self.r.readexactly(2)
            fim, op, n = a & 0x80, a & 0x0F, b & 0x7F
            if a & 0x70 or not b & 0x80:
                raise Fechado
            if op >= 8 and (not fim or n > 125):
                raise Fechado
            if n == 126:
                n = struct.unpack(">H", await self.r.readexactly(2))[0]
            elif n == 127:
                n = struct.unpack(">Q", await self.r.readexactly(8))[0]
            if n + len(partes) > MAX_MSG:
                raise Fechado
            masc = await self.r.readexactly(4)
            d = await self.r.readexactly(n)
            d = bytes(c ^ masc[i & 3] for i, c in enumerate(d))
            if op == 8:
                self._quadro(8, d[:2])
                raise Fechado
            if op == 9:
                self._quadro(10, d)
                continue
            if op == 10:
                continue
            if op in (1, 2):
                if tipo is not None:
                    raise Fechado
                tipo = op
            elif op != 0 or tipo is None:
                raise Fechado
            partes += d
            if fim:
                if tipo != 1:
                    raise Fechado
                try:
                    return partes.decode()
                except UnicodeDecodeError:
                    raise Fechado from None

    def ping(self):
        self._quadro(9, b"")

    def fechar(self):
        self._quadro(8, b"\x03\xe8")
        self.fechado = True
        self.w.close()


async def atender(leitor, escritor, pasta: Path, ao_conectar, gerados=None):
    try:
        bruto = await asyncio.wait_for(leitor.readuntil(b"\r\n\r\n"), 10)
        linhas = bruto.decode("latin-1").split("\r\n")
        metodo, alvo, _ = linhas[0].split(" ", 2)
        cab = {}
        for l in linhas[1:]:
            if ":" in l:
                k, v = l.split(":", 1)
                cab[k.strip().lower()] = v.strip()
        caminho = unquote(urlsplit(alvo).path)
        if metodo not in ("GET", "HEAD"):
            return await _resposta(escritor, "405 Method Not Allowed", b"")
        if caminho == "/ws":
            return await _websocket(leitor, escritor, cab, ao_conectar)
        if gerados and caminho in gerados:
            return await _resposta(escritor, "200 OK", gerados[caminho], TIPOS[".json"], metodo == "HEAD")
        base = pasta.resolve()
        arq = (base / caminho.lstrip("/")).resolve()
        if caminho == "/":
            arq = base / "index.html"
        if not arq.is_relative_to(base) or not arq.is_file() or arq.suffix not in TIPOS:
            return await _resposta(escritor, "404 Not Found", "Não encontrado".encode())
        corpo = arq.read_bytes()
        await _resposta(escritor, "200 OK", corpo, TIPOS[arq.suffix], metodo == "HEAD")
    except (asyncio.IncompleteReadError, asyncio.LimitOverrunError, asyncio.TimeoutError, ConnectionError,
            ValueError, Fechado):
        pass
    finally:
        escritor.close()


async def _resposta(w, status, corpo, tipo="text/plain; charset=utf-8", so_cab=False):
    w.write((f"HTTP/1.1 {status}\r\nContent-Type: {tipo}\r\nContent-Length: {len(corpo)}\r\n"
             "Cache-Control: no-cache\r\nX-Content-Type-Options: nosniff\r\nX-Frame-Options: SAMEORIGIN\r\n"
             "Content-Security-Policy: default-src 'self'; img-src 'self' data:; style-src 'self' 'unsafe-inline'; "
             "connect-src 'self' ws: wss:\r\n"
             "Connection: close\r\n\r\n").encode() + (b"" if so_cab else corpo))
    await w.drain()


async def _websocket(leitor, w, cab, ao_conectar):
    origem = urlsplit(cab.get("origin", "")).netloc
    chave = cab.get("sec-websocket-key", "")
    if cab.get("upgrade", "").lower() != "websocket" or not chave or cab.get("sec-websocket-version") != "13":
        return await _resposta(w, "400 Bad Request", b"")
    if origem and origem != cab.get("host"):             # outra página tentando usar o jogo
        return await _resposta(w, "403 Forbidden", b"")
    aceite = base64.b64encode(hashlib.sha1(chave.encode() + GUID).digest()).decode()
    w.write(("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n"
             f"Sec-WebSocket-Accept: {aceite}\r\n\r\n").encode())
    await w.drain()
    await ao_conectar(WebSocket(leitor, w))
