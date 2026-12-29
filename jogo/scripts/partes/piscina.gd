extends Parte
## Clicar na água para nadar.
func no_chao(x: float, z: float, itens: Array) -> void: if jogo.cidade.na_agua(x, z): itens.append({"nome": "Nadar", "faz": func(): enviar({"t": "nadar", "x": floori(x), "z": floori(z)})})
