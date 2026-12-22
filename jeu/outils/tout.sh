#!/bin/bash
# Refabrique tout ce qui n'est pas dans le dépôt (les .bin) :  jeu/outils/tout.sh <godot>
set -e
cd "$(dirname "$0")/.."
python3 outils/personnages.py
python3 outils/bourg.py
python3 outils/jardin.py
python3 outils/interieurs.py
python3 outils/exporter_niveaux.py > /dev/null
"$1" --headless --path . --import > /dev/null
"$1" --headless --path . -s outils/lods.gd
