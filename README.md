# OpenSim

Simulador de vida em 3D, multiplayer e de código aberto. Crie alguém, monte a casa, arrume um emprego, compre um carro e divida a cidade com amigos.

![A cidade vista de cima](docs/cidade.png)

![Dirigindo pela Rua das Pitangas](docs/dirigindo.png)

O projeto está no começo e precisa de gente: programação, arte 3D, animação, som, tradução, testes e ideias. Veja [como contribuir](CONTRIBUTING.md) e o [roadmap](#roadmap).

> **OpenSim é um jogo original e independente.** Não tem ligação com o OpenSimulator, também chamado de OpenSim, nem com The Sims, a Maxis ou a Electronic Arts, e não usa arquivos desses projetos. Nomes, personagens, cidade, interface, textos e música são próprios.

## Jogar

O jogo roda no **Linux**, testado no Ubuntu, e no **Windows** ([veja abaixo](#no-windows)). No Linux, precisa de Python 3.11 ou mais novo, sem pacotes extras, de uma placa de vídeo com Vulkan e do [Godot 4.8](https://github.com/godotengine/godot/releases/tag/4.8-stable), que fica dentro da pasta do projeto:

```bash
mkdir -p ferramentas/godot && cd ferramentas/godot
curl -LO https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip
unzip Godot_v4.8-stable_linux.x86_64.zip
mv Godot_v4.8-stable_linux.x86_64 godot && chmod +x godot
cd ../..
./jogar.sh
```

Na primeira vez, o Godot prepara a arte antes de a janela aparecer. Depois, a cidade leva uns 10 segundos para abrir.

Para pôr o ícone no menu de aplicativos:

```bash
python3 opensim.py --instalar
```

Em **Menu**, dentro do jogo, estão os comandos e a qualidade gráfica (leve, média ou alta). A cidade é gravada em `dados/mundo.json` a cada 30 segundos e ao fechar. Na tela inicial, **Trocar de cidade** cria outras cidades e volta para cópias de segurança, guardadas em `dados/copias` ao abrir e a cada meia hora. A ficha que liga você ao seu personagem e os seus mods ficam em `~/.local/share/opensim`.

### No Windows

Para só jogar, há um pacote pronto, sem instalar Python nem Godot: extraia o zip e abra `OpenSim.exe`. Ele é montado pelo GitHub em **Actions → Pacote para Windows**, ou no seu computador com `python pipeline/pacote_windows.py --baixar`.

Para rodar o projeto e mexer nele:

Testado no Windows 11. Precisa do [Python 3.11 ou mais novo](https://www.python.org/downloads/windows/) e do [Godot 4.8 para Windows](https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_win64.exe.zip).

1. Crie a pasta `ferramentas\godot` dentro do projeto e extraia o zip do Godot nela.
2. Renomeie `Godot_v4.8-stable_win64.exe` para `godot.exe` e `Godot_v4.8-stable_win64_console.exe` para `godot_console.exe`.
3. Dê dois cliques em `jogar.bat`. Para mexer no jogo, use `editar.bat`, que abre o projeto no editor do Godot.

O Python é procurado nas pastas de instalação comuns. Se o seu estiver em outro lugar, ponha o caminho do `python.exe` na variável `OPENSIM_PYTHON`. Os mods ficam em `.local\share\opensim\mods`, na sua pasta de usuário.

## Jogar com amigos

Quem recebe escolhe **Jogar e receber amigos** e passa o endereço que aparece no jogo. Os outros digitam esse endereço na tela inicial.

- **Na mesma casa:** vale o endereço "na mesma rede".
- **Pela internet:** use uma rede privada, como o Tailscale, ou hospede a cidade em um servidor atrás de um proxy com HTTPS. Abrir a porta direto no roteador funciona, mas sem criptografia, e qualquer pessoa com o endereço pode entrar.
- **Mods:** valem os da cidade visitada. Quem entra recebe só dados, conferidos campo a campo, e não precisa instalar nada.
- **Pelo navegador:** quem não tem o jogo pode abrir `http://ENDEREÇO:8420`, com o visual da versão antiga. Nesse caso a página vem do computador de quem recebe, então entre só na cidade de quem você confia.

- **Se a conexão cair:** o jogo tenta voltar sozinho por três minutos, sem sair da cidade.
- **Em outro computador:** no Menu, escolha **Usar em outro computador** e digite o código no outro, em **Já moro nesta cidade**. O código vale uma vez, por 10 minutos. Os dois computadores ficam com o personagem, um de cada vez.

Para deixar uma cidade sempre no ar, sem janela, basta o Python:

```bash
python3 -m servidor --rede
```

## Roadmap

A meta é ter a amplitude e a profundidade dos grandes simuladores de vida, como The Sims, com multiplayer de verdade e conteúdo todo original. **O acabamento que buscamos é o de um jogo AAA. Ainda estamos longe disso**, e a lista abaixo mostra o caminho. A ordem pode mudar; para propor algo, abra uma issue.

### Já existe

- [x] Criação de personagem: corpo, porte, pele, oito cabelos, seis roupas, acessórios e dois jeitos de ser
- [x] Cinco necessidades, humor, oito habilidades, planos do dia e vontade própria
- [x] Amizade, conversa e pedidos que o outro jogador aceita ou recusa
- [x] Cidade com 32 lotes, nove lugares públicos e sete vizinhos com casa e emprego
- [x] Sete carreiras, com turno, promoção e dois caminhos em cada uma
- [x] Seis carros para comprar, dirigir e dar carona
- [x] Reforma com paredes, portas, janelas, pisos, pintura e 42 móveis
- [x] Dia e noite, música e sons próprios
- [x] Multiplayer na mesma cidade, com o servidor conferindo as ações
- [x] Mods de móveis, ações, carros, pisos, tintas e carreiras, só com dados

### 1. Base firme

- [ ] Multiplayer testado entre computadores e redes diferentes, com reconexão automática
- [x] Pacotes prontos para baixar no Linux e no Windows, sem instalar o Godot à parte
- [ ] Testes automáticos a cada contribuição
- [ ] Recuperar o personagem ao trocar de computador, várias cidades salvas e cópias de segurança
- [ ] Expulsar, silenciar e bloquear jogadores, e senha para entrar na cidade
- [ ] Tutorial, opções de controle, tamanho de texto e modos para daltonismo
- [ ] Textos separados do código e tradução para outros idiomas

### 2. Vida e família

- [x] Fases da vida, de bebê a idoso, com envelhecimento ajustável
- [x] Famílias, parentesco, árvore genealógica, namoro, casamento e separação
- [x] Gravidez, adoção, genética e criação dos filhos
- [x] Controlar todos os moradores da casa
- [ ] Morte, luto, herança e memórias que passam entre gerações
- [ ] Personalidade profunda: mais traços, gostos, medos, sonhos e objetivos de vida
- [ ] Emoções com causa e consequência, que mudam gestos, falas e escolhas
- [ ] Relações com história: confiança, ciúme, rivalidade, reputação e fofoca
- [ ] Saúde, doenças e condicionamento físico

### 3. Casa e criação

- [x] Vários andares, escadas, porões e telhados livres
- [x] Terreno com relevo no quintal
- [x] Paredes na diagonal e curvas, piscinas, cercas e portões
- [ ] Centenas de móveis, com variações de estilo, cor e material
- [x] Desfazer e refazer, copiar cômodos e guardar casas prontas para trocar
- [ ] Editor de rosto e corpo com ajuste fino, tatuagens, maquiagem e idade
- [ ] Guarda-roupa por ocasião, com muitas peças que combinam entre si
- [x] Contas, limpeza, objetos que quebram, incêndio e roubo

### 4. Cidade viva

- [ ] Cidade maior, com bairros, centro, praia e campo, sem telas de carregamento
- [ ] Dezenas de moradores com rotina, família e vida própria, mesmo longe do jogador
- [ ] Escola, faculdade, hospital, restaurantes, comércio e eventos públicos
- [ ] Carreiras jogáveis por dentro, negócio próprio e trabalho em casa
- [ ] Trânsito completo, bicicletas, ônibus e táxi
- [ ] Clima, estações do ano, festas e feriados próprios
- [ ] Animais de estimação e fauna
- [ ] Hobbies profundos: culinária, jardinagem, pesca, música, pintura, escrita e coleções
- [ ] Viagens para outros lugares e editor de cidades

### 5. Multiplayer de verdade

- [ ] Servidores com dezenas de jogadores ao mesmo tempo
- [ ] Famílias, casas, negócios e carros compartilhados, com permissões por pessoa
- [ ] Atividades em grupo: festas, shows, jogos, encontros e projetos da cidade
- [ ] Lista de cidades, convites, amigos e chat de voz por proximidade
- [ ] Acordo claro sobre a passagem do tempo quando alguém está fora
- [ ] Biblioteca de mods, com avaliação, denúncia e atualização

### 6. Acabamento AAA

Um recurso só está pronto quando também passa por aqui:

- [ ] **Direção de arte:** guia visual único para casas, objetos, roupas e interface. Nada entra se parecer de outro jogo ou genérico
- [ ] **Personagens:** rostos expressivos, olhar que acompanha, roupa e cabelo que se movem, sem partes atravessando
- [ ] **Animação:** gestos próprios para cada ação, mãos que tocam os objetos, transições sem corte e jeito de andar por personalidade
- [ ] **Luz e materiais:** luz indireta dentro de casa, reflexos, clima e detalhes de perto
- [ ] **Som:** trilha gravada por músicos, efeitos em camadas, ambiente por lugar e uma língua falada inventada só para o jogo
- [ ] **Interface:** ícones próprios, resposta imediata, controle por teclado e gamepad, testada com jogadores
- [ ] **Texto e roteiro:** escrito e revisado por pessoas, com humor e situações que contam histórias
- [ ] **Desempenho:** 60 quadros por segundo em 1080p num computador comum, e cidade aberta em menos de 5 segundos
- [ ] **Qualidade:** sessões com jogadores a cada etapa, e nenhum erro conhecido que perca progresso

## Mods

Na tela inicial, **Mods** liga, desliga e instala mods de um `.zip`. O jogo traz um exemplo desligado, a Festa Junina. Para fazer o seu, sem programar, siga o [guia de mods](docs/mods.md).

## Desenvolver

| Pasta | O que tem |
|---|---|
| `servidor/` | as regras do jogo, em Python: cidade, necessidades, trabalho, trânsito, mods e rede |
| `jogo/` | o jogo em Godot: visual, telas, controles e som |
| `cliente/` | o catálogo de móveis, ações, carros e carreiras, e a versão antiga para navegador |
| `mods/` | mods de exemplo |
| `pipeline/` | scripts que preparam corpos, roupas, texturas e sons |
| `testes/` | testes das regras e do jogo na tela |

Testes das regras, só com Python:

```bash
python3 -m unittest testes.test_jogo testes.test_cidade_viva testes.test_mods testes.test_programa
```

Para montar o pacote de Linux, com o jogo, o servidor e o Python em uma pasta só:

```bash
python3 pipeline/pacote_linux.py
```

Na primeira vez, ele baixa uns 62 MB. O resultado é `pacotes/OpenSim-linux-x86_64.tar.xz`: quem recebe extrai e abre o `OpenSim`, sem instalar nada. A cidade do pacote fica em `~/.local/share/opensim/mundo.json`, separada da que está em `dados`.

O passo a passo está em [CONTRIBUTING.md](CONTRIBUTING.md), e as decisões técnicas, em [docs/projeto.md](docs/projeto.md).

## Licença e créditos

O código está sob a licença [MIT](LICENSE). Parte da arte vem do Poly Haven, do MakeHuman e do Quaternius, toda em CC0; os autores estão em [jogo/CREDITOS.md](jogo/CREDITOS.md).
