#!/bin/bash
# Lance les essais automatiques, un processus par groupe :  jeu/outils/essais.sh <godot> [dossier des journaux]
cd "$(dirname "$0")/.."; D=${2:-/tmp}; G="gestes eclats ilots monde vallee"
for g in $G; do timeout 90 "$1" --headless --path . --fixed-fps 60 -- --essais $g > $D/essai_$g.log 2>&1 & done; wait
for g in $G; do echo "== $g : $(grep '^FIN' $D/essai_$g.log)"; grep "^RATE\|SCRIPT ERROR\|Parse Error\|^   " $D/essai_$g.log | grep -v "   at: c" | head -20; done
