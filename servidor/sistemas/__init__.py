"""Sistemas do jogo: cada arquivo desta pasta acrescenta regras sem mudar sala.py, vida.py ou mundo.py.

Para criar um, ponha aqui um arquivo com uma classe que herda de Sistema. Ele é encontrado sozinho. O guia está em
docs/projeto.md, e reforma.py é um exemplo pequeno.
"""
import importlib
import pkgutil


class Sistema:
    nome = ""                  # apelido único, usado na cidade salva e nas mensagens
    versao = 1                 # muda quando o formato de gravar() muda; abrir() converte o antigo
    pedidos = {}               # mensagem do jogador -> nome do método, chamado com (morador, pedido)
    tarefas = {}               # tipo de tarefa da fila -> {"nome", "icone"}

    def __init__(self, mundo):
        self.w = mundo
        self.v = None          # a Vida, disponível a partir de ligar()

    # ---------- cidade salva ----------
    def abrir(self, dados, versao):
        """Recebe o que gravar() devolveu, na versão em que foi gravado. Não roda em cidade sem esta parte."""

    def gravar(self):
        """Dados em formato JSON, ou None se não há nada para guardar."""
        return None

    def nasceu(self, m, dados, quem=None):
        """Alguém está sendo criado com esses dados e ainda não entrou na cidade. quem é a pessoa que o jogador
        controlava ao trazer um familiar. Recusa com Erro."""

    # ---------- simulação ----------
    def ligar(self, vida):
        self.v = vida

    def passo(self, dt, minutos):
        """Uma vez por passo da cidade."""

    def viver(self, m, dt, minutos):
        """Uma vez por passo para cada morador presente."""

    def permite(self, m, tipo, acao=None, alvo=None):
        """Recusa com Erro algo que m não pode fazer. tipo é o da tarefa, ou "construir", "carro" e "emprego"."""

    def fez(self, m, acao, alvo, certo):
        """m terminou uma interação com alvo; certo é False se ela não agradou."""

    def cresceu(self, m):
        """m passou para outra fase da vida, que já está em m.fase."""

    def vontades(self, m):
        """O que m, vivendo sozinho, pode querer fazer: lista de (valor, tipo, ação, id do alvo)."""
        return []

    def pode(self, m, t):
        """Confere uma tarefa antes de ela entrar na fila. Recusa com Erro."""

    def tarefa(self, m, t, dt, minutos):
        """Avança uma tarefa de um dos tipos em "tarefas"."""

    def soltar(self, m, t):
        """Desfaz uma tarefa deste sistema que terminou ou foi cancelada."""

    def construiu(self, m, lote, antes, depois):
        """Um morador mudou a casa. antes e depois vêm de Mundo.retrato()."""

    def pode_usar(self, m, o, acao):
        """Confere o uso de um objeto. Recusa com Erro."""

    def usou(self, m, o, acao):
        """Um morador terminou de usar um objeto."""

    def vontade(self, m):
        """Alguém sem ordens procura o que fazer. Devolve (ação, id do objeto) para passar na frente, ou None."""

    # ---------- jogadores ----------
    def chegou(self, m):
        """O jogador entrou na cidade."""

    def saiu(self, m):
        """O jogador saiu da cidade."""

    def painel(self, m):
        """Dados que só este jogador recebe, em eu.sis[nome]. None para nada."""
        return None

    def publico(self):
        """Estado que quem entra na cidade recebe. Mudanças depois disso vão por self.contar()."""
        return None

    def contar(self, dados, m=None):
        """Manda ["sis", nome, dados] para um morador ou, sem ele, para todos."""
        self.v.eventos.append((m.id if m else None, ["sis", self.nome, dados]))


def classes():
    r = {}
    for i in sorted(pkgutil.iter_modules(__path__), key=lambda i: i.name):
        mod = importlib.import_module(f"{__name__}.{i.name}")
        for c in vars(mod).values():
            if isinstance(c, type) and issubclass(c, Sistema) and c.__module__ == mod.__name__ and c.nome:
                if c.nome in r:
                    raise ValueError(f"dois sistemas chamados {c.nome!r}")
                r[c.nome] = c
    return r


def criar(mundo):
    return {n: c(mundo) for n, c in classes().items()}


def rotas(sistemas, campo):
    """Junta "pedidos" ou "tarefas" de todos: chave -> sistema dono."""
    r = {}
    for s in sistemas.values():
        for k in getattr(s, campo):
            if k in r:
                raise ValueError(f"{s.nome} e {r[k].nome} usam o mesmo nome em {campo}: {k!r}")
            r[k] = s
    return r
