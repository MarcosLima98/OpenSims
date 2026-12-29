# Quem faz o quê

O [roadmap](../README.md#roadmap) inteiro, dividido entre duas pessoas, cada uma com o seu Claude. Cada frente avança um bloco grande por vez, com várias etapas seguidas, sem esperar a outra. Os dois podem mudar este arquivo; combinem antes.

## As duas frentes

| | Frente Casa | Frente Gente |
|---|---|---|
| Quem | quem usa Windows | quem usa Linux |
| Cuida de | construção, móveis, cidade, trabalho, trânsito, clima e mods | moradores, família, emoções, aparência e conexão entre jogadores |
| Servidor | `cidade.py`, `caminho.py`, `transito.py`, `carreira.py`, `mods.py` e a construção em `mundo.py` | `vida.py`, `sala.py`, `web.py`, `visita.py`, `fichas.py` |
| Jogo | `obra.gd`, `casa.gd`, `lote.gd`, `cidade.gd`, `rua.gd`, `verde.gd`, `objetos.gd`, `moveis.gd`, `carro.gd`, `direcao.gd` | `morador.gd`, `pessoa.gd`, `rede.gd` |
| Arte | casas, móveis, carros, animais e materiais | corpos, roupas, cabelos e animações |

## Bloco 0: os encaixes

É o que permite trabalhar em paralelo depois. **Uma pessoa só faz, e a outra espera.** Como mexe nos arquivos que todos usam, qualquer trabalho paralelo aqui daria conflito.

1. Enviar o ramo `rodar-no-windows`, conferir no Linux e aceitar.
2. Testes automáticos no GitHub, em Linux e Windows, a cada pull request.
3. **Cidade salva em partes.** Cada sistema grava a sua parte, com a sua própria versão. Assim as duas frentes mudam o que salvam sem quebrar a da outra.
4. **Pedidos e regras em arquivos próprios.** Um sistema novo se registra sozinho, sem aumentar `sala.py`, `vida.py` e `mundo.py`.
5. **Painéis e menus em arquivos próprios.** `jogo.gd` e `interface.gd` são divididos, com uma tela por arquivo.
6. **Catálogo dividido** em um arquivo por assunto: móveis, ações, carros, carreiras.
7. **Andar previsto.** Pessoas e objetos passam a dizer em que andar estão, na cidade salva e nas mensagens, mesmo que por enquanto só exista o térreo. Os caminhos entre andares ficam com a etapa de vários andares da Casa.

Os textos continuam em português no código: o Godot usa a própria frase como chave da tradução, que fica no Bloco 4.

Como usar os encaixes está em [projeto.md](projeto.md#como-acrescentar-um-sistema).

O jogo não muda para quem joga, e as cidades já salvas continuam abrindo. O bloco termina quando os testes passam nos dois sistemas e vocês jogam juntos, cada um no seu computador.

## Blocos 1 a 4: ao mesmo tempo

As etapas de cada bloco seguem a ordem da lista.

### Bloco 1

| Casa: construir de verdade | Gente: família e gerações |
|---|---|
| Desfazer e refazer, copiar cômodos, guardar e trocar casas prontas | Controlar todos os moradores da casa |
| Vários andares, escadas, porões, telhados livres e relevo | Fases da vida, de bebê a idoso |
| Paredes na diagonal e curvas, piscinas, cercas e portões | Parentesco, árvore genealógica, namoro, casamento e separação |
| Móveis com variações de estilo, cor e material | Gravidez, adoção, genética e criação dos filhos |
| Contas, limpeza, consertos, incêndio e roubo | Morte, luto, herança e memórias |
| Várias cidades salvas e cópias de segurança | Reconexão automática e personagem em outro computador |
| Pacote pronto para Windows | Pacote pronto para Linux |

### Bloco 2

| Casa: cidade viva | Gente: cabeça e coração |
|---|---|
| Cidade maior, com bairros, centro, praia e campo | Personalidade profunda: gostos, medos, sonhos |
| Escola, faculdade, hospital, restaurantes e comércio | Emoções com causa e consequência |
| Carreiras jogáveis por dentro, negócio próprio e trabalho em casa | Relações com história: ciúme, rivalidade, reputação e fofoca |
| Clima, estações, festas e feriados | Saúde, doenças e condicionamento físico |
| Trânsito completo, bicicletas, ônibus e táxi | Dezenas de moradores com rotina e família próprias |
| Hobbies profundos | Editor de rosto e corpo, e guarda-roupa por ocasião |

### Bloco 3

| Casa: mundo aberto | Gente: multiplayer de verdade |
|---|---|
| Animais de estimação e fauna | Senha, expulsar, silenciar e bloquear |
| Viagens e editor de cidades | Servidores com dezenas de jogadores |
| Atividades em grupo: festas, shows e eventos | Famílias, casas, negócios e carros compartilhados, com permissões |
| Biblioteca de mods, com avaliação, denúncia e atualização | Lista de cidades, convites, amigos e voz por proximidade |
| Tutorial, controles, tamanho de texto e daltonismo | Acordo sobre a passagem do tempo quando alguém está fora |

**Antes de abrir uma cidade a desconhecidos**, a primeira etapa de Gente no Bloco 3 precisa estar pronta.

### Bloco 4: acabamento

Cada frente já cuida do acabamento do que faz nos blocos anteriores. Este bloco fecha o que falta para o nível AAA.

| Casa | Gente |
|---|---|
| Luz indireta, reflexos, materiais e detalhes de perto | Rostos expressivos e olhar que acompanha |
| Visual da interface, ícones próprios e gamepad | Roupa e cabelo que se movem, sem partes atravessando |
| Efeitos sonoros e ambiente de cada lugar | Gestos para cada ação, mãos que tocam os objetos e jeito de andar |
| Lugar da trilha no jogo | Língua inventada e falas dos moradores |
| Desempenho dos gráficos e abertura da cidade em menos de 5 segundos | Desempenho do servidor e da conexão |
| Roteiro e tradução dos textos da Casa | Roteiro e tradução dos textos da Gente |

**Dos dois:** o guia visual, que precisa ficar pronto antes do Bloco 1 para tudo combinar, e as sessões com jogadores no fim de cada bloco.

**Precisa de pessoas:** a trilha gravada por músicos, a revisão dos textos e das traduções, a direção de arte e os testes com jogadores. Código sozinho não chega lá.

## Como avançar rápido sem quebrar

1. **Um ramo por etapa, várias etapas seguidas.** Não guarde o bloco inteiro em um ramo só: quanto mais tempo separado, mais difícil juntar.
2. **Entre uma etapa e outra**, traga o `main` novo e rode os testes.
3. **Só mexeu na sua frente e os testes automáticos passaram?** Pode aceitar o próprio pull request e seguir.
4. **Mexeu em algo da outra frente ou na lista abaixo?** A outra pessoa confere antes.
5. **Precisa de algo da outra frente**, como um berço para o bebê? Abra uma issue no GitHub, use algo provisório e continue.
6. **No fim de cada bloco, os dois param**, jogam juntos e corrigem o que falhar. O próximo bloco só começa depois disso.

Uma etapa está pronta quando funciona no jogo aberto, funciona com dois jogadores, tem teste e não estraga cidades já salvas.

## Arquivos que pedem cuidado

| Arquivo | Combinado |
|---|---|
| `jogo/scripts/jogo.gd`, `interface.gd` e `servidor/mundo.py` | Recurso novo vai em `servidor/sistemas` e `jogo/scripts/partes`. Não reformate. |
| O andar das pessoas em `vida.py` | A Casa muda ao fazer andares e escadas. A Gente evita `_andar` e `_tracar` até essa etapa entrar no `main`. |
| Formato da parte salva por cada sistema | Só a frente dona muda, sempre com conversão das cidades antigas e teste. |
| `PROTOCOLO`, em `servir.py` | Avise antes: quem não atualizar não entra na cidade do outro. |
| `jogo/project.godot` | O editor do Godot reescreve este arquivo sozinho. Só envie se você mudou uma configuração de propósito. |
| Modelos, imagens e sons | O Git não junta duas versões. Uma pessoa por arquivo. |
