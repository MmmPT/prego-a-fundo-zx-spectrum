#!/bin/sh
# Compila tudo: gráficos, músicas, jogo, cassetes e página.
set -e
cd "$(dirname "$0")/src"
echo "1/6 gráficos (demora um minuto ou dois)"; python3 conv.py > conv.log
echo "2/6 menu, ecrã final e músicas"; python3 fim.py; python3 menu.py; python3 musica.py; python3 menu.py > /dev/null
echo "3/6 jogo"; ../ext/sjasmplus/sjasmplus rota128.asm --sym=rota.sym > asm.log 2>&1 || { grep "error:" asm.log; exit 1; }
echo "4/6 corrida de teste no emulador"; LIVRE=1 node run.js 140 test
echo "5/6 cassetes"; python3 menu.py > /dev/null; python3 tap.py; python3 tapa.py; cp rota128.sna ../jogo/prego-a-fundo.sna
echo "6/6 página"; python3 page.py
echo "Feito: ver jogo/ e web/"
