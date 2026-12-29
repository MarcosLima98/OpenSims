#!/usr/bin/python3
"""A versão antiga do OpenSim, em janela GTK, e a instalação dos ícones. O jogo atual abre com jogar.sh.

python3 opensim.py             abre o jogo
python3 opensim.py --instalar  põe o ícone no menu de aplicativos
python3 opensim.py --remover   tira o ícone do menu
python3 opensim.py --mod ARQUIVO.zip  instala um mod
"""
import argparse
import asyncio
import errno
import os
import re
import socket
import sys
import threading
from pathlib import Path
from urllib.parse import urlsplit

RAIZ = Path(__file__).resolve().parent
sys.path.insert(0, str(RAIZ))
from servidor import mods  # noqa: E402
from servidor.servir import MUNDO, PORTA, servir  # noqa: E402
from servidor.visita import PORTA_VISITA, Recusada, visitar  # noqa: E402

ID = "br.opensim.Jogo"
ID_ANTIGO = "br.pitangueira.Jogo"
CASA_XDG = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local" / "share")
ATALHO = CASA_XDG / "applications" / f"{ID}.desktop"
ATALHO_ANTIGA = CASA_XDG / "applications" / f"{ID}.Antiga.desktop"


def instalar():
    """Põe no menu o jogo novo, no Godot, e a versão antiga com outro nome."""
    ATALHO.parent.mkdir(parents=True, exist_ok=True)

    def seguro(p):
        return re.sub(r'(["`$\\])', r"\\\1", str(p)).replace("%", "%%")
    for arq, nome, exe, classe in ((ATALHO, "OpenSim", f'"{seguro(RAIZ / "jogar.sh")}"', "OpenSim"),
                                   (ATALHO_ANTIGA, "OpenSim (versão antiga)", f'/usr/bin/python3 "{seguro(RAIZ / "opensim.py")}"', ID)):
        arq.write_text(f"[Desktop Entry]\nType=Application\nName={nome}\nComment=Simulador de vida com multiplayer\nExec={exe}\n"
                       f"Icon={RAIZ / 'cliente' / 'icone.svg'}\nCategories=Game;Simulation;\nStartupWMClass={classe}\nTerminal=false\n", encoding="utf-8")
        print(f"Ícone criado no menu: {arq}")
    ATALHO.with_name(f"{ID_ANTIGO}.desktop").unlink(missing_ok=True)


def trazer_dados(casa=CASA_XDG):
    """O jogo já se chamou Pitangueira: os personagens guardados com esse nome continuam valendo."""
    velha, nova = casa / "pitangueira", casa / "opensim"
    if velha.is_dir() and not nova.exists():
        velha.rename(nova)


def enderecos():
    """Endereços deste computador que um amigo pode usar. Não envia nada pela rede."""
    r = []
    for destino, nome in (("192.0.2.1", "na mesma rede"), ("100.100.100.100", "pelo Tailscale")):
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            try:
                s.connect((destino, 9))
                ip = s.getsockname()[0]
            except OSError:
                continue
        if ip.startswith("127.") or any(ip == e for e, _ in r):
            continue
        if ip.startswith("100.") or nome == "na mesma rede":
            r.append((ip, nome))
    return r


def ler_endereco(texto):
    """Transforma o que a pessoa digitou em http(s)://maquina:porta, ou None."""
    t = texto.strip()
    if not t:
        return None
    try:
        u = urlsplit(t if "://" in t else "http://" + t)
        porta = u.port
    except ValueError:
        return None
    if u.scheme not in ("http", "https") or not u.hostname or u.username or not re.fullmatch(r"[\w.:-]+", u.hostname):
        return None
    maquina = f"[{u.hostname}]" if ":" in u.hostname else u.hostname
    if porta is None:
        return f"https://{maquina}" if u.scheme == "https" else f"http://{maquina}:{PORTA}"
    return f"{u.scheme}://{maquina}:{porta}"


class Cidade:
    """A cidade, daqui ou de um amigo, servida em segundo plano para a janela do programa."""

    def __init__(self, rede=False, porta=PORTA, mundo=MUNDO, origem=None):
        self.args, self.origem = (rede, porta, mundo), origem
        self.laco = self.fim = self.fio = None

    def ligar(self, pronto, falhou):
        async def corpo():
            self.laco, self.fim = asyncio.get_running_loop(), asyncio.Event()
            if self.origem:
                await visitar(self.fim, pronto, self.origem)
            else:
                await servir(self.fim, pronto, *self.args)

        def rodar():
            try:
                asyncio.run(corpo())
            except (Exception, SystemExit) as e:
                falhou(e)
        self.fio = threading.Thread(target=rodar)
        self.fio.start()

    def desligar(self):
        if self.fio and self.fio.is_alive() and self.laco:
            try:
                self.laco.call_soon_threadsafe(self.fim.set)
            except RuntimeError:                         # já terminou
                pass
        if self.fio:
            self.fio.join(10)


CSS = b"""
.inicio { background: linear-gradient(to bottom, #a9d3e0, #dcebd2); color: #20403a; }
.cartao { background: #fbf4e4; border-radius: 14px; padding: 30px 34px; }
.titulo { font-size: 38px; font-weight: 800; color: #c93a28; }
.sub { color: #5e716a; }
.cartao button { background: #f0e4c9; color: #20403a; border: none; box-shadow: none; text-shadow: none;
  border-radius: 8px; padding: 11px 16px; font-weight: 700; }
.cartao button:hover { background: #e6d7b5; }
.cartao .nome { font-weight: 700; }
.cartao switch:checked { background: #4c8a44; }
.cartao button.jogar { background: #c93a28; color: #ffffff; }
.cartao button.jogar:hover { background: #b23121; }
.cartao button:focus { outline: 3px solid #dca030; }
.cartao entry { background: #fffdf7; color: #20403a; border: 1px solid #d9c9a6; border-radius: 8px; padding: 8px 10px; }
.erro { color: #c93a28; font-weight: 700; }
"""


def criar_app(op):
    import gi
    gi.require_version("Gtk", "3.0")
    gi.require_version("Gdk", "3.0")
    gi.require_version("WebKit2", "4.1")
    from gi.repository import Gdk, Gio, GLib, Gtk, WebKit2

    def rotulo(texto, classe=None, **k):
        l = Gtk.Label(label=texto, wrap=True, xalign=0, max_width_chars=44, **k)
        if classe:
            l.get_style_context().add_class(classe)
        return l

    class Janela(Gtk.ApplicationWindow):
        def __init__(self, app):
            super().__init__(application=app, title="OpenSim", default_width=1280, default_height=800)
            self.cidade = self.origem = None
            self.cheia = self.chegou = False
            self.tentativa = 0
            try:
                self.set_icon_from_file(str(RAIZ / "cliente" / "icone.svg"))
            except GLib.Error:
                pass
            self.barra = Gtk.HeaderBar(show_close_button=True, title="OpenSim")
            self.b_inicio = Gtk.Button(label="Sair da cidade", no_show_all=True)
            self.b_inicio.connect("clicked", lambda *_: self.inicio())
            self.barra.pack_start(self.b_inicio)
            tela = Gtk.Button.new_from_icon_name("view-fullscreen-symbolic", Gtk.IconSize.BUTTON)
            tela.set_tooltip_text("Tela cheia (F11)")
            tela.connect("clicked", lambda *_: self.tela_cheia())
            self.barra.pack_end(tela)
            self.set_titlebar(self.barra)
            self.pilha = Gtk.Stack()
            self.pilha.add_named(self._tela_inicio(), "inicio")
            self.pilha.add_named(self._tela_jogo(), "jogo")
            self.pilha.add_named(self._tela_mods(), "mods")
            self.add(self.pilha)
            self.connect("key-press-event", self._tecla)
            self.connect("delete-event", self._fechar)

        # ---------- tela inicial ----------
        def _tela_inicio(self):
            cartao = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12, halign=Gtk.Align.CENTER,
                             valign=Gtk.Align.CENTER, width_request=400)
            cartao.get_style_context().add_class("cartao")
            cartao.add(rotulo("OpenSim", "titulo"))
            cartao.add(rotulo("Um simulador de vida para dividir com os amigos.", "sub"))
            self.botoes = []
            for texto, classe, f in (("Jogar na minha cidade", "jogar", lambda *_: self.abrir_cidade(False)),
                                     ("Jogar e receber amigos", None, lambda *_: self.abrir_cidade(True))):
                b = Gtk.Button(label=texto)
                if classe:
                    b.get_style_context().add_class(classe)
                b.connect("clicked", f)
                cartao.add(b)
                self.botoes.append(b)
            cartao.add(rotulo("Ou entre na cidade de alguém:", margin_top=10))
            linha = Gtk.Box(spacing=8)
            self.campo = Gtk.Entry(placeholder_text="Endereço, como 192.168.0.10", hexpand=True)
            self.campo.connect("activate", lambda *_: self.visitar())
            b = Gtk.Button(label="Entrar")
            b.connect("clicked", lambda *_: self.visitar())
            self.botoes.append(b)
            linha.add(self.campo)
            linha.add(b)
            cartao.add(linha)
            b = Gtk.Button(label="Mods")
            b.connect("clicked", lambda *_: self.abrir_mods())
            b.set_margin_top(10)
            cartao.add(b)
            self.botoes.append(b)
            self.erro = rotulo("", "erro", no_show_all=True)
            cartao.add(self.erro)
            fundo = Gtk.Box()
            fundo.get_style_context().add_class("inicio")
            fundo.set_center_widget(cartao)
            return fundo

        # ---------- mods ----------
        def _tela_mods(self):
            cartao = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12, halign=Gtk.Align.CENTER,
                             valign=Gtk.Align.CENTER, width_request=620)
            cartao.get_style_context().add_class("cartao")
            cartao.add(rotulo("Mods", "titulo"))
            t = rotulo("Mods são só dados: móveis, ações, carros, pisos e carreiras. Eles não rodam código no seu computador. "
                       "Quem entrar na sua cidade usa os mods dela, sem instalar nada.", "sub")
            t.set_max_width_chars(70)
            cartao.add(t)
            self.lista_mods = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
            rolagem = Gtk.ScrolledWindow(hscrollbar_policy=Gtk.PolicyType.NEVER, min_content_height=260, max_content_height=380,
                                         propagate_natural_height=True)
            rolagem.add(self.lista_mods)
            cartao.add(rolagem)
            self.aviso_mods = rotulo("", "erro")
            cartao.add(self.aviso_mods)
            linha = Gtk.Box(spacing=8)
            for texto, f in (("Instalar de um .zip", self._escolher_mod), ("Abrir a pasta de mods", self._pasta_mods),
                             ("Voltar", lambda *_: self.pilha.set_visible_child_name("inicio"))):
                b = Gtk.Button(label=texto)
                b.connect("clicked", f)
                linha.add(b)
            cartao.add(linha)
            fundo = Gtk.Box()
            fundo.get_style_context().add_class("inicio")
            fundo.set_center_widget(cartao)
            return fundo

        def abrir_mods(self, aviso=""):
            for f in self.lista_mods.get_children():
                self.lista_mods.remove(f)
            itens = mods.listar()
            for i in itens:
                linha = Gtk.Box(spacing=12)
                chave = Gtk.Switch(active=i["ligado"], sensitive=not i["erro"], valign=Gtk.Align.CENTER)
                chave.connect("notify::active", lambda c, _, mid=i["id"]: mods.ligar(mid, c.get_active()))
                texto = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
                texto.add(rotulo(" ".join(p for p in (i["nome"], i["versao"]) if p) + (f", de {i['autor']}" if i["autor"] else ""), "nome"))
                texto.add(rotulo("Não dá para usar. " + i["erro"] if i["erro"] else i["descricao"], "erro" if i["erro"] else "sub"))
                linha.pack_start(chave, False, False, 0)
                linha.pack_start(texto, True, True, 0)
                self.lista_mods.add(linha)
            if not itens:
                self.lista_mods.add(rotulo("Nenhum mod instalado ainda.", "sub"))
            self.aviso_mods.set_text(aviso)
            self.lista_mods.show_all()
            self.pilha.set_visible_child_name("mods")

        def _escolher_mod(self, *_):
            d = Gtk.FileChooserNative(title="Escolha o .zip do mod", transient_for=self, action=Gtk.FileChooserAction.OPEN)
            filtro = Gtk.FileFilter()
            filtro.set_name("Mods em .zip")
            filtro.add_pattern("*.zip")
            d.add_filter(filtro)
            arq = d.get_filename() if d.run() == Gtk.ResponseType.ACCEPT else None
            d.destroy()
            if arq:
                try:
                    self.abrir_mods(f"{mods.instalar(arq)['nome']} instalado e ligado.")
                except (mods.ModRuim, OSError) as e:
                    self.abrir_mods(f"Não instalei: {e}")

        def _pasta_mods(self, *_):
            pasta = mods.CASA / "mods"
            pasta.mkdir(parents=True, exist_ok=True)
            Gio.AppInfo.launch_default_for_uri(pasta.as_uri(), None)

        def mostrar_erro(self, texto):
            self.erro.set_text(texto)
            self.erro.set_visible(bool(texto))

        def _ocupado(self, v):
            for b in self.botoes:
                b.set_sensitive(not v)

        # ---------- jogo ----------
        def _tela_jogo(self):
            dados = Path(op.dados)
            ger = WebKit2.WebsiteDataManager(base_data_directory=str(dados), base_cache_directory=str(dados / "cache"))
            self.web = WebKit2.WebView(web_context=WebKit2.WebContext(website_data_manager=ger))
            s = self.web.get_settings()
            s.set_enable_webgl(True)
            s.set_hardware_acceleration_policy(WebKit2.HardwareAccelerationPolicy.ALWAYS)
            self.web.connect("decide-policy", self._politica)
            self.web.connect("context-menu", lambda *_: True)
            self.web.connect("load-failed", self._falhou)
            self.web.connect("load-changed", self._carregou)
            self.web.connect("web-process-terminated", lambda *_: self.inicio("O jogo fechou de repente. Tente de novo."))
            caixa = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
            caixa.pack_start(self.web, True, True, 0)
            return caixa

        def _politica(self, web, decisao, tipo):
            """A janela só mostra a cidade escolhida: nada de outros sites nem de novas janelas."""
            if tipo == WebKit2.PolicyDecisionType.NEW_WINDOW_ACTION:
                decisao.ignore()
                return True
            if tipo == WebKit2.PolicyDecisionType.NAVIGATION_ACTION:
                uri = decisao.get_navigation_action().get_request().get_uri()
                if uri != "about:blank" and (not self.origem or not uri.startswith(self.origem + "/")):
                    decisao.ignore()
                    return True
            return False

        def _falhou(self, web, evento, uri, erro):
            if self.origem and not erro.matches(WebKit2.NetworkError.quark(), WebKit2.NetworkError.CANCELLED):
                self.inicio("Não encontrei uma cidade nesse endereço. Confira com quem convidou você.")
            return True

        def _carregou(self, web, evento):
            if evento == WebKit2.LoadEvent.COMMITTED and self.origem and web.get_uri().startswith(self.origem):
                self.chegou = True

        def _demorou(self, tentativa):
            if tentativa == self.tentativa and self.origem and not self.chegou:
                self.inicio("Esse endereço não respondeu. Confira se a cidade do seu amigo está aberta.")
            return False

        def abrir_cidade(self, rede):
            self.mostrar_erro("")
            self._ocupado(True)
            self.cidade = c = Cidade(rede, op.porta, op.mundo)
            c.ligar(lambda: GLib.idle_add(self._aberta, c, rede), lambda e: GLib.idle_add(self._nao_abriu, c, e))

        def _aberta(self, c, rede):
            if c is self.cidade:
                ends = [f"{ip}{'' if op.porta == PORTA else f':{op.porta}'} ({nome})" for ip, nome in enderecos()] if rede else []
                self._entrar(f"http://localhost:{op.porta}",
                             "Endereço para amigos: " + ", ".join(ends) if ends else
                             "Aberta para amigos, mas este computador está sem rede" if rede else "Só neste computador")

        def _nao_abriu(self, c, e):
            if c is self.cidade:
                self.cidade = None
                self.inicio(str(e) if isinstance(e, Recusada) else
                            "A cidade já está aberta em outro lugar deste computador. Feche a outra e tente de novo."
                            if isinstance(e, OSError) and e.errno == errno.EADDRINUSE else f"Não consegui abrir a cidade: {e}")

        def visitar(self):
            end = ler_endereco(self.campo.get_text())
            if not end:
                return self.mostrar_erro("Digite o endereço que seu amigo passou.")
            self.mostrar_erro("")
            self._ocupado(True)
            self.cidade = c = Cidade(origem=end)
            c.ligar(lambda: GLib.idle_add(self._visita_pronta, c, end), lambda e: GLib.idle_add(self._nao_abriu, c, e))

        def _visita_pronta(self, c, end):
            if c is self.cidade:
                self._entrar(f"http://localhost:{PORTA_VISITA}", "Na cidade de " + end.split("://")[1])

        def _entrar(self, origem, legenda):
            self.origem = origem
            self.barra.set_subtitle(legenda)
            self.b_inicio.show()
            self._ocupado(False)
            self.pilha.set_visible_child_name("jogo")
            self.chegou = False
            self.tentativa += 1
            GLib.timeout_add_seconds(12, self._demorou, self.tentativa)
            self.web.load_uri(origem + "/")
            self.web.grab_focus()

        def inicio(self, erro=""):
            self.origem = None
            self.web.load_uri("about:blank")
            if self.cidade:
                self.cidade.desligar()
                self.cidade = None
            self.barra.set_subtitle(None)
            self.b_inicio.hide()
            self._ocupado(False)
            self.pilha.set_visible_child_name("inicio")
            self.mostrar_erro(erro)

        # ---------- janela ----------
        def tela_cheia(self):
            self.cheia = not self.cheia
            (self.fullscreen if self.cheia else self.unfullscreen)()

        def _tecla(self, _, e):
            if e.keyval == Gdk.KEY_F11:
                self.tela_cheia()
                return True
            return False

        def _fechar(self, *_):
            self.origem = None
            if self.cidade:
                self.cidade.desligar()
                self.cidade = None
            return False

    class App(Gtk.Application):
        def __init__(self):
            super().__init__(application_id=ID, flags=Gio.ApplicationFlags.NON_UNIQUE if op.teste else 0)
            self.janela = None

        def do_activate(self):
            if not self.janela:
                css = Gtk.CssProvider()
                css.load_from_data(CSS)
                Gtk.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), css,
                                                         Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
                self.janela = Janela(self)
                self.janela.show_all()
            self.janela.present()

        def do_shutdown(self):
            if self.janela and self.janela.cidade:
                self.janela.cidade.desligar()
            Gtk.Application.do_shutdown(self)

    GLib.set_prgname(ID)
    GLib.set_application_name("OpenSim")
    return App()


def opcoes(args=None):
    a = argparse.ArgumentParser(description="OpenSim, simulador de vida com multiplayer")
    a.add_argument("--instalar", action="store_true", help="põe o ícone no menu de aplicativos")
    a.add_argument("--remover", action="store_true", help="tira o ícone do menu")
    a.add_argument("--mod", metavar="ARQUIVO.zip", help="instala um mod, de um .zip ou de uma pasta")
    a.add_argument("--porta", type=int, default=PORTA)
    a.add_argument("--mundo", default=str(MUNDO), help="arquivo onde a cidade é gravada")
    a.add_argument("--dados", default=str(CASA_XDG / "opensim"), help="pasta com os seus personagens")
    a.add_argument("--teste", action="store_true", help=argparse.SUPPRESS)
    return a.parse_args(args)


if __name__ == "__main__":
    op = opcoes()
    if op.instalar:
        instalar()
    elif op.remover:
        ATALHO.unlink(missing_ok=True)
        ATALHO_ANTIGA.unlink(missing_ok=True)
        print("Ícone removido do menu.")
    elif op.mod:
        try:
            print(f"{mods.instalar(op.mod)['nome']} instalado e ligado. Vale na próxima vez que a cidade abrir.")
        except mods.ModRuim as e:
            sys.exit(f"Não instalei: {e}")
    else:
        if not op.teste:
            trazer_dados()
        try:
            app = criar_app(op)
        except (ImportError, ValueError):
            sys.exit("Faltam componentes da janela. No Ubuntu, instale: python3-gi gir1.2-gtk-3.0 gir1.2-webkit2-4.1")
        sys.exit(app.run(None))
