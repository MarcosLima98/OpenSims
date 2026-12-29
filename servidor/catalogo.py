"""O catálogo do jogo: móveis, ações, carros, carreiras e preços, divididos por assunto em cliente/catalogo/."""
import json


def ler(pasta):
    """Junta todos os .json da pasta. Uma seção pode estar em mais de um arquivo, mas cada item só em um."""
    cat = {}
    for arq in sorted(pasta.glob("*.json")):
        for secao, v in json.loads(arq.read_text(encoding="utf-8")).items():
            if secao not in cat:
                cat[secao] = v
            elif isinstance(v, dict) and isinstance(cat[secao], dict) and not set(v) & set(cat[secao]):
                cat[secao].update(v)
            else:
                raise ValueError(f"{arq.name}: {secao!r} repete algo que já está em outro arquivo")
    return cat
