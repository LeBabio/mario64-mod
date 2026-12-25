#!/bin/bash
# Refabrique tout ce qui n'est pas dans le dépôt (les .bin) :  jeu/outils/tout.sh <godot>
set -e
cd "$(dirname "$0")/.."
python3 outils/personnages.py
python3 outils/bourg.py
python3 outils/jardin.py
python3 outils/interieurs.py
python3 outils/maisons.py
python3 outils/chez.py
python3 outils/croquis.py
python3 outils/vallee.py
python3 outils/iles.py
python3 outils/cuisine.py
python3 outils/bibliotheque.py
for l in grandpays collines mine fete coulisses reve livre sepia reflet puits nuit; do python3 outils/$l.py; done
python3 outils/dernier.py dernier dernier_nuit dernier_crayon
python3 outils/page.py
python3 outils/lointains.py
python3 outils/codes.py
"$1" --headless --path . --import > /dev/null
"$1" --headless --path . -s outils/lods.gd
