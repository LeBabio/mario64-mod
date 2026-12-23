#!/bin/bash
# Lance les essais automatiques, un processus par groupe :  jeu/outils/essais.sh <godot> [dossier des journaux]
cd "$(dirname "$0")/.."; D=${2:-/tmp}; G="grandpays gestes pinceau eclats ilots monde vallee eau camera habitants quetes menus reveils reveils2 reveils3 loupe iles cuisine biblio punaise fusain histoire1 histoire2 clocher bourg toits maisons peinture pouvoirs collines verger mine mine2 fete fete2 fete3 histoire3 retours violet coulisses coulisses2 coulisses3 reve reve2 reve3 livre livre2 livre3 sepia sepia2 sepia3 retours2 oublis oublis2 pinceaux stylo duel poursuite lumiere dernier dernier2 dernier_nuit dernier_nuit2 dernier_crayon dernier_crayon2 finale"
echo $G | tr ' ' '\n' | xargs -P 4 -I{} sh -c "timeout 280 '$1' --headless --path . --fixed-fps 60 -- --essais {} > $D/essai_{}.log 2>&1"
for g in $G; do echo "== $g : $(grep '^FIN' $D/essai_$g.log)"; grep "^RATE\|SCRIPT ERROR\|Parse Error\|^   " $D/essai_$g.log | grep -v "   at: c" | head -20; done
