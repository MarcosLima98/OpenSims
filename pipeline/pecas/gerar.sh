#!/bin/sh
# Refaz jogo/arte/pecas.json a partir dos modelos da versão WebGL. Precisa do gjs.
set -e
A=$(cd "$(dirname "$0")" && pwd); R=$(cd "$A/../.." && pwd); T=$(mktemp -d)
cp "$A"/*.js "$R/cliente/js/modelos.js" "$R/cliente/js/mat.js" "$T"
sed -i 's/const c = TECIDOS\[cor\] || TECIDOS\[0\]/const c = "#ff00fe"/; s/, c = TECIDOS\[cor\] || TECIDOS\[0\];/, c = "#ff00fe";/; s/M\[tipo\](m, TECIDOS\[cor\] || TECIDOS\[0\], est)/M[tipo](m, "#ff00fe", est)/' "$T/modelos.js"
gjs -m "$T/exporta.js" "${1:-$R/jogo/arte/pecas.json}"
rm -rf "$T"
