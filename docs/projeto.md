# Desenho do projeto

O OpenSim quer ter a amplitude de sistemas de um simulador de vida, com cidade, carros, trabalho e mods, em um jogo original, de código aberto e multiplayer. A licença, a tecnologia, os preços e as regras podem ser discutidos.

## Regras

- Conteúdo original. Nada de código, arte, texto, nomes ou interface de outros jogos.
- O servidor manda. O cliente só pede; dinheiro, posição, construção, emprego e amizade são decididos no servidor. A exceção é o volante: quem dirige calcula o movimento, para responder na hora, e o servidor aceita só o que cabe na velocidade do carro e em lugar permitido.
- Interações de contato entre jogadores pedem consentimento.
- Mods são dados, nunca código. Visitar uma cidade pelo programa não executa nada que venha dela.

## A versão no Godot

O visual da primeira versão, em WebGL, era simples demais, e o jogo passou para o Godot. O servidor em Python continua mandando em tudo; `jogo/` é um cliente novo que fala o mesmo protocolo, por isso cidade, carreiras, mods e multiplayer valem nas duas versões.

- `jogo/scripts/jogo.gd`: abre e fecha o servidor, recebe as mensagens, câmera, luz, sons e cliques. `rede.gd`: conexão. `interface.gd` e `tela.gd`: telas. `criacao.gd` e `mapa.gd`: criar personagem e mapa.
- `partes/`: abas do painel, itens de menu e o lado visual de cada sistema, um por arquivo. A base é `parte.gd`. `obra.gd`: reforma. `direcao.gd`: volante.
- `cidade.gd`, `lote.gd`, `casa.gd`, `objetos.gd`, `moveis.gd`, `verde.gd`, `carro.gd`: mundo 3D montado a partir dos dados. `malha.gd` e `materiais.gd`: base de todos. `morador.gd`: pessoas.
- `pipeline/`: scripts que geram corpos, animações, texturas e sons a partir de `arte-original/`, que fica fora do repositório.
- `servidor/fichas.py`: guarda a ficha do personagem e aproveita a da versão antiga.

## Caminhos considerados

| Caminho | A favor | Contra |
|---|---|---|
| **Motor próprio em WebGL2 + Python, em janela GTK/WebKit** (primeira versão) | Programa de computador que também aceita amigos pelo navegador | O motor 3D é nosso para manter; a janela só foi feita para Linux |
| **Godot 4, com o mesmo servidor em Python** (versão atual) | Motor maduro, visual muito melhor | Precisa baixar o Godot; quem visita também precisa do jogo |
| Navegador + Three.js | Mais recursos gráficos prontos | Uma dependência externa; dá para migrar depois trocando `gl.js` |

Para mods, a alternativa era aceitar scripts. Daria mais liberdade, mas obrigaria a isolar código de desconhecidos no computador de cada jogador.

## Onde fica cada coisa

- `cliente/catalogo/`: mapa, móveis, ações, carros, carreiras, preços e efeitos, lido pelos dois lados, com um arquivo por assunto. O servidor junta tudo em `/catalogo.json`. Um móvel novo do jogo entra aqui e ganha um modelo em `modelos.js`.
- `servidor/`
  - `mundo.py`: estado, construção, vagas e gravação. `cidade.py`: cidade inicial e a ampliação das cidades antigas
  - `vida.py`: necessidades, ações e autonomia. `carreira.py`: empregos. `transito.py`: carros e piloto automático. `caminho.py`: rotas a pé
  - `sistemas/`: regras que vivem cada uma no seu arquivo. `catalogo.py`: junta o catálogo
  - `mods.py`: conferência, instalação e junção dos mods ao catálogo. `visita.py`: ponte local para a cidade de um amigo
  - `sala.py`: jogadores conectados. `web.py`: HTTP e WebSocket. `__main__.py`: servidor sem janela
- `opensim.py`: a janela da versão antiga e a instalação dos ícones no menu.
- `cliente/js/`: a versão antiga, que também atende quem entra pelo navegador
  - `gl.js`, `malha.js`, `mat.js`: motor. `modelos.js`, `carros.js`, `gente.js`, `cidade3d.js`: arte em código
  - `principal.js`: entrada, câmera, reforma e quadro. `volante.js`: direção. `mapa.js`: mapa. `interface.js`: painéis. `som.js`: música e sons gerados

A posição dos bancos do carro e os pontos de colisão são calculados igual em `mundo.py` em `carros.js`/`volante.js` e em `carro.gd`/`direcao.gd`; mude todos juntos.

## Tempo e rede

Um segundo real é um minuto na cidade. O servidor simula 5 vezes por segundo e envia só quem mudou; o cliente preenche o movimento entre os avisos. Quem sai do jogo some da cidade com as necessidades congeladas, e o carro volta para casa.

Quando a conexão de quem já está na cidade cai, ou fica 10 segundos em silêncio, `rede.gd` tenta de novo e `_voltou`, em `jogo.gd`, refaz o que pode ter mudado. Cada entrada recebe uma marca, `vez`. A volta automática manda a sua, e o servidor a recusa se o personagem já entrou por outro computador, para os dois não ficarem se derrubando. `python3 -m testes.queda` abre uma cidade cuja conexão cai quando se pede.

O personagem passa para outro computador por um código curto, de `sistemas/mudanca.py`. O código fica só na memória, vale uma vez e leva a mesma ficha.

`PROTOCOLO`, em `servir.py`, muda quando cliente e servidor deixam de se entender. `VERSAO`, em `mundo.py`, muda só se a organização geral do arquivo da cidade mudar.

## Como acrescentar um sistema

Um recurso novo não precisa mexer em `sala.py`, `vida.py`, `mundo.py`, `jogo.gd` nem `interface.gd`. São dois arquivos, encontrados sozinhos:

1. **`servidor/sistemas/contas.py`**, com uma classe que herda de `Sistema` e tem `nome = "contas"`. Implemente só o que precisar:

   | Quero | Uso |
   |---|---|
   | Guardar algo na cidade | `gravar()` e `abrir(dados, versao)` |
   | Atender a um pedido do jogador | `pedidos = {"pagar": "pagar"}` e o método `pagar(m, p)`, que confere tudo e recusa com `Erro` |
   | Rodar com o tempo | `passo(dt, minutos)` para a cidade e `viver(m, dt, minutos)` para cada morador |
   | Uma tarefa na fila do morador | `tarefas`, `pode`, `tarefa` e `soltar` |
   | Recusar ou reagir ao uso de um objeto | `pode_usar(m, o, acao)` e `usou(m, o, acao)` |
   | Dar uma ideia a quem está sem ordens | `vontade(m)`, que devolve a ação e o id do objeto |
   | Saber que uma casa mudou | `construiu(m, lote, antes, depois)` |
   | Mostrar algo só ao jogador | `painel(m)`, que chega em `eu.sis.contas` |
   | Mostrar algo a todos | `publico()` para quem entra e `contar(dados)` quando muda |

2. **`jogo/scripts/partes/contas.gd`**, que começa com `extends Parte` e define `sistema = "contas"`. Pode ter uma aba, itens nos menus, uma tecla e reagir a `entrou`, `recebeu` e `eu_mudou`.

Se dois sistemas usarem o mesmo nome, pedido ou tarefa, o servidor avisa ao abrir.

## A família

Cada jogador tem um personagem com ficha e pode trazer outros para morar com ele, até 8 pessoas por casa. Esses parentes não têm ficha: guardam em `dono` o id do personagem do jogador e só ficam na cidade enquanto ele está conectado.

- Um jogador controla uma pessoa por vez. `Sala.controle` diz quem, e `m.guiado` marca essa pessoa. As outras (`m.solto`) seguem a própria vontade.
- Pedidos valem para a pessoa controlada. Avisos e convites das outras chegam ao jogador com o nome delas.
- `Mundo.familia(m)` lista todos do mesmo jogador, e `m.mao` diz a quem alguém responde. Use os dois em vez de comparar ids.
- Contato entre pessoas do mesmo jogador não pede licença. De outro jogador, pede, mesmo que a pessoa esteja vivendo sozinha.

## Andares e paredes tortas

- **Andar:** vai de -1, o porão, a 2. Cada andar é uma faixa da mesma grade: nas paredes, nos pisos, nos caminhos e em `Morador.quadrado()`, o andar vem somado em z, como `z + FAIXA * andar`. Objetos e pessoas guardam o z real e o campo `andar`. Para o quadrado de um objeto, use `o.canto`, `o.quadrados()` ou, na escada, `o.ocupa()`; para saber o andar de um z, `z // FAIXA`.
- **Distância:** duas pessoas só estão perto se o `andar` for o mesmo. Fora do térreo, só existe chão onde há piso: use `Mundo.existe(q)`.
- **Escada:** `Mundo.saltos` liga as duas pontas, e a busca de caminho passa por ali. `conferir_andares`, no fim de cada obra, recusa piso sem apoio e gente presa.
- **Paredes tortas:** `formas.py` descreve diagonais e curvas. Elas tomam o quadrado inteiro (`MURO`, em `Mundo.bloq`), e `lote.gd` tem as mesmas contas.
- **Relevo:** `Lote.relevo` guarda a altura de cada canto de quadrado, em degraus de 25 cm. `relevo.py` faz a conta da encosta, e `conferir_relevo` recusa obra que deixe a casa, um móvel ou a calçada fora do plano. Árvores e arbustos (`"ladeira": true` no catálogo) acompanham o terreno. O servidor não usa a altura para mais nada: quem anda sobe e desce só no desenho, por `Lote.morro()`.
- **No jogo:** cada andar fora do térreo é um `Lote` filho, com os dados já sem a soma. `jogo.andar_visto` diz qual aparece.

## As fases da vida

Cada morador tem uma `fase`: `bebe`, `crianca`, `adolescente`, `jovem`, `adulto` ou `idoso`. As regras estão em `servidor/sistemas/idade.py`: a duração em dias da cidade (`FASES`), a velocidade escolhida por jogador para a própria família (`RITMOS`) e o que cada idade pode fazer (`permite`). A última fase não termina, pois a morte é outra etapa.

- Cidades de antes desta etapa abrem com todos jovens e o envelhecimento desligado. Os vizinhos não envelhecem.
- Um sistema pode proibir algo a alguém com `permite(m, tipo, acao, alvo)`. `nasceu(m, dados)` avisa que uma pessoa está sendo criada.
- Em `sociais.json`, `so_fase` diz com quem a interação vale, dentro da família, e `nec_alvo` diz o que a outra pessoa ganha.
- `Morador.escala` compara o quadril com o de um adulto. Use para acertar alturas de assento, etiqueta e passo.
- Os corpos das outras idades saem de `pipeline/corpos.py`, na tabela `IDADES`. Os três portes valem para jovem e adulto.

## Laços

Parentesco, namoro, casamento e separação ficam em `servidor/sistemas/lacos.py`, e a aba, os menus e a árvore em `jogo/scripts/partes/lacos.gd`.

- Só se guarda quem são os pais de cada um. Avós, irmãos, tios e primos saem dessa conta. Um número negativo em `pais` é alguém de quem só se sabe que existiu, e serve para dois irmãos sem pais na cidade.
- Romance é só entre jovens, adultos e idosos que não são parentes, nem por casamento de um dos pais. `Lacos.permite` recusa no pedido, no começo e no fim da interação. Não afrouxe essa regra.
- Em `sociais.json`, `romance` diz em que estado do casal a interação vale (`estado`, em que `""` é sem compromisso), o romance mínimo (`min`), quanto rende (`mais`) e em que estado o casal fica (`vira`).
- Cada pessoa tem um compromisso por vez. Interação romântica com a pessoa de outro jogador sempre pede licença.
- Um sistema pode reagir ao fim de uma interação com `fez` e sugerir o que alguém sozinho quer fazer com `vontades`.

## Filhos

Gravidez, nascimento, adoção, herança e criação ficam em `servidor/sistemas/filhos.py` e `jogo/scripts/partes/filhos.gd`.

- `ter_bebe` só vale entre adultos em um compromisso. Quem espera é a pessoa de corpo feminino ou, se forem duas, quem pediu. Casais sem corpo feminino e idosos adotam.
- A gravidez dura `DURA` dias da cidade, e a vaga do bebê na casa já fica guardada. Se a família não está na cidade, o nascimento espera.
- `herdar` monta a aparência e o jeito. Em `genes`, a aparência guarda, para cada feição de `Rosto.FEICOES`, o número da pessoa de quem ela veio, e por isso netos podem puxar os avós. Mudou a quantidade ou a ordem de `Rosto.FEICOES`? Mude também `FEICOES` em `mundo.py` e pense nas cidades salvas.
- `cuidado` vai de 0 a 1, segue o humor da criança e sobe com o carinho dos mais velhos (`CARINHO`). Ao passar de fase, quem foi bem cuidado melhora no que mais praticou.
- A barriga é feita em `barriga.gd`, empurrando a malha do corpo e da roupa. `Morador.barriga` vai de 0 a 3; para mudar, vista a pessoa de novo.
- Um sistema pode reagir a uma mudança de fase com `cresceu`.

## A cidade salva

Cada sistema grava a sua parte, com a sua `versao`. Mudou o formato? Aumente a `versao` e faça `abrir` aceitar também a antiga. Lotes, objetos, moradores e carros têm versões próprias em `FORMATOS`, com a conversão em `CONVERSORES`.

Antes de converter, o jogo guarda uma cópia da cidade ao lado da original. Uma cidade mais nova que o jogo é recusada sem ser alterada, e a parte de um sistema que esta cópia não tem é mantida como está.

Objetos e moradores dizem em que `andar` estão; 0 é o térreo.
