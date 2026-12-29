#!/bin/sh
# Dois jogadores na mesma cidade temporária: Marisol abre a cidade num jogo com tela, à parte, e Rubens visita num jogo sem tela. testes/dois.sh
# Precisa de gnome-shell e dbus-run-session. FOTO=pasta guarda as imagens.
cd "$(dirname "$0")/.." || exit 1
T=$(mktemp -d); export FOTO=${FOTO:-$T} CIDADE=${CIDADE:-8481} ROTEIRO=dois OPENSIM_FICHA=
(for i in $(seq 240); do ss -ltn | grep -q ":$CIDADE " && break; sleep .5; done
 NOME=Rubens OPENSIM_PORTA=8483 OPENSIM_MUNDO=$T/b.json exec timeout 170 ferramentas/godot/godot --headless --path jogo) > "$T/b.log" 2>&1 & B=$!
export NOME=Marisol OPENSIM_PORTA=$CIDADE OPENSIM_MUNDO=$T/a.json
dbus-run-session -- sh -c '
gnome-shell --headless --wayland --wayland-display=teste-dois --virtual-monitor 1600x900 > "$FOTO/shell.log" 2>&1 & G=$!
for i in $(seq 60); do grep -q "X11 display" "$FOTO/shell.log" && break; sleep .25; done; sleep 2
export DISPLAY=$(grep -oE "X11 display :[0-9]+" "$FOTO/shell.log" | grep -oE ":[0-9]+" | head -1) XAUTHORITY=$(ls -t /run/user/$(id -u)/.mutter-Xwaylandauth.* | head -1); unset WAYLAND_DISPLAY
timeout 200 ./jogar.sh --display-driver x11 --audio-driver Dummy --disable-vsync --resolution 1600x900; kill $G' 2>&1 | grep -E "^(OK|FALHOU|MEDE|ROTEIRO)|SCRIPT ERROR|res://"
wait $B; echo "--- o outro jogador"; grep -E "^(OK|FALHOU|MEDE|ROTEIRO)|SCRIPT ERROR|res://" "$T/b.log"
rm -rf "$T"
