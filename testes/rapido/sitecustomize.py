"""Só para o roteiro "gravidez": o Python carrega este arquivo ao abrir, e a gravidez passa em 40 segundos."""
import os
import sys

sys.path.insert(0, os.getcwd())
import servidor.mundo  # noqa: E402,F401
from servidor.sistemas import filhos  # noqa: E402

filhos.DURA = 40 / 1440
