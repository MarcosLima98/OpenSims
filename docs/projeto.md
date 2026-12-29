# Desenho do projeto

O OpenSim quer ter a amplitude de sistemas de um simulador de vida, com cidade, carros, trabalho e mods, em um jogo original, de código aberto e multiplayer. A licença, a tecnologia, os preços e as regras podem ser discutidos.

## Regras

- Conteúdo original. Nada de código, arte, texto, nomes ou interface de outros jogos.
- O servidor manda. O cliente só pede; dinheiro, posição, construção, emprego e amizade são decididos no servidor. A exceção é o volante: quem dirige calcula o movimento, para responder na hora, e o servidor aceita só o que cabe na velocidade do carro e em lugar permitido.
- Interações de contato entre jogadores pedem consentimento.
- Mods são dados, nunca código. Visitar uma cidade pelo programa não executa nada que venha dela.

## A versão no Godot

O visual da primeira versão, em WebGL, era simples demais, e o jogo passou para o Godot. O servidor em Python continua mandando em tudo; `jogo/` é um cliente novo que fala o mesmo protocolo, por isso cidade, carreiras, mods e multiplayer valem nas duas versões.

- `jogo/scripts/jogo.gd`: abre e fecha o servidor, recebe as mensagens, câmera, luz, sons e cliques. `rede.gd`: conexão. `interface.gd` e `tela.gd`: telas. `obra.gd`: reforma. `direcao.gd`: volante.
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

- `cliente/catalogo.json`: mapa, móveis, ações, carros, carreiras, preços e efeitos, lido pelos dois lados. Um móvel novo do jogo entra aqui e ganha um modelo em `modelos.js`.
- `servidor/`
  - `mundo.py`: estado, construção, vagas e gravação. `cidade.py`: cidade inicial e a ampliação das cidades antigas
  - `vida.py`: necessidades, ações e autonomia. `carreira.py`: empregos. `transito.py`: carros e piloto automático. `caminho.py`: rotas a pé
  - `mods.py`: conferência, instalação e junção dos mods ao catálogo. `visita.py`: ponte local para a cidade de um amigo
  - `sala.py`: jogadores conectados. `web.py`: HTTP e WebSocket. `__main__.py`: servidor sem janela
- `opensim.py`: a janela da versão antiga e a instalação dos ícones no menu.
- `cliente/js/`: a versão antiga, que também atende quem entra pelo navegador
  - `gl.js`, `malha.js`, `mat.js`: motor. `modelos.js`, `carros.js`, `gente.js`, `cidade3d.js`: arte em código
  - `principal.js`: entrada, câmera, reforma e quadro. `volante.js`: direção. `mapa.js`: mapa. `interface.js`: painéis. `som.js`: música e sons gerados

A posição dos bancos do carro e os pontos de colisão são calculados igual em `mundo.py` em `carros.js`/`volante.js` e em `carro.gd`/`direcao.gd`; mude todos juntos.

## Tempo e rede

Um segundo real é um minuto na cidade. O servidor simula 5 vezes por segundo e envia só quem mudou; o cliente preenche o movimento entre os avisos. Quem sai do jogo some da cidade com as necessidades congeladas, e o carro volta para casa.

`PROTOCOLO`, em `servir.py`, muda quando cliente e servidor deixam de se entender. `VERSAO`, em `mundo.py`, muda quando o arquivo da cidade precisa ser convertido.
