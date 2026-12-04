# Mario 64 Mod : Château Secret

Mod pour **sm64coopdx**, la version PC de Super Mario 64 (60 FPS, écran large, mods Lua).
On garde le jeu d'origine, ses textures et ses objets, et on y ajoute des salles, des niveaux et des secrets.

> La ROM n'est **jamais** dans ce dépôt. Le jeu la demande lui-même au premier lancement.

## Deuxième mod : Pistolet à portails (`mods/pistolet-portails`)

Un pistolet à portails inspiré de Portal, **à la première personne**, utilisable dans **n'importe quel niveau**. Il est indépendant de Château Secret.

| Commande | Effet |
|---|---|
| **R**, clic gauche, ou X (manette) | tirer le portail **bleu** |
| **T**, clic droit, ou Y (manette) | tirer le portail **orange** |
| **X + Y** ensemble, ou `/portails effacer` | effacer ses portails |
| `/portails vue` | basculer entre la 1re et la 3e personne |

Les touches R et T et la **vue à travers les portails** demandent la **version modifiée du jeu** (voir plus bas). Avec la version officielle, le mod marche quand même : on tire à la souris ou avec X / Y, et l'intérieur des portails est un vortex coloré.

**Comment ça marche :**
- **Visée** : on vise avec la caméra. Le viseur au centre de l'écran montre deux crochets, pleins quand le portail correspondant est posé.
- **Pose** : les portails se posent sur les murs, les sols, les plafonds et les pentes. Si l'ovale dépasse d'un bord, il glisse pour tenir, sinon le tir échoue (petit nuage). Les portails ne tiennent pas sur la lave, le vent, les sables mouvants ni les objets mobiles, et deux portails ne peuvent pas se chevaucher.
- **Traversée** : on garde son élan, converti dans l'orientation du portail de sortie, et la vue tourne avec. En tombant dans un portail au sol, on est projeté horizontalement par un portail mural : le « catapultage » de Portal. Un portail au sol en face d'un portail au plafond fait une chute infinie.
- **Pas de dégâts de chute**, comme avec les bottes du jeu.
- **Changement de lieu** : les portails disparaissent quand on change de niveau ou de zone.
- **Multijoueur** : chaque joueur a sa paire de portails, visible et utilisable par tous. Ce n'est pas encore testé à plusieurs.

![Vue à travers les portails](docs/portails_visibles.png)

### La version modifiée du jeu (`moteur/`)

Un mod Lua ne peut pas dessiner la scène dans une texture, ni lire le clavier. Pour voir à travers les portails, il faut donc **modifier le moteur** de sm64coopdx. Le correctif `moteur/portails-visibles.patch` :
- dessine, pour chaque portail, la scène vue depuis l'autre portail dans une texture (OpenGL), avec un plan de coupe au ras du portail de sortie ;
- affiche cette texture dans l'ovale ;
- donne aux mods trois fonctions : `portal_view_set`, `portal_view_supported` et `keyboard_key_down`.

**Pour jouer sous Windows :** décompresse `sm64coopdx-portails-windows.zip` (fourni à part, pas dans le dépôt) et lance `Jouer (portails visibles).bat`. Les mods restent dans `%appdata%\sm64coopdx\mods\`. Le `.bat` force le rendu **OpenGL** ; avec DirectX, l'intérieur reste un vortex.

**Pour recompiler :** `moteur/compiler.sh linux` ou `moteur/compiler.sh windows` (compilation croisée depuis Linux). Le correctif est fait sur la version `8cd6e59` de sm64coopdx ; après une mise à jour officielle, il faudra peut-être l'adapter.

**Limites :**
- **En multijoueur, tout le monde doit utiliser la version modifiée.**
- On ne voit à travers que **sa propre paire** de portails. Ceux des autres joueurs restent des vortex.
- **Pas de récursion** : un portail vu à travers un autre portail est un vortex.
- L'éclairage dans la vue d'un portail peut être un peu différent.
- **Seul Mario traverse**, avec ce qu'il porte. Les ennemis et les objets lancés ne passent pas encore.

Le modèle des portails est généré par `outils/generer_portail.py`. Le test automatique est dans `outils/tests/test_portails.lua`, et les captures dans `docs/portails_captures.png` et `docs/portails_traversee.png`.

## Contenu

### Le nouveau château (en cours)
L'intérieur du château est en train d'être **redessiné à l'échelle de sa silhouette extérieure**. Le plan est dans `docs/plan_propose.png`, les captures dans `docs/rdc_captures.png`.

**Fait : le rez-de-chaussée**, généré par `outils/chateau.py` :
- vestibule, grand hall avec escalier d'honneur et balcon ;
- salle du trône (portes à 8 étoiles et trappe de Bowser) ;
- couloir des portraits et couloir des armures ;
- salle à manger (tableau Bob-omb), cuisine (Mont Frigo, 3 étoiles), office ;
- bibliothèque (Whomp, 1 étoile), salon de l'aquarium (Baie des pirates et aquarium secret, 3 étoiles), salle des trophées (porte de la cour).

Toutes les fonctions du jeu d'origine sont conservées :
- les tableaux et les points de retour ;
- les portes à étoiles et à clé ;
- le toboggan de la princesse (un trou bas dans le mur du fond de l'office, il faut ramper) ;
- l'aquarium, la trappe de Bowser et la tour des ailes (regarder le puits de lumière au début du grand hall, avec 10 étoiles).

**Provisoire :**
- l'étage et le sous-sol sont ceux du jeu d'origine, reliés par les portes à clé (balcon du hall et fond de l'office) ;
- la Grande Galerie et la Tour sont au bout des deux couloirs ;
- la salle secrète s'ouvre par 3 pilonnages au centre du grand hall.

Ce mod remplace l'intérieur du château : il n'est pas compatible avec d'autres mods qui le remplacent aussi (Star Road, par exemple).


### Le hall du château
- **Deux nouvelles portes** sur les murs diagonaux, de part et d'autre de l'entrée :
  - à gauche : **la Grande Galerie**, en accès libre ;
  - à droite : **la Tour**, une porte de métal qui demande **10 étoiles**.
- **Le secret :** au centre du hall, sur l'emblème au sol, fais **3 pilonnages de suite**.

### La salle secrète (2 étoiles)
- Une ascension de plateformes jusqu'à une étoile.
- 8 pièces rouges qui font apparaître une seconde étoile.

### La nouvelle aile (4 étoiles)
| Salle | Accès | Étoile |
|---|---|---|
| **Grande Galerie** | porte gauche du hall | aucune ; elle dessert les autres salles |
| **Salle de lave** | porte gauche de la galerie (1 étoile) | au bout d'un parcours de piliers au-dessus de la lave, gardée par un Bruto |
| **Arène des Goombas** | porte droite de la galerie | en haut d'un escalier de blocs, avec des Goombas (dont un géant) et des Bob-ombs |
| **Labyrinthe aux secrets** | porte du fond de la galerie (3 étoiles) | trouve les **5 secrets** cachés dans les impasses pour faire apparaître l'étoile au centre |
| **La Tour** | porte droite du hall (10 étoiles) | au sommet d'une spirale de 16 paliers |

Les étoiles de la nouvelle aile comptent dans le total du jeu. Techniquement, l'aile utilise les emplacements libres du cours « Aquarium secret » : le jeu d'origine n'y utilise que l'étoile n°0, et l'aile prend les n°1 à 4.

## Installation

1. Télécharge **sm64coopdx** (Windows ou Linux) depuis la page *Releases* de son dépôt GitHub (`coop-deluxe/sm64coopdx`).
2. Lance-le une première fois et donne-lui ta ROM US (`.z64`) quand il la demande.
3. **Supprime l'ancien dossier `chateau-secret`** s'il existe, puis copie le nouveau dossier `mods/chateau-secret` dans le dossier de mods du jeu :
   - **Windows** : `%appdata%\sm64coopdx\mods\`
   - **Linux** : `~/.local/share/sm64coopdx/mods/`
4. Dans le jeu : **Host** → **Mods** → active **Château Secret** → lance la partie.

Au premier chargement, le jeu compile les niveaux (`levels/*/`) en fichiers `.lvl`. C'est normal.

## Commandes de test

Tape-les dans le chat du jeu (touche `Entrée` par défaut) :

| Commande | Effet |
|---|---|
| `/secret go` | Va directement dans la salle secrète |
| `/secret pos` | Affiche la position et l'angle de Mario |
| `/aile 1` à `/aile 5` | Va dans une salle de l'aile : 1 galerie, 2 lave, 3 arène, 4 labyrinthe, 5 tour |

## Modifier ou créer des salles

Tous les niveaux sont décrits en Python dans `outils/generer_salle.py` :

```python
z = Zone(2, spawn=(0, 200, 300, 180), musique="SEQ_LEVEL_HOT")
z.quads += piece(-1500, 1500, 0, 1400, -3200, 600, ouvertures=[("S", 0, 200)])  # pièce avec une niche de porte
z.quads += bloc(-180, 180, 0, 250, -580, -220)                                  # un pilier
z.porte("S", 0, 200, 600, 0x0A, "E_MODEL_CASTLE_DOOR_1_STAR", vers_salle=False)
relier("LEVEL_GALERIE", hub, 0x0B, z, 0x0A)                                      # relie deux portes
```

Après chaque modification :

```bash
python3 outils/generer_salle.py
```

Recopie ensuite le dossier du mod dans le jeu.

**Règle des portes :** deux portes reliées sont comme les deux faces d'une même porte. L'une est tournée vers sa salle (`vers_salle=True`), l'autre vers son mur (`vers_salle=False`). Sinon, Mario ressort du mauvais côté.

**Étoiles nécessaires :** voir `PORTES_HALL` et `PORTES_GALERIE` en haut de `main.lua`.

**Textures :** le dictionnaire `TEX` en haut du générateur. Choix actuels :
- tomettes ocre `inside_09003000` (sols) ;
- pierre grise `inside_0900B000` (murs) ;
- planches de bois `inside_09003800` (plafonds) ;
- damier de marbre `inside_09004000` (plateformes) ;
- tapis rouge `inside_09005000` ;
- briques grises `fire_09006000` ;
- dallage `fire_09005000` ;
- briques rouges `fire_09004800` ;
- roche sombre `fire_09005800` ;
- lave `texture_waterbox_lava`.

Le générateur ne gère que les textures 32×32. `inside_09000000`, `09001000`, `09002000`, `09007000`, `09009000`, `0900A000` et `0900B800` n'ont pas ce format.

**Repères de taille :** Mario mesure environ 160 unités. Un saut simple monte d'environ 220 unités et un double saut d'environ 350.

## Structure

```
mods/chateau-secret/
├── main.lua                 ← portes du hall, secrets, étoiles requises, commandes
└── levels/
    ├── salle_secrete/       ← salle secrète (1 zone)
    └── galerie/             ← nouvelle aile (5 zones : galerie, lave, arène, labyrinthe, tour)
outils/generer_salle.py      ← générateur de niveaux
```

## Tests automatiques

`outils/tests/testeur_chateau.lua` parcourt tout le nouveau rez-de-chaussée en 31 étapes et écrit `TEST: OK` ou `TEST: ECHEC` pour chacune dans la console :
- l'entrée par le parc et la sortie ;
- chaque porte, les verrous à étoiles et à clé ;
- les 4 tableaux, le toboggan, l'aquarium et la trappe ;
- l'étage, le sous-sol, la cour et la Galerie.

`outils/tests/visite_chateau.lua` photographie chaque pièce.


`outils/tests/testeur.lua` est un mod de test. Il fait passer Mario par toutes les portes, vérifie les verrous à étoiles et le retour devant les portes du hall, puis écrit `TEST: OK` ou `TEST: ECHEC` pour chaque étape dans la console. `outils/tests/visite.lua` fait le tour des salles pour les captures d'écran (voir `docs/captures_salles.png`).

Pour l'utiliser, copie le fichier dans le dossier `mods` du jeu à côté de `chateau-secret`, active-le, puis lance une partie. Désactive-le pour jouer normalement.

## Notes techniques (pièges rencontrés)

- **Un `WARP_NODE` ne doit pas utiliser de variable Lua** (`LEVEL_GALERIE`) : le compilateur de niveaux de sm64coopdx plante au chargement du mod. Le générateur écrit donc le numéro du niveau (50, 51), et `main.lua` corrige la destination si un autre mod a décalé les numéros.
- **Un niveau de mod ne s'atteint depuis un autre niveau qu'avec `warp_to_warpnode` / `warp_to_level`** (DynOS), pas par un passage normal du jeu. Les passages entre salles d'un même niveau fonctionnent normalement.
- **Derrière une porte, il faut un couloir** : l'animation « pousser/tirer » fait avancer Mario à travers la porte. Les portes du hall sont posées contre un mur plein, elles jouent donc leur propre séquence (ouverture, fondu, warp).

## En cas de problème

- **Un niveau n'apparaît pas ou le jeu affiche une erreur au chargement du mod :** ouvre la console (touche `F1`). Les erreurs DynOS y apparaissent avec le nom du fichier en cause.
- **Une porte du hall est mal placée :** place-toi devant l'endroit voulu, tape `/secret pos`, puis ajuste `x`, `z` et `angle` dans `PORTES_HALL`.
- **Mario ressort d'une porte dans un mur :** vérifie la règle des portes ci-dessus.
