# L'île, la mer, le pont (troisième lot de la refonte)

Demandes du joueur : le bourg est une île, la mer est sans fin, on s'y noie si on va trop loin, une muraille et une vraie route à partir de la porte,
pas de chargement, « la sensation d'être dans un monde ouvert et pas enfermé dans une prison ». Plan validé : `audit_refonte.md`, partie 6.

## Le bourg
- **Au nord, une muraille** de tour en tour, de part et d'autre de la grande porte. Ses deux bouts descendent dans la mer. Dehors, un pied de rocher.
  Deux bastions, avec un escalier de pierre : de là-haut, on voit le pont, la mer et l'autre rive.
- **À l'ouest, au sud et à l'est, une plage**, à la place des collines. Les arbres restent en lisière, l'herbe finit dans le sable.
- **Au bout de la rue du sud, une terrasse** au-dessus de la plage : la toile du Jardin y est, face à la ville, la mer derrière elle.
- Plus aucun mur invisible.

## La mer
- Même hauteur partout (−0,80 m), au bourg et au Grand Pays : `outils/mer.py` peint le rivage (profondeur, où il y a de la mer, à combien on est de la terre),
  `shaders/mer.gdshader` la dessine jusqu'à l'horizon, `scripts/mer.gd` tient les règles.
- **Sans le bleu, c'est du papier.** On marche dessus. En s'éloignant, les vagues dessinées s'effacent, puis tout devient blanc : à 60 m, il n'y a plus rien de dessiné, et Plume ramène Ocre sur la plage.
- **Avec le bleu, on nage.** À partir de 35 m, les vagues grossissent ; à 50 m, Ocre se fatigue ; à 75 m, il coule. Il se réveille sur la plage. Il ne perd rien.
- Le long du pont (une fois la porte ouverte), on peut nager jusqu'à l'autre rive.

## Le pont
- 120 m de pierre, huit arches, un refuge à chaque pile, une tour au milieu avec un passage voûté. `outils/pont.py` le bâtit **deux fois, au même endroit** : le bourg et le Grand Pays ont chacun le pont en entier.
- **Sous la tour, on change de lieu.** L'autre moitié du monde se prépare pendant qu'on marche. Ocre, Plume et la caméra gardent leur place et leur élan : pas d'écran, pas d'arrêt. Le Grand Pays est le même repère, décalé de (43 ; 0 ; 302).
- La première fois qu'on passe la tour : la caméra s'élève, et on voit le pays entier.

## L'horizon
- `outils/lointains.py` fait de chaque lieu une petite maquette (quelques milliers de triangles) : du bourg, on voit le Grand Pays, les Collines, la Vallée et la Fête à leur vraie place ; du Grand Pays, on voit le bourg.
  Au crayon tant qu'on n'y est pas allé, puis aux couleurs trouvées.

## La Vallée à pied
- Un col dans ses collines, une route au sud-est du Grand Pays. Au bout du couloir de roche, un portail tenu par une barre, du côté du pays : on la soulève en arrivant à pied, et il reste ouvert (`verrou_vallee`).
- Les deux cols du Grand Pays (Collines, Vallée) **continuent au-delà du carré** : le chemin et l'échancrure vont jusqu'à la maquette du lieu (`grandpays.COLS`, `lointains.chemins`). Les tableaux de la Galerie deviennent des raccourcis.
