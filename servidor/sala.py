"""Liga os jogadores conectados à simulação."""
import asyncio
import json
import logging
import secrets
import time

from .mundo import Erro, grade_z, inteiro, limpar_texto
from .vida import Vida, painel
from .web import Fechado

log = logging.getLogger("jogo")
TICK = 0.2
MAX_JOGADORES = 64


def js(d):
    return json.dumps(d, ensure_ascii=False, separators=(",", ":"))


class Sala:
    def __init__(self, mundo, vida=None):
        self.w = mundo
        self.v = vida or Vida(mundo)
        self.con = {}                      # id do morador controlado agora -> WebSocket
        self.controle = {}                 # id do personagem do jogador -> id de quem ele controla
        self.vez = {}                      # id do morador -> marca da entrada mais recente
        self.abertas = 0
        self.ultimo = {}

    # ---------- conexão ----------
    async def conectar(self, ws):
        if self.abertas >= MAX_JOGADORES:
            ws.enviar(js(["erro", "A cidade está cheia. Tente daqui a pouco."]))
            ws.fechar()
            return
        self.abertas += 1
        m = None
        fichas, visto = 40.0, time.monotonic()
        try:
            while True:
                texto = await asyncio.wait_for(ws.receber(), 75 if m else 900)
                agora = time.monotonic()
                fichas = min(40.0, fichas + (agora - visto) * 20) - 1
                visto = agora
                if fichas < 0:
                    raise Fechado
                try:
                    p = json.loads(texto)
                    if not isinstance(p, dict):
                        raise Erro("Pedido inválido.")
                    if m is None:
                        m = self._entrar(ws, p)
                    elif self.con.get(self.controle[m.id]) is ws:
                        self._pedido(self.w.moradores[self.controle[m.id]], p)
                except Erro as e:
                    ws.enviar(js(["erro" if m is None else "aviso", str(e)]))
                except (ValueError, RecursionError):
                    raise Fechado from None
        except (Fechado, asyncio.IncompleteReadError, asyncio.TimeoutError, ConnectionError):
            pass
        finally:
            self.abertas -= 1
            if m and self.con.get(self.controle[m.id]) is ws:
                del self.con[self.controle[m.id]]
                for x in self.w.familia(m):
                    self.v.sair(x)
                    for s in self.w.sistemas.values():
                        s.saiu(x)
                    self.todos(["saiu", x.id])
                log.info("%s saiu", m.nome)
            ws.fechar()

    def _entrar(self, ws, p):
        if p.get("t") == "ping":
            return None
        token = None
        if p.get("t") == "criar":
            m, token = self.w.criar_morador(p)
            self.w.gravar()
        elif p.get("t") == "entrar":
            if "codigo" in p:                            # veio de outro computador
                token = self.w.sistemas["mudanca"].usar(p["codigo"])
            m = self.w.por_token(token or p.get("token"))
            if not m:
                ws.enviar(js(["sem_ficha"]))
                return None
            if p.get("vez") and m.online and p["vez"] != self.vez.get(m.id):   # volta automática de uma entrada já trocada
                raise Erro("Seu personagem está em uso em outro computador.")
        else:
            raise Erro("Pedido inválido.")
        self.vez[m.id] = secrets.token_hex(4)
        w = self.w
        familia = w.familia(m)
        velho = self.con.pop(self.controle.get(m.id), None)
        if velho:
            velho.enviar(js(["erro", "Você entrou por outra janela."]))
            velho.fechar()
            for x in familia:
                self.v.sair(x)
        for x in familia:
            lote = w.lote_em(*x.quadrado())
            if not w.livre(*x.quadrado()) or x.andar and not (lote and w.tem_escada(lote, x.andar)):
                w.por_na_calcada(x)
            x.online, x.y, x.ocioso, x.guiado = True, 0.0, 0.0, x is m
            self.todos(["mor", x.publico()])
        self.con[m.id], self.controle[m.id] = ws, m.id
        for x in familia:
            for s in w.sistemas.values():
                s.chegou(x)
        ws.enviar(js(["mundo", {
            "voce": m.id, "token": token, "vez": self.vez[m.id], "minuto": w.minuto,
            "lotes": [w.lote_publico(l) for l in w.lotes.values()],
            "objetos": [o.publico() for o in w.objetos.values()],
            "carros": [c.publico() for c in w.carros.values()],
            "moradores": [x.publico() for x in w.moradores.values() if x.online],
            "pos": [self._pos(x) for x in w.moradores.values() if x.online],
            "sis": {s.nome: p for s in w.sistemas.values() if (p := s.publico()) is not None},
            "eu": painel(self.v, m)}]))
        log.info("%s entrou", m.nome)
        return m

    def _controlar(self, m, id):
        """O jogador passa a controlar outra pessoa da família. Quem fica segue a própria vontade."""
        novo = self.w.moradores.get(id) if isinstance(id, int) else None
        if not novo or novo.npc or novo.mao != m.mao:
            raise Erro("Essa pessoa não é da sua família.")
        if novo is m:
            return
        if self.v.dirigindo(m) and not self.v.carro_de(m).trilho and abs(self.v.carro_de(m).vel) > 0.8:
            raise Erro("Pare o carro antes de trocar de pessoa.")
        ws = self.con.pop(m.id)
        self.con[novo.id], self.controle[m.mao] = ws, novo.id
        m.guiado, novo.guiado = False, True
        m.ocioso = novo.ocioso = 0.0
        ws.enviar(js(["controle", novo.id, painel(self.v, novo)]))

    # ---------- pedidos ----------
    def _pedido(self, m, p):
        t, v, w = p.get("t"), self.v, self.w
        if t == "ping":
            return
        if t in ("construir", "carro", "emprego") or isinstance(t, str) and t in w.pedidos:
            w.permite(m, t)
        if t == "acao":
            tipo = p.get("tipo")
            if tipo not in ("obj", "social"):
                raise Erro("Pedido inválido.")
            v.pedir(m, tipo, p.get("acao"), p.get("alvo"))
        elif t == "andar":
            v.pedir(m, "andar", destino=(inteiro(p.get("x"), 0, 999), grade_z(p.get("z"), 0, 999)))
        elif t == "cancelar":
            if m.trab and any(x.id == p.get("id") and x.tipo == "trabalho" for x in m.fila):
                m.trab["dispensa"] = m.trab["dia"]       # não volta sozinho ao trabalho hoje
            v.cancelar(m, p.get("id"))
        elif t == "resposta":
            v.responder(m, p.get("sim") is True)
        elif t == "chat":
            texto = limpar_texto(p.get("texto"), 200)
            if texto:
                self.todos(["chat", m.id, m.nome, texto])
        elif t == "construir":
            w.construir(m, p)
        elif t == "carro":
            v.loja(m, p)
        elif t == "entrar_carro":
            v.pedir(m, "entrar", alvo=p.get("id"))
        elif t == "sair_carro":
            for x in [x for x in m.fila if x.viagem]:
                v.cancelar(m, x.id)
            v.sair_do_carro(m)
        elif t == "volante":
            return v.volante(m, p)
        elif t == "buzina":
            if v.dirigindo(m):
                self.todos(["buzina", m.carro[0]])
        elif t == "emprego":
            v.emprego(m, p)
        elif t == "aparencia":
            m.ap = w.conferir_aparencia(p.get("ap"))
            self.todos(["ap", m.id, m.ap])
        elif t == "controlar":
            return self._controlar(m, p.get("id"))
        elif t == "autonomia":
            m.autonomia = p.get("v") is True
        elif t == "destravar":
            v.destravar(m)
        elif t == "casa_aberta" and m.casa is not None:
            w.lotes[m.casa].aberta = p.get("v") is True
            w.sujo_lotes.add(m.casa)
        elif isinstance(t, str) and t in w.pedidos:
            s = w.pedidos[t]
            getattr(s, s.pedidos[t])(m, p)
        else:
            raise Erro("Pedido inválido.")
        self._eu(m)

    # ---------- envio ----------
    def todos(self, d):
        s = js(d)
        for ws in list(self.con.values()):
            ws.enviar(s)

    def _mandar(self, id, d):
        """Entrega um evento a quem controla a pessoa. Se ela estiver vivendo sozinha, o recado leva o nome dela."""
        if id in self.con:
            return self.con[id].enviar(js(d))
        m = self.w.moradores.get(id)
        ws = m and self.con.get(self.controle.get(m.mao))
        if ws and d[0] == "aviso":
            ws.enviar(js(["aviso", f"{m.nome}: {d[1]}"]))
        elif ws and d[0] == "convite":
            ws.enviar(js(["convite", d[1] and {**d[1], "para": m.nome}]))

    def _eu(self, m):
        ws = self.con.get(m.id)
        if ws:
            ws.enviar(js(["eu", painel(self.v, m)]))

    @staticmethod
    def _pos(m):
        return [m.id, round(m.x, 2), round(m.y, 2), round(m.z, 2), round(m.rot, 2), m.pose, m.icone,
                m.carro[0] if m.carro else 0, m.carro[1] if m.carro else 0, m.andar]

    def passo(self, dt):
        w, v = self.w, self.v
        v.passo(dt)
        for lid in w.sujo_lotes:
            self.todos(["lote", w.lote_publico(w.lotes[lid])])
        w.sujo_lotes.clear()
        if w.fora_obj:
            self.todos(["fora", list(w.fora_obj)])
            w.fora_obj.clear()
        if w.novos_obj:
            self.todos(["objs", [w.objetos[i].publico() for i in w.novos_obj if i in w.objetos]])
            w.novos_obj.clear()
        if w.fora_carros:
            self.todos(["fora_carro", list(w.fora_carros)])
            w.fora_carros.clear()
        for i in w.novos_carros:
            if i in w.carros:
                self.todos(["carro", w.carros[i].publico()])
        w.novos_carros.clear()
        for destino, d in v.eventos:
            if destino is None:
                self.todos(d)
            else:
                self._mandar(destino, d)
        v.eventos.clear()
        mudou = []
        for m in w.moradores.values():
            if not m.online:
                self.ultimo.pop(m.id, None)
                continue
            p = self._pos(m)
            if self.ultimo.get(m.id) != p:
                self.ultimo[m.id] = p
                mudou.append(p)
        carros = []
        for c in w.carros.values():
            p = [c.id, round(c.x, 2), round(c.z, 2), round(c.rot, 3), round(c.vel, 1)]
            if self.ultimo.get(("c", c.id)) != p:
                self.ultimo["c", c.id] = p
                carros.append(p)
        self.todos(["t", round(w.minuto, 1), mudou, carros])

    async def rodar(self):
        n, antes = 0, time.monotonic()
        while True:
            await asyncio.sleep(TICK)
            agora = time.monotonic()
            dt, antes = min(agora - antes, 1.0), agora
            try:
                self.passo(dt)
                n += 1
                if n % 5 == 0:
                    for i in list(self.con):
                        self._eu(self.w.moradores[i])
                if n % 100 == 0:
                    for ws in list(self.con.values()):
                        ws.ping()
                if n % 150 == 0:
                    self.w.gravar()
            except Exception:                            # um erro não pode parar a cidade
                log.exception("falha na simulação")
