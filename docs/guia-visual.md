# Guia visual

> **Proposta.** Só vale depois que as duas pessoas aprovarem.
>
> - [ ] Marcos (Gente)
> - [ ] vndz0r (Casa)

Este guia existe para que uma casa feita por uma frente e um morador feito pela outra pareçam do mesmo jogo. Ele diz o que buscamos, com valores para copiar, e o que recusar.

Os itens marcados com **testado** foram vistos no jogo aberto, em uma cópia separada. Os demais são metas, ainda sem prova em imagem. Nada disto foi aplicado ao jogo.

## A ideia

**Uma casa brasileira de verdade, no fim da tarde.** Térrea, de cal e telha de barro, com varanda, planta na lata e gente na porta. Os materiais são reais, as cores são de tinta desbotada pelo sol e as formas são simples.

Três perguntas antes de aceitar qualquer peça:

1. **De onde é?** Se poderia estar em qualquer jogo de vida, falta um detalhe daqui.
2. **Quem usa?** Tudo tem dono e uso: almofada amassada, pano no fogão, chinelo na porta.
3. **Lê de longe e aguenta de perto?** Primeiro a silhueta, vista de cima. Depois a emenda, a quina e a textura.

![Casa da tela inicial, com varanda, cobogó e porta jade](guia/casa-modelo.jpg)

A casa da tela inicial, fotografada aqui com a luz proposta, é a nossa referência: varanda funda, cobogó de barro, uma parede de destaque e porta jade. As casas da cidade ainda são caixas lisas. Levar essa linguagem para elas é o maior ganho visual que temos.

## Cores

![Quadro de cores](guia/cores.png)

- **Creme é o fundo, barro e jade são a marca, mostarda é o toque.** Em uma cena, cerca de 60% de tons claros e naturais, 30% de madeira, barro e folhagem, e 10% de cor viva.
- **Cor viva é para o que importa:** gente, porta, flor, fruta, objeto em uso. Grama, morro, parede e rua ficam mais apagados.
- **Um cômodo tem uma cor principal e uma de apoio.** Hoje sofá, cama, abajur e geladeira nascem todos em barro. As casas prontas devem variar.
- **Nada de preto ou branco puros.** O mais escuro é `#202224` e o mais claro, `#faf5ea`.
- Cor nova entra neste quadro antes de entrar no jogo.

| Tintas de parede (testado) | Hoje | Proposta |
|---|---|---|
| Cal | `#f3e6cc` | `#efe5d2` |
| Barro rosado | `#e8a87c` | `#d3a184` |
| Jade claro | `#7fb7a6` | `#8fae9f` |
| Goiaba | `#d96c5f` | `#b8695a` |
| Anil lavado | `#8fa9d0` | `#8b9fb0` |
| Ocre | `#e9c25b` | `#d6b36a` |

As casas guardam o número da tinta, não a cor. Trocar esta lista muda também as casas já pintadas, inclusive nas cidades salvas.

## Luz

![Rua às 10h, 17h e 21h, hoje e na proposta](guia/luz.jpg)

- **Manhã:** clara e limpa, com sombra nítida.
- **Fim da tarde:** a hora do jogo. Sol baixo, sombra comprida, cal dourada. Fotos de divulgação saem daqui.
- **Noite:** azul-acinzentada, nunca verde. A luz quente vem de janela, varanda e poste, e mostra onde tem gente.
- **Ao longe:** morros mais claros e azulados que o primeiro plano.

| Ajuste (testado) | Hoje | Proposta | Onde |
|---|---|---|---|
| Saturação geral | 1,12 | 1,05 | `jogo.gd` |
| Densidade da névoa | 0,0005 | 0,0012 | `jogo.gd` |
| Névoa com a cor do céu | 0 | 0,6 | `jogo.gd` |
| Cor da lua | `#9fb6e0` | `#b4bfd2` | `jogo.gd` |
| Força da lua | 0,85 | 0,6 | `jogo.gd` |
| Luz ambiente da noite | `#7f92c4`, 0,95 | `#7e879f`, 0,75 | `jogo.gd` |
| Grama clara, escura e seca | `#617533`, `#334c1c`, `#94874c` | `#697a40`, `#3d5226`, `#998c57` | `chao.gdshader` |
| Lâmina de grama, base e ponta | `#3d5220`, `#8ba048` | `#42552a`, `#8f9f56` | `verde.gd` |
| Morros | `#71844a` | `#66806a` | `materiais.gd` |
| Tom sobre a telha | `#ffffff` | `#d8c3b4` | `materiais.gd` |

A proposta ainda não resolve os morros, que têm forma de bolha e escondem o céu. Eles precisam ser refeitos, mais baixos e com mata.

## Casas e cidade

![Bairro hoje e na proposta](guia/bairro.jpg)

**Toda fachada tem três partes:**

- **Barrado** (testado): faixa de 72 cm na base, na cor da parede mais escura e puxada para o barro.
- **Moldura de cal** (testado): 13 cm em volta de portas e janelas, em `#f4ecdc`.
- **Um gesto próprio:** varanda, cobogó, platibanda, toldo, portão de ferro, azulejo ou trepadeira. Casas vizinhas não repetem o mesmo gesto e a mesma cor.

**Medidas:** parede de 2,60 m, porta de 2,10 m, beiral de 60 cm. A varanda, quando existir, tem pelo menos 1,50 m, para caber uma rede.

**Quintal nunca é só grama.** Pelo menos três destes: caminho, canteiro, árvore, varal, muro baixo, vaso, banco, bicicleta.

**Rua:** a calçada de pedrinhas com ramos é nossa marca. O desenho é próprio; não use a onda de Copacabana.

**Por dentro:** parede vazia com mais de 2 m pede algo, como quadro, prateleira ou janela com cortina. Piso de taco, granilite, cerâmica ou ladrilho hidráulico.

**Evite:** gramado de subúrbio americano, casa de madeira pintada, lareira, telhado preto, móvel cinza de catálogo.

## Objetos e materiais

- **Quina nunca viva.** Todo objeto tem borda arredondada: de 3 a 8 mm em madeira e metal, mais em estofado.
- **Escala real, em metros.** O que a mão toca, como puxador, alça e botão, pode ser até 15% maior.
- **Até três materiais por objeto:** um principal, um de apoio e um detalhe.
- **Cada material se comporta como é.** Cal e tecido são foscos. Madeira tem brilho baixo. Esmalte e azulejo refletem. Latão é o nosso metal de detalhe, em puxador e torneira; aço fica para a cozinha.
- **Uso, não sujeira.** Desgaste aparece onde a mão e o pé passam. Sujeira de verdade é regra do jogo, da frente Casa, e precisa se distinguir do desgaste.
- **Veio e trama no tamanho certo.** A textura segue o comprimento da peça e não estica.

Use primeiro os materiais de `materiais.gd`. Um novo entra ali, com nome, e não solto no meio de um objeto.

## Moradores

![Moradores de hoje](guia/moradores.jpg)

**O alvo é gente crível e simpática, com simplificação leve.** Nem boneco, nem fotografia. O corpo de hoje serve de base; o que falta é vida.

O que as fotos mostram, em ordem de prioridade para a frente Gente:

1. **Rosto parado e sério.** O repouso deve ter um sorriso de leve, sobrancelha solta e olhar que muda de alvo.
2. **Todos na mesma postura,** de braços afastados. Cada jeito de ser precisa do seu modo de ficar parado.
3. **Cabelo que parece capacete.** A linha da testa precisa de fios soltos e falhas.
4. **Pele muito clara que estoura ao sol.** Nenhum tom pode virar branco nem perder o volume do rosto. Os seis tons devem ser conferidos juntos, às 10h, às 17h e às 21h.
5. **Corpo que atravessa a roupa,** como na lateral do macacão.
6. **O mesmo sapato laranja em todo mundo.** Faltam chinelo, tênis e sandália.

**Roupa:** de calor e de rua, com três cores no máximo e uma delas neutra. O morador deve se destacar da parede e da grama vistas de cima.

**Diversidade é o ponto de partida.** Tons de pele, cabelos, idades e corpos variados entre os vizinhos, sem ligar aparência a emprego, renda ou personalidade.

**Bebês e crianças** têm proporções próprias. Não são adultos encolhidos.

## Movimento

- Todo gesto tem preparo, ação e descanso. A troca entre dois gestos leva de 0,2 a 0,35 s.
- A mão encosta no que usa. Se não encostar, o gesto não está pronto.
- Painéis abrem em até 0,2 s, sem quicar. Quem joga nunca espera uma animação para clicar.

## Interface

**Papel creme sobre a cidade.** Cartões arredondados, sombra suave e folhas que se enchem conforme as necessidades. A folha é o nosso símbolo; repita essa ideia antes de inventar outra.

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

- **Contraste:** as duas trocas acima corrigem a leitura. Sobre papel, o texto de apoio passa de 3,6 para 5,1, e o barro, de 4,4 para 5,5. O mínimo para texto comum é 4,5. Sobre areia, o texto de apoio fica em 4,3; use Tinta.
- **Cor nunca fala sozinha.** Todo aviso tem também forma, ícone ou palavra.
- **Letra:** Nunito, guardada dentro do jogo. Hoje ela depende do que está instalado, e cada computador pode mostrar uma letra diferente. É livre para redistribuir, pela licença OFL.
- **Ícones próprios,** com traço de 2 px em quadro de 24, pontas redondas, em uma cor só. Emojis mudam conforme o sistema e não entram em telas novas.
- **Não use** degradê roxo, vidro fosco, brilho em volta de botão, nem losango ou cristal sobre a cabeça dos moradores.

## Fora do nosso jogo

- Qualquer forma, ícone, móvel, roupa ou tela que lembre outro jogo a ponto de alguém reconhecer.
- Peças prontas sem ajuste. Um modelo do Poly Haven precisa receber as nossas cores e conviver com o resto.
- Cartão-postal: arara, favela de enfeite, baiana de souvenir. Brasil aqui é cotidiano.
- Imagem gerada por IA como arte final.

## Antes de enviar algo visual

- [ ] Vi no jogo aberto, às 10h, às 17h e às 21h
- [ ] Vi de longe, com a cidade inteira, e de perto
- [ ] Vi ao lado de uma casa, de um móvel e de um morador que já existem
- [ ] Não há peça atravessando, flutuando ou com textura esticada
- [ ] As cores estão no quadro
- [ ] Tem um detalhe daqui
- [ ] A origem está em [CREDITOS.md](../jogo/CREDITOS.md), se for de terceiros
- [ ] O pull request mostra antes e depois

## Quem aplica

| Parte | Frente |
|---|---|
| Fachadas, tintas, grama, morros, móveis e materiais | Casa |
| Rostos, cabelos, roupas, posturas e gestos | Gente |
| Luz em `jogo.gd` | Casa, avisando a Gente, porque o arquivo é dos dois |
| Cores, letra e ícones da interface | Casa, avisando a Gente |

Mudar o guia depois de aprovado pede o acordo das duas pessoas.
