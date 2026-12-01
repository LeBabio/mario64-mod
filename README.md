# Mario 64 Mod : Château Secret

Mod pour **sm64coopdx**, la version PC de Super Mario 64 (60 FPS, écran large, mods Lua).
On garde le jeu d'origine, ses textures et ses objets, et on y ajoute des salles, des niveaux et des secrets.

> La ROM n'est **jamais** dans ce dépôt. Le jeu la demande lui-même au premier lancement.

## Contenu actuel

- **Une salle secrète** accessible depuis le hall du château, construite avec les textures du château.
- **2 nouvelles étoiles** :
  - une étoile en haut d'une ascension de plateformes ;
  - une étoile qui apparaît après avoir ramassé les **8 pièces rouges** cachées dans la salle.
- Un **tuyau** pour ressortir de la salle.

**Le secret :** dans le hall, au centre, sur l'emblème au sol, fais **3 pilonnages de suite** (saut puis Z).
Des étincelles marquent l'endroit tant que les deux étoiles n'ont pas été trouvées.

## Installation

1. Télécharge **sm64coopdx** (Windows ou Linux) depuis la page *Releases* de son dépôt GitHub (`coop-deluxe/sm64coopdx`).
2. Lance-le une première fois et donne-lui ta ROM US (`.z64`) quand il la demande.
3. Copie le dossier `mods/chateau-secret` de ce dépôt dans le dossier de mods du jeu :
   - **Windows** : `%appdata%\sm64coopdx\mods\`
   - **Linux** : `~/.local/share/sm64coopdx/mods/`
4. Dans le jeu : **Host** → **Mods** → active **Château Secret** → lance la partie.

Au premier chargement, le jeu compile la salle (`levels/salle_secrete/`) en un fichier `.lvl`. C'est normal.

## Commandes de test

Tape-les dans le chat du jeu (touche `T` par défaut) :

| Commande | Effet |
|---|---|
| `/secret go` | Va directement dans la salle secrète |
| `/secret pos` | Affiche la position de Mario (pour déplacer le secret ou placer des objets) |

## Modifier la salle ou en créer de nouvelles

La salle est décrite en Python dans `outils/generer_salle.py`, sous forme de boîtes :

```python
q += piece(-1500, 1500, 0, 1800, -2600, 1400)   # la pièce : X min/max, Y min/max, Z min/max
q += bloc(-300, 300, 0, 250, -300, 300)          # une plateforme
objets = [ obj("E_MODEL_STAR", 0, 1250, -2250, "bhvStar", 5 << 24), ... ]
```

Après chaque modification :

```bash
python3 outils/generer_salle.py
```

Recopie ensuite le dossier du mod dans le jeu. Le script supprime l'ancien `.lvl` pour que le jeu recompile la salle.

**Changer les textures :** modifie le dictionnaire `TEXTURES` en haut du script. Toutes les textures 32×32 du château sont utilisables :
`inside_09003000`, `inside_09003800`, `inside_09004000`, `inside_09004800`, `inside_09005000`, `inside_09005800`, `inside_09008000`, `inside_09008800`, `inside_0900B000`.

**Repères de taille :** Mario mesure environ 160 unités. Un saut simple monte d'environ 250 unités et un double saut d'environ 400.

## Structure

```
mods/chateau-secret/
├── main.lua                      ← logique : secret du hall, déclaration du niveau, commandes
└── levels/salle_secrete/         ← niveau généré (géométrie, collisions, objets)
outils/generer_salle.py           ← générateur de salles
```

## En cas de problème

- **La salle n'apparaît pas ou le jeu affiche une erreur au chargement du mod :** lance le jeu depuis un terminal, ou consulte la console (touche `F1` dans le jeu). Les erreurs DynOS y apparaissent avec le nom du fichier en cause. Copie-les-moi.
- **Le secret ne se déclenche pas :** va sur l'emblème du hall, tape `/secret pos`, puis reporte X et Z dans `SECRET_X` et `SECRET_Z` en haut de `main.lua`.
- **Une texture est moche :** change-la dans `TEXTURES`, puis relance le générateur.

## Prochaines étapes

- Remplacer l'intérieur du château par une version agrandie, avec de nouvelles portes et salles, modélisée dans **Blender** avec le plugin **Fast64**.
- Créer de vrais niveaux (extérieurs, ciel, eau) avec Fast64.
- Ajouter de nouveaux objets et ennemis en Lua.
