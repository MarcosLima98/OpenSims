# Guia visual

> **Proposta.** Só vale depois que as duas pessoas aprovarem.
>
> - [ ] Marcos (Gente)
> - [ ] vndz0r (Casa)

Este guia existe para que uma casa feita por uma frente e um morador feito pela outra pareçam do mesmo jogo. Ele diz o que buscamos, com valores para copiar, e o que recusar.

Os itens marcados com **testado** foram vistos no jogo aberto, em uma cópia separada. Os demais são metas, ainda sem prova em imagem. Nada disto foi aplicado ao jogo.

## A ideia

**A riqueza visual do The Sims 3, em uma cidade brasileira.** Queremos a mesma sensação de abrir a cidade e ter vontade de morar nela: verde cheio, céu colorido, jardim florido, casa mobiliada e gente expressiva. O lugar, as formas e os personagens são nossos.

![Bairro hoje e na proposta](guia/bairro.jpg)

### O que aprendemos com o The Sims 3

Estudamos as [capturas oficiais na Steam](https://store.steampowered.com/app/47890/The_Sims_3/) e as [vistas da cidade na The Sims Wiki](https://sims.fandom.com/wiki/Sunset_Valley). As imagens são da EA: use os links e não ponha cópias no repositório.

| O que se vê lá | Como fazemos aqui |
|---|---|
| Verde cheio, com árvores em grupos e morros baixos | Grama viva, mata em volta da cidade e morros que deixam ver o céu |
| Céu de pêssego a lavanda no fim da tarde | O mesmo calor sobre cal e telha de barro |
| Noite azul-violeta, com lâmpadas quentes | Luar violeta e luz amarela em janela, varanda e poste |
| Jardins com muitas flores juntas | Canteiros ao pé da parede, com hibisco, ixora, lantana e manacá |
| Cômodos cheios, com estampa, madeira escura, quadro e cortina | Taco, cobogó, ladrilho hidráulico, chita, palhinha e planta |
| Corpo realista, pele lisa, roupa colorida e gesto exagerado | O mesmo equilíbrio, com gente e roupa daqui |
| Câmera livre, da cidade inteira até a mesa | Tudo precisa funcionar de longe e de perto |

### O que não trazemos

Inspiração é o clima, a luz, a densidade e a leitura. **Nunca** o que identifica o jogo deles:

- o cristal verde sobre a cabeça, o logotipo, os ícones e o desenho dos painéis;
- móveis, casas, roupas, cabelos ou personagens refeitos a partir de uma imagem;
- nomes, textos, sons, língua falada e o mapa da cidade;
- modelos, texturas ou qualquer arquivo tirado do jogo.

Se alguém reconhecer a peça de lá, ela sai.

## Cores

![Quadro de cores](guia/cores.png)

- **Cor cheia, com descanso.** Grama, flor, tecido e roupa têm cor viva. Cal, madeira e calçada dão o respiro.
- **Creme, barro e jade são a marca.** Mostarda, anil e pitanga acompanham.
- **Um cômodo tem três cores:** a da parede, a do estofado e a de detalhe. Hoje sofá, cama, abajur e geladeira nascem todos em barro.
- **Telhados variam** em três tons, para o bairro não parecer carimbado: `#ffffff`, `#dcb8a2` e `#b99a8c` sobre a textura de telha (testado).
- **Nada de preto ou branco puros.** O mais escuro é `#202224` e o mais claro, `#faf5ea`.
- Cor nova entra neste quadro antes de entrar no jogo.

| Tintas de parede (testado) | Hoje | Proposta |
|---|---|---|
| Cal | `#f3e6cc` | `#f1e6cf` |
| Barro rosado | `#e8a87c` | `#e0a080` |
| Jade claro | `#7fb7a6` | `#84b8a2` |
| Goiaba | `#d96c5f` | `#c9685a` |
| Anil | `#8fa9d0` | `#86a2cc` |
| Ocre | `#e9c25b` | `#e4bf62` |

Por dentro, a parede hoje fica quase branca: o jogo mistura 55% de creme na tinta. A proposta mistura 25%, e a cor escolhida aparece (testado).

As casas guardam o número da tinta, não a cor. Trocar esta lista muda também as casas já pintadas, inclusive nas cidades salvas.

## Luz

![Rua às 10h, 17h e 21h, hoje e na proposta](guia/luz.jpg)

- **Manhã:** clara, com céu azul, sombra nítida e distância azulada.
- **Fim da tarde:** sol dourado e baixo, céu de pêssego a lavanda. É a nossa hora de foto.
- **Noite:** azul-violeta e legível, nunca verde nem preta. A luz quente mostra onde tem gente.

| Ajuste (testado) | Hoje | Proposta | Onde |
|---|---|---|---|
| Densidade da névoa | 0,0005 | 0,0008 | `jogo.gd` |
| Névoa com a cor do céu | 0 | 0,35 | `jogo.gd` |
| Cor da névoa: dia, tarde, noite | `#e3dcc6`, `#e8b48c`, `#1b2438` | `#c6d2e4`, `#e6b8ae`, `#2b2858` | `jogo.gd` |
| Alto do céu: dia, tarde, noite | `#2a62a8`, igual, `#0a1226` | `#2f66b4`, `#5a5fae`, `#16133f` | `jogo.gd` |
| Meio do céu: dia, tarde, noite | `#80b3d6`, `#b89aa8`, `#16203c` | `#86b6e0`, `#b7a2d2`, `#2a2560` | `jogo.gd` |
| Horizonte: dia, tarde, noite | `#eddec0`, `#f2a878`, `#2a3352` | `#dfe3ec`, `#f8bf94`, `#4a4080` | `jogo.gd` |
| Cor da lua | `#9fb6e0` | `#9a9ae6` | `jogo.gd` |
| Luz ambiente da noite | `#7f92c4` | `#7470c0` | `jogo.gd` |
| Grama clara, escura e seca | `#617533`, `#334c1c`, `#94874c` | `#618038`, `#305221`, `#808547` | `chao.gdshader` |
| Lâmina de grama, base e ponta | `#3d5220`, `#8ba048` | `#3a5a28`, `#84a850` | `verde.gd` |
| Morros | `#71844a` | `#5f8560` | `materiais.gd` |

## Cidade e casas

![A cidade ao longe, às 10h e às 17h](guia/cidade.jpg)

- **Morros baixos e largos,** com o céu sempre à vista, e mata entre eles e as casas (testado). O morro liso ainda precisa de árvores.
- **Árvores em grupos,** com tamanhos e verdes diferentes. Uma sozinha, só se for especial, como um ipê.
- **Rua:** a calçada de pedrinhas com ramos é nossa marca. O desenho é próprio; não use a onda de Copacabana.

![Casa da tela inicial, com varanda, cobogó e porta jade](guia/casa-modelo.jpg)

A casa da tela inicial é a nossa referência de arquitetura. As da cidade ainda são caixas. Para mudar isso, **toda fachada tem quatro partes:**

- **Barrado** (testado): faixa de 72 cm na base, na cor da parede mais escura e puxada para o barro.
- **Moldura de cal** (testado): 13 cm em volta de portas e janelas, em `#f4ecdc`.
- **Canteiro florido** (testado): ao pé da parede, com cores misturadas e algumas falhas.
- **Um gesto próprio:** varanda, cobogó, platibanda, toldo, portão de ferro, azulejo ou trepadeira. Casas vizinhas não repetem o mesmo gesto e a mesma cor.

**Medidas:** parede de 2,60 m, porta de 2,10 m, beiral de 60 cm. A varanda tem pelo menos 1,50 m, para caber uma rede.

**Quintal nunca é só grama.** Pelo menos três destes: caminho, canteiro, árvore, varal, muro baixo, vaso, banco, churrasqueira, bicicleta.

## Por dentro de casa

![A mesma casa hoje e mobiliada, de dia e à noite](guia/interior.jpg)

Os móveis da direita já existem no jogo (testado). Os quadros e as cortinas foram postos só para a foto.

- **Cômodo vivido:** cada um tem tapete, cortina, algo na parede, planta e pelo menos um objeto pequeno sobre um móvel.
- **Nada de parede vazia** com mais de 2 m.
- **Estampa em uma ou duas peças:** tapete, almofada, cortina ou papel de parede. Chita, xadrez, listra e ladrilho hidráulico.
- **Madeira média e escura** contra parede colorida.
- **Luz em camadas:** abajur e luminária acesos à noite, com sombra no canto.

As casas dos vizinhos e as casas prontas devem nascer assim.

## Objetos e materiais

- **Quina nunca viva.** Borda de 3 a 8 mm em madeira e metal, mais em estofado.
- **Escala real, em metros.** O que a mão toca, como puxador, alça e botão, pode ser até 15% maior.
- **Silhueta clara.** De cima, dá para saber o que é sem ler o nome.
- **Cada material se comporta como é.** Cal e tecido são foscos. Madeira tem brilho baixo. Esmalte e azulejo refletem. Latão é o nosso metal de detalhe.
- **Estilos daqui:** anos 1950 e 60 com pé palito, casa de vó, feira, boteco e moderno simples.
- **Veio e trama no tamanho certo.** A textura segue o comprimento da peça e não estica.

Use primeiro os materiais de `materiais.gd`. Um novo entra ali, com nome.

## Moradores

![Moradores hoje e na proposta](guia/moradores.jpg)

**O alvo é o equilíbrio do The Sims 3:** corpo de gente, pele lisa, rosto simpático e emoção que se lê de longe. Nem boneco, nem fotografia.

Na foto da proposta, mudamos só os gestos e a direção do corpo, com animações que o jogo já tem (testado). Isso sozinho já dá vida ao grupo, mas os rostos continuam muito longe da meta. O sorriso que existe hoje quase não aparece. O que falta, em ordem de prioridade para a frente Gente:

1. **Rosto expressivo.** Repouso com sorriso de leve, olhar que muda de alvo e emoções exageradas na medida certa.
2. **Gesto grande.** Quem conversa usa as mãos, inclina o corpo e reage ao outro.
3. **Cabelo com fios soltos.** Hoje parece capacete.
4. **Pele que não estoura.** Os tons claros viram quase branco ao sol. Baixar o contraste da textura não bastou; é preciso rever a cor e o brilho da pele, com os seis tons lado a lado, às 10h, às 17h e às 21h.
5. **Feições variadas.** Nariz, boca, queixo e olhos diferentes, e não o mesmo rosto com outra pele.
6. **Corpo que atravessa a roupa,** como na lateral do macacão.
7. **Guarda-roupa colorido,** com estampa, chinelo, tênis e sandália. Hoje todos usam o mesmo sapato.

**Diversidade é o ponto de partida.** Tons de pele, cabelos, idades e corpos variados entre os vizinhos, sem ligar aparência a emprego, renda ou personalidade.

**Bebês e crianças** têm proporções próprias. Não são adultos encolhidos.

## Movimento

- Todo gesto tem preparo, ação e descanso. A troca entre dois gestos leva de 0,2 a 0,35 s.
- A mão encosta no que usa. Se não encostar, o gesto não está pronto.
- Painéis abrem em até 0,2 s, sem quicar. Quem joga nunca espera uma animação para clicar.

## Interface

O The Sims 3 ensina a organizar: **o morador, o que ele sente e o que fará em seguida ficam sempre à vista, e o centro da tela fica livre.** O desenho é nosso: papel creme, cantos redondos e folhas que se enchem conforme as necessidades.

| Uso | Valor |
|---|---|
| Fundo dos cartões | Papel `#fbf5e8` |
| Texto | Tinta `#22443c` |
| Texto de apoio | `#5f6b60`, no lugar de `#7a8478` |
| Botão comum | Areia `#ece1c8` com texto Tinta |
| Escolhido ou ligado | Jade `#3f7467` com texto Papel |
| Ação principal, uma por tela | Barro `#a4462e` com texto Papel, no lugar de `#b9553a` |
| Atenção | Mostarda `#d8a23f`, só em forma, nunca em texto sobre papel |
| Cantos | 20 no cartão, 10 no botão |
| Espaços | 4, 8, 12, 16, 24 |
| Tamanhos de letra | 13, 15, 18, 22 e 32. Nada abaixo de 13 |

- **Contraste:** as duas trocas acima corrigem a leitura. Sobre papel, o texto de apoio passa de 3,6 para 5,1, e o barro, de 4,4 para 5,5. O mínimo para texto comum é 4,5. Sobre areia, use Tinta.
- **Cor nunca fala sozinha.** Todo aviso tem também forma, ícone ou palavra.
- **Quem está selecionado** recebe a folha jade e o aro no chão, nunca um cristal.
- **Letra:** Nunito, guardada dentro do jogo. Hoje ela depende do que está instalado, e cada computador pode mostrar uma letra diferente. É livre para redistribuir, pela licença OFL.
- **Ícones próprios,** com traço de 2 px em quadro de 24, pontas redondas, em uma cor só. Emojis mudam conforme o sistema e não entram em telas novas.
- **Não use** painel azul, vidro fosco, degradê roxo ou brilho em volta de botão.

## Desempenho faz parte do visual

A meta do projeto é 60 quadros por segundo em 1080p. Flores e mata são o maior custo desta proposta, e o teste foi feito só para as fotos. Antes de ir para o jogo, elas precisam ser desenhadas em lote e simplificadas ao longe.

## Antes de enviar algo visual

- [ ] Vi no jogo aberto, às 10h, às 17h e às 21h
- [ ] Vi de longe, com a cidade inteira, e de perto
- [ ] Vi ao lado de uma casa, de um móvel e de um morador que já existem
- [ ] Não há peça atravessando, flutuando ou com textura esticada
- [ ] As cores estão no quadro
- [ ] Tem um detalhe daqui, e ninguém reconhece a peça de outro jogo
- [ ] A origem está em [CREDITOS.md](../jogo/CREDITOS.md), se for de terceiros. Imagem gerada por IA não entra como arte final
- [ ] Medi os quadros por segundo antes e depois
- [ ] O pull request mostra antes e depois

## Quem aplica

| Parte | Frente |
|---|---|
| Fachadas, jardins, tintas, grama, morros, móveis e materiais | Casa |
| Rostos, pele, cabelos, roupas, posturas e gestos | Gente |
| Luz em `jogo.gd` | Casa, avisando a Gente, porque o arquivo é dos dois |
| Cores, letra e ícones da interface | Casa, avisando a Gente |

Mudar o guia depois de aprovado pede o acordo das duas pessoas.
