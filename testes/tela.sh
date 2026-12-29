#!/bin/sh
# Roda os roteiros do jogo numa tela à parte e confere cada passo: testes/tela.sh cliques 10
# Usa uma cidade temporária. Precisa de gnome-shell e dbus-run-session. FOTO=pasta guarda as imagens.
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); export FOTO=${FOTO:-$T} OPENSIM_MUNDO=$T/m.json OPENSIM_PORTA=${OPENSIM_PORTA:-8461} ROTEIRO=${1:-cliques}
[ "$ROTEIRO" = gravidez ] && export PYTHONPATH="$PWD/testes/rapido"
OPENSIM_FICHA=$(python3 - "$T/m.json" "${2:-10}" <<'P'
import sys
from servidor.mundo import Mundo
w = Mundo(sys.argv[1])
m, t = w.criar_morador({"nome": "Marisol", "ap": {"base": 0, "corpo": 0, "cabelo": 7, "roupa": 2, "acess": 1, "pele": "#b98058", "corcabelo": "#4a2b1b", "corroupa": "#3f7467", "corbaixo": "#5f638f"}, "tracos": ["criativo", "sociavel"]})
w.lotes[m.casa].dinheiro, w.minuto = 20000.0, float(sys.argv[2]) * 60
w.gravar()
print(t)
P
); export OPENSIM_FICHA
dbus-run-session -- sh -c '
gnome-shell --headless --wayland --wayland-display=teste-tela --virtual-monitor 1600x900 > "$FOTO/shell.log" 2>&1 & G=$!
for i in $(seq 60); do grep -q "X11 display" "$FOTO/shell.log" && break; sleep .25; done; sleep 2
export DISPLAY=$(grep -oE "X11 display :[0-9]+" "$FOTO/shell.log" | grep -oE ":[0-9]+" | head -1) XAUTHORITY=$(ls -t /run/user/$(id -u)/.mutter-Xwaylandauth.* | head -1); unset WAYLAND_DISPLAY
timeout 170 ./jogar.sh --display-driver x11 --audio-driver Dummy --disable-vsync --resolution 1600x900; kill $G' 2>&1 | grep -E "^(OK|FALHOU|FOTO|MEDE|ROTEIRO)|SCRIPT ERROR|res://"
rm -rf "$T"
