# Le Monde sans Couleurs (nom provisoire) — prototype

Un jeu de plateforme 3D indépendant, tiré des idées du mod *Château Secret*. Il ne contient **rien** de Nintendo :
ni personnage, ni image, ni son, ni code. Il tourne seul, sans ROM et sans sm64coopdx (moteur : Godot 4.8).

Ocre, un apprenti peintre, vit dans un monde devenu croquis. Chaque **éclat de couleur** trouvé envoie une vague
qui repeint le lieu autour de lui.

## Ce qu'il y a dans ce prototype
- **Le Jardin de l'Atelier** : la zone d'essai, 5 éclats, un par famille de gestes (triple saut, saut mural, nage,
  saut en longueur, exploration avec les 8 gouttes vermillon).
- **La Vallée du Miroir** : le lieu du mod, repris tel quel par `outils/exporter_niveaux.py`, 5 éclats. On y entre
  par la toile du jardin.
- Deux ennemis (la **tache** d'encre, la **gomme** qui écrase), les habitants (pantins de bois), la sauvegarde, la pause.

## Commandes
| | Manette | Clavier (AZERTY) |
|---|---|---|
| Courir / caméra | sticks | ZQSD ou flèches / souris |
| Sauter (3 fois de suite en courant : triple saut) | A | Espace |
| Pinceau ; en courant ou en l'air : plongeon | X ou B | clic gauche ou J |
| S'accroupir ; en l'air : attaque au sol | LB ou LT | Maj |
| Parler | Y | E |
| Caméra derrière | RB | R |
| Pause | Start | Échap |

Accroupi puis saut : saut arrière. En courant, accroupi puis saut : saut en longueur. Demi-tour puis saut : salto de
côté. Contre un mur : saut mural. Juste après une attaque au sol : grand saut.

## Fabriquer
```
python3 outils/exporter_niveaux.py     # les niveaux (mêmes briques que le mod)
python3 outils/repeindre.py            # les textures du mod, repeintes à la gouache
python3 outils/composer_sons.py        # les bruitages et les musiques, synthétisés
godot --headless --path . --import
outils/essais.sh <godot>               # les essais automatiques
godot --headless --path . --export-release Windows construit/LeMondeSansCouleurs.exe
```
Les réglages des sauts sont en haut de `scripts/heros.gd`. Sauvegarde : `%appdata%\Godot\app_userdata\Le Monde sans Couleurs\`.
