#!/bin/sh
# Abre o OpenSim.
cd "$(dirname "$0")" || exit 1
if [ ! -x ferramentas/godot/godot ]; then
  echo "Falta o Godot 4.8 em ferramentas/godot/godot. Veja "Jogar" no README.md" >&2
  exit 1
fi
[ -d jogo/.godot/imported ] || ferramentas/godot/godot --headless --path jogo --import >/dev/null 2>&1
exec ferramentas/godot/godot --path jogo "$@"
