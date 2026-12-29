# Como fazer um mod para o OpenSim

Um mod é uma pasta com um arquivo `mod.json`. Ele descreve coisas novas para o jogo e não tem código. Formato atual: **1**.

O jeito mais fácil de começar é copiar a pasta `mods/festa_junina`, trocar o `id` e mudar o que quiser.

## Testar e instalar

Conferir se está tudo certo (a mensagem diz o campo com problema):

```bash
python3 -m servidor.mods caminho/da/pasta
```

Instalar uma pasta ou um `.zip` com o `mod.json` dentro:

```bash
python3 opensim.py --mod caminho/do/mod.zip
```

Também dá para instalar pela tela **Mods** do programa, ou copiar a pasta para `~/.local/share/opensim/mods`. A mudança vale na próxima vez que a cidade abrir.

Se você desligar um mod, os móveis, pisos e carros dele somem da cidade, mas ficam guardados e voltam quando você ligar de novo.

## Estrutura

```json
{
 "formato": 1,
 "id": "meu_mod",
 "nome": "Meu mod",
 "autor": "Seu nome",
 "versao": "1.0",
 "licenca": "MIT",
 "descricao": "O que ele acrescenta.",
 "tintas": ["#c94f7c"],
 "pisos": {},
 "acoes": {},
 "objetos": {},
 "carros": {},
 "carreiras": {}
}
```

Só `formato`, `id` e `nome` são obrigatórios. Os nomes internos usam letras minúsculas sem acento, números e `_`. Um campo que o jogo não conhece faz o mod ser recusado, para erros de digitação não passarem em silêncio. As cores são sempre `#rrggbb`, em minúsculas.

Dentro do mod, use o nome curto das suas coisas. Se o mod não tiver aquele nome, vale o do jogo, listado nos arquivos de `cliente/catalogo`.

## Ações

```json
"comer_canjica": {"nome": "Comer canjica", "icone": "🥣", "pose": "usar", "dur": 14, "nec": {"fome": 48}, "custo": 6, "sozinho": true}
```

| Campo | O que faz |
|---|---|
| `dur` | duração em minutos da cidade, de 2 a 600 |
| `pose` | `parado`, `usar`, `sentar`, `agachar`, `dancar`, `tocar`, `ler`, `conversar`, `digitar`, `martelar`, `treinar` ou `pescar` |
| `nec` | muda as necessidades ao longo da ação: `fome`, `energia`, `higiene`, `lazer`, `companhia` |
| `fim` | muda as necessidades só no final |
| `custo` | pitangas gastas ao começar |
| `hab` | habilidade que cresce: `culinaria`, `musica`, `arte`, `jardim`, `saber`, `oficina`, `prosa`, `folego` |
| `venda` | `[base, por nível]`: pitangas ganhas no final. Precisa de `hab` |
| `paga` | `[base, por nível]`: pitangas por minuto. Precisa de `hab` |
| `sozinho` | os personagens podem escolher essa ação por conta própria |

## Móveis e objetos

| Campo | O que faz |
|---|---|
| `categoria` | `descanso`, `cozinha`, `banho`, `lazer`, `jardim` ou `decoracao` |
| `preco` | em pitangas |
| `w`, `d`, `h` | largura e profundidade em quadrados de 1 m (inteiros de 1 a 4) e altura em metros |
| `acoes` | nomes de ações do mod ou do jogo |
| `vagas` | lugares de sentar ou deitar: `[[x, altura, z]]` |
| `luz` | `[altura, alcance]`, para acender à noite |
| `passa` | `true` se dá para andar por cima, como um tapete |
| `modelo` | lista de até 160 peças |

### Peças do modelo

O centro da base é `[0, 0, 0]`, `y` é para cima e a frente do objeto olha para `+z`. As medidas são em metros.

```json
{"forma": "caixa", "em": [0, 0, 0], "tam": [1, 0.5, 1], "cor": "$cor"}
{"forma": "cilindro", "em": [0, 0.5, 0], "raio": [0.2, 0.1], "alt": 0.6, "cor": "#7c4d2e"}
{"forma": "esfera", "em": [0, 1.2, 0], "raio": [0.2, 0.2, 0.2], "cor": "#e9c25b", "brilho": 1}
```

- Caixa e cilindro ficam apoiados no ponto `em`; a esfera fica centrada nele. O cilindro tem o raio de baixo e o de cima.
- `cor` também aceita `$cor`, `$cor_clara` e `$cor_escura`, que seguem a cor escolhida na compra.
- `gira`: `[x, y, z]` em graus. `quina`: arredonda a caixa. `lados`: de 3 a 24.
- `brilho`: 1 acende à noite, 2 fica sempre aceso.

## Carros

A carroceria é desenhada a partir de poucas medidas:

```json
"quadrilha": {
 "nome": "Quadrilha", "desc": "Jipinho de festa.", "preco": 2100,
 "vmax": 9.5, "acel": 4, "gasto": 1, "lugares": 4, "grama": 0.8,
 "forma": {"comp": 3.3, "larg": 1.6, "corpo": 0.6, "cabine": [-0.8, 0.25], "teto": 0.55, "estilo": "aberto", "redondo": 0.08, "roda": 0.36},
 "enfeites": []
}
```

- `vmax` em metros por segundo (10 são 36 km/h). `grama`: quanto da velocidade sobra fora da rua.
- `comp` até 3,9 e `larg` até 1,72, para caber nas vagas.
- `cabine`: onde ela começa e termina, de -1 (traseira) a 1 (frente).
- `estilo`: `fechado`, `aberto` ou `cacamba`.
- `enfeites`: peças extras, iguais às dos móveis.

## Carreiras

Uma carreira usa um lugar e um posto de trabalho que já existem na cidade:

| `lugar` | `posto` |
|---|---|
| `cooperativa` | `balcao_cafe`, `bancada_oficina`, `horta` |
| `garagem` | `bancada_oficina`, `elevador` |
| `teatro` | `palco`, `prancheta` |
| `radio` | `mesa_som`, `escrivaninha` |
| `clinica` | `maca`, `mesa_consulta` |
| `biblioteca` | `escrivaninha`, `mesa`, `estante` |
| `mercado` | `banca`, `forno` |
| `praca` | `coreto`, `damas` |
| `parque` | `lago` |

- `turno`: `[início, fim]` em horas, de 2 a 12 horas no mesmo dia.
- `folgas`: dias livres, de 0 (segunda) a 6 (domingo).
- `niveis`: quatro cargos com `nome`, `hora` (pitangas por hora) e `pede` (nível da habilidade).
- `ramos`: exatamente dois caminhos, cada um com `nome`, `desc` e três cargos.
- `missoes`: ações que aparecem como encomenda do dia.

## Mods e multiplayer

Valem os mods da cidade em que se joga. Ao entrar, o visitante recebe o conteúdo dos `mod.json` dela, o programa confere tudo de novo e usa só naquela visita. Limites: 40 mods por cidade, 512 KB por `mod.json` e 4 MB no total.
