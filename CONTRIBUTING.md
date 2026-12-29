# Como contribuir

Obrigado por querer ajudar! Dá para contribuir com código, arte, animação, som, texto, tradução, testes ou só contando o que incomodou ao jogar.

## Por onde começar

- **Achou um problema?** Abra uma issue dizendo o que fez, o que esperava e o que aconteceu, com o sistema, a placa de vídeo e uma imagem, se puder. Não anexe `dados/mundo.json` nem `~/.local/share/opensim`: eles guardam a sua cidade e a chave do seu personagem.
- **Quer fazer algo do [roadmap](README.md#roadmap)?** Abra uma issue antes de começar algo grande, para combinar o caminho e evitar trabalho em dobro.
- **Primeira contribuição?** Um mod, um móvel novo, a correção de um texto ou um teste são bons começos.

## Preparar

Instale o Godot como explica o [README](README.md#jogar) e rode `./jogar.sh`. O servidor não usa nenhum pacote além do Python.

Para testar sem mexer na sua cidade:

```bash
OPENSIM_MUNDO=/tmp/teste.json OPENSIM_PORTA=8461 OPENSIM_FICHA=nova ./jogar.sh
```

## Enviar uma mudança

1. Faça um fork e crie um ramo, como `moveis-de-praia`.
2. Mude uma coisa por vez, seguindo o estilo do arquivo. Nomes, textos e comentários são em português.
3. Rode os testes:
   ```bash
   python3 -m unittest discover -s testes -t .
   ```
   Se mexeu no jogo em Godot, rode também um roteiro, como `testes/tela.sh cliques`. Ele joga sozinho em uma tela à parte e precisa de `gnome-shell` e `dbus-run-session`. Outros: `poses`, `painel_e_trabalho`, `volante`, `reforma`, `noite`, `inicio`, `rostos`, `vizinhos`, `medir` e `queda`, que precisa de `testes/queda.py`.
4. Abra um pull request explicando o que muda para quem joga. O GitHub roda os testes em Linux e Windows. Se for algo visual, mostre antes e depois.

## O que não abrimos mão

- **Conteúdo original.** Nada copiado ou levemente alterado de The Sims ou de outro jogo: nomes, personagens, objetos, ícones, interface, textos, sons ou cidades. Inspiração no gênero é bem-vinda.
- **Arte com licença clara.** De terceiros, só o que puder ser redistribuído com o jogo, de preferência CC0. Diga a origem e a licença, e acrescente o autor em [jogo/CREDITOS.md](jogo/CREDITOS.md).
- **Acabamento.** Quem envia responde pelo resultado, seja qual for a ferramenta usada: ele precisa ser revisado, testado e combinar com o resto do jogo. Nada genérico.
- **O servidor decide.** O cliente só pede. Dinheiro, posição, construção e amizade são conferidos em `servidor/`, porque jogadores podem trapacear.
- **Mods são dados.** Nenhum mod pode executar código, nem em quem visita a cidade.
- **Consentimento.** Interações de contato entre jogadores pedem que a outra pessoa aceite.
- **A cidade de quem joga é sagrada.** Mudou o formato de `mundo.json`? Converta as cidades antigas e escreva um teste, como explica [docs/projeto.md](docs/projeto.md#a-cidade-salva).

## Exemplos comuns

**Móvel novo no jogo.** Acrescente o objeto em `cliente/catalogo/moveis.json` e o desenho em `jogo/scripts/objetos.gd`. A versão antiga também precisa de um desenho em `cliente/js/modelos.js`. Se ele couber em um mod, não precisa de código: veja [docs/mods.md](docs/mods.md).

**Sistema novo**, como contas ou clima. Crie um arquivo em `servidor/sistemas` e outro em `jogo/scripts/partes`: veja [docs/projeto.md](docs/projeto.md#como-acrescentar-um-sistema).

**Modelo pronto do Poly Haven.** `python3 pipeline/baixar.py --modelo NOME` põe o modelo em `jogo/arte/modelos`.

**Ação ou carreira nova.** Quase tudo está em `cliente/catalogo/acoes.json` e `carreiras.json`. As regras ficam em `servidor/vida.py` e `servidor/carreira.py`.

**Corpos, roupas e cabelos.** São gerados por `pipeline/corpos.py`, que precisa do Pillow e da arte baixada por `pipeline/baixar.py` (uns 900 MB). Não edite os `.glb` à mão.

**Imagens.** Depois de acrescentar arte, abra o jogo uma vez e rode `python3 pipeline/texturas.py`. Envie também os arquivos `.import` e `.uid` que o Godot cria.

## Convivência

Trate todo mundo com respeito e critique o trabalho, não a pessoa. Assédio e discriminação não são aceitos. Se você achar uma falha de segurança, não publique os detalhes em uma issue: use **Security > Report a vulnerability** no GitHub, quando estiver disponível, ou peça um contato reservado.

Ao contribuir, você concorda em publicar o seu trabalho sob a licença [MIT](LICENSE), ou CC0 no caso de arte.
