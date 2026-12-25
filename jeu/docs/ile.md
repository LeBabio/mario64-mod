# L'île, la mer, le pont (troisième lot de la refonte)

Demandes du joueur : le bourg est une île, la mer est sans fin, on s'y noie si on va trop loin, une muraille et une vraie route à partir de la porte,
pas de chargement, « la sensation d'être dans un monde ouvert et pas enfermé dans une prison ». Plan validé : `audit_refonte.md`, partie 6.

## Le bourg
- **Au nord, une muraille** de tour en tour, de part et d'autre de la grande porte. Ses deux bouts descendent dans la mer. Dehors, un pied de rocher.
  Deux bastions, avec un escalier de pierre : de là-haut, on voit le pont, la mer et l'autre rive.
- **À l'ouest, au sud et à l'est, une plage**, à la place des collines. Les arbres restent en lisière, l'herbe finit dans le sable.
- **Au bout de la rue du sud, une terrasse** au-dessus de la plage : la toile du Jardin y est, face à la ville, la mer derrière elle.
- **On ne contourne pas la muraille** (demande du joueur, lot 6) : deux bras de récifs la prolongent dans la mer (`outils/recifs.py`), trop hauts et trop raides pour y grimper. Au large, le courant ramène vers le sud ;
  qui se retrouve quand même derrière (tombé du pont, par exemple) est ramené sur la plage par une vague (`mer.gd`, `au_nord`). Pas de plage au nord. Essai `contourne`.

## La mer
- Même hauteur partout (−0,80 m), au bourg et au Grand Pays : `outils/mer.py` peint le rivage (profondeur, où il y a de la mer, à combien on est de la terre),
  `shaders/mer.gdshader` la dessine jusqu'à l'horizon, `scripts/mer.gd` tient les règles.
- **Sans le bleu, c'est du papier.** On marche dessus. En s'éloignant, les vagues dessinées s'effacent, puis tout devient blanc : à 60 m, il n'y a plus rien de dessiné, et Plume ramène Ocre sur la plage.
- **Avec le bleu, on nage.** À partir de 35 m, les vagues grossissent ; à 50 m, Ocre se fatigue ; à 75 m, il coule. Il se réveille sur la plage. Il ne perd rien.
- On ne nage plus jusqu'à l'autre rive : c'est par la tour du pont qu'on passe.

## Le pont
- 120 m de pierre, huit arches, un refuge à chaque pile, une tour au milieu avec un passage voûté. `outils/pont.py` le bâtit **deux fois, au même endroit** : le bourg et le Grand Pays ont chacun le pont en entier.
- **Dans la Tour du Pli, on change de lieu** (lot 6) : une petite salle voûtée, six vitraux, deux grandes portes. Celle d'où l'on vient s'ouvre à l'approche, se referme derrière ; quand tout est fermé et que l'autre côté est prêt,
  on change de lieu (`scripts/sas.gd`, `Monde.glisser`), et l'autre porte s'ouvre. On ne voit jamais deux paysages d'un coup, ce qui permet à chacun d'être peint pour l'endroit d'où on le regarde. Demi-tour avant le milieu : on ressort d'où l'on vient. Essai `sas`.
  Le Grand Pays garde le même repère que le bourg, décalé de (43 ; 0 ; 302).
- La première fois qu'on sort de la tour : la caméra s'élève, et on voit le pays entier.

## L'horizon
- **Du bourg, le continent est peint** (lot 6) : `outils/panorama.py` calcule une image de toute la côte (montagnes, forêts, crayons géants, grand chêne, roue de la Fête, observatoire, cascade), en deux rangs et une brume, que
  `scripts/lointains.gd` (`panoramas`) pose sur de grands arcs, bien plus loin qu'avant ; `shaders/cote_peinte.gdshader` la délave, l'assombrit le soir, et la dessine au crayon tant que les couleurs manquent. Le pont continue en maquette jusqu'à la côte (`pont_nord`).
- Du Grand Pays, on voit le bourg en petit sur l'eau, trois cents mètres plus loin que sa vraie place (`N_SUD`), et le pont qui y mène.
- Les maquettes de `outils/lointains.py` ne servent plus qu'entre lieux voisins du même côté de la mer.

## La Vallée à pied
- Un col dans ses collines, une route au sud-est du Grand Pays. Au bout du couloir de roche, un portail tenu par une barre, du côté du pays : on la soulève en arrivant à pied, et il reste ouvert (`verrou_vallee`).
- Le col de la Vallée **continue au-delà du carré** (les Collines, elles, sont dans le pays depuis le lot 6) : le chemin et l'échancrure vont jusqu'à la maquette du lieu (`grandpays.COLS`, `lointains.chemins`). Les tableaux de la Galerie deviennent des raccourcis.
