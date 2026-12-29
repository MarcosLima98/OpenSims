import io
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

from pipeline import pacote_linux as pacote


class TestPacote(unittest.TestCase):
    def test_leva_o_servidor_e_nada_de_quem_monta(self):
        with tempfile.TemporaryDirectory() as d:
            pacote.copiar_servidor(Path(d))
            self.assertEqual({p.name for p in Path(d).iterdir()}, {"servidor", "cliente", "mods", "opensim.py"})
            for n in ("servidor/__main__.py", "servidor/sistemas/__init__.py", "cliente/catalogo/casa.json", "mods/festa_junina/mod.json"):
                self.assertTrue((Path(d) / n).is_file(), n)
            self.assertEqual([p for p in Path(d).rglob("*") if p.name in ("__pycache__", "mundo.json", "fichas.json")], [])

    def test_arquivo_baixado_diferente_e_recusado(self):
        with tempfile.TemporaryDirectory() as d:
            alvo = Path(d) / "x" / "arquivo"
            with self.assertRaises(SystemExit):
                pacote.baixar(alvo, "0" * 64, lambda: io.BytesIO(b"outro"))
            self.assertEqual(list(alvo.parent.iterdir()), [])
            certo = "2c26b46b68ffc68ff99b453c1d30413413422d706483bfa0f98a5e886266e7ae"
            pacote.baixar(alvo, certo, lambda: io.BytesIO(b"foo"))
            pacote.baixar(alvo, certo, lambda: self.fail("baixou de novo"))
            self.assertEqual(alvo.read_bytes(), b"foo")

    @unittest.skipIf(os.name == "nt", "o instalador é do pacote de Linux")
    def test_icone_no_menu_aceita_pasta_com_espaco_e_simbolos(self):
        with tempfile.TemporaryDirectory() as d:
            pasta, dados = Path(d) / "Meus $jogos 100%", Path(d) / "dados"
            pasta.mkdir()
            (pasta / "instalar.sh").write_text(pacote.INSTALAR, encoding="utf-8")
            def rodar(*a):
                subprocess.run(["sh", pasta / "instalar.sh", *a], check=True, stdout=subprocess.DEVNULL, env={**os.environ, "XDG_DATA_HOME": str(dados)})
            rodar()
            atalho = dados / "applications" / "br.opensim.Pacote.desktop"
            linhas = atalho.read_text(encoding="utf-8").splitlines()
            self.assertTrue(any(l.startswith("Exec=sh -c ") and l.endswith(f' "{d}/Meus \\\\$jogos 100%%/OpenSim"') for l in linhas), linhas)
            self.assertIn(f"Icon={pasta}/recursos/cliente/icone.svg", linhas)
            rodar("--remover")
            self.assertFalse(atalho.exists())


if __name__ == "__main__":
    unittest.main()
