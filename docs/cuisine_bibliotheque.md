# La Cuisine et la Bibliothèque (salles de la Grande Galerie)

Elles remplacent la salle de lave (porte de gauche, zone 2) et l'arène des Goombas (porte de droite,
zone 3). Ce sont des lieux de type **hub** (lieux de passage) : une étoile ne fait pas sortir, une chute
ramène simplement au sol de la salle. Une étoile chacune, aux mêmes places dans la sauvegarde
(cours « Aquarium secret », bits 1 et 2) : les anciennes étoiles de ces salles restent comptées.

Coordonnées : x vers l'est, z vers le sud (la porte est au sud), y vers le haut. Mario mesure ~160.

## La Cuisine du château (zone 2, porte de gauche) — « Le bocal à cookies »

Mario est minuscule dans une cuisine géante. Salle de 4 400 x 4 400, 2 700 de haut.
Sol en carrelage, murs en faïence, plafond de bois.

| Élément | Où | Rôle |
|---|---|---|
| Pile de livres de cuisine | devant la cuisinière | marches pour monter sur la cuisinière (500) |
| **La cuisinière** | mur ouest, 500 de haut | dessus en fonte, 3 plaques rondes **brûlantes** (comme la lave) |
| 2 marmites de soupe | sur 2 plaques | soupe brûlante ; au-dessus, **la vapeur** |
| **La vapeur** | colonne au-dessus de chaque marmite | par bouffées (une marmite après l'autre) : Mario en l'air dans la vapeur est **porté vers le haut** |
| Étagère à épices | mur ouest, à 1 600 | on y arrive par la vapeur ; pots d'épices, pièces |
| **Les poêles du porte-casseroles** | entre l'étagère et le buffet | deux poêles suspendues qui bougent : une qui va et vient, une qui monte et descend |
| **Le buffet** | mur nord, 2 100 de haut | en haut, le bocal |
| **Le bocal à cookies** | sur le buffet | un bocal de verre (on voit l'étoile au travers) ; le couvercle posé à côté sert de marche ; l'étoile est sur les cookies, au fond |
| La table et sa chaise | côté est | détour : pièces, un 1-up, une assiette, des fruits |

Parcours : livres -> cuisinière (éviter les plaques) -> sauter près d'une marmite au bon moment ->
la vapeur monte -> étagère -> poêle 1 -> poêle 2 (elle monte) -> buffet -> couvercle -> bocal.

Pas de raccourci : rien de haut près du buffet ni de l'étagère (pas de saut mural possible), la table
est loin et basse (880).

## La Bibliothèque (zone 3, porte de droite) — « Le plus haut rayon »

Salle de 3 600 x 4 600, 3 000 de haut. Tous les murs sont des rayonnages de livres géants. Parquet,
tapis, tables de lecture. Deux livres volants (ceux du manoir de Boo) gardent les lieux.

| Élément | Où | Rôle |
|---|---|---|
| **Le livre d'or** | mur est, au ras du sol | un coup (poing, pied, plongeon) : 6 gros livres **sortent du rayon** l'un après l'autre et font un escalier ; ils restent **10 secondes** (tic-tac), puis rentrent |
| L'escalier de livres | mur est, de 200 à 1 100 | mène à la mezzanine |
| **La mezzanine** | tout le mur nord, à 1 250 | balustrade, pièces ; à l'ouest, l'échelle |
| **L'échelle roulante** | mur ouest, entre 1 300 et 2 600 | elle roule sans cesse le long du rayon, de la mezzanine jusqu'au sud de la salle ; on s'y accroche et elle nous emporte |
| **Le plus haut rayon** | mur ouest, au sud, à 2 680 | au bout de la course de l'échelle : monter en haut de l'échelle et sauter dessus ; un pupitre avec un livre ouvert, et l'étoile |

Parcours : livre d'or -> escalier de livres (avant qu'ils rentrent) -> mezzanine -> échelle (quand
elle est au nord) -> grimper en haut pendant qu'elle roule -> au sud, sauter sur le plus haut rayon.

Pas de raccourci : la mezzanine (1 250) et le rayon (2 680) sont hors d'atteinte depuis le sol et les
tables (400) ; le bas de l'échelle est à 1 300.

## Technique

- Géométrie : `outils/generer_salle.py`, `galerie()` (zones 2 et 3). Textures dessinées :
  carrelage, faïence, fonte, plaque chauffante, cuivre, soupe, verre, livres, parquet.
- Objets mobiles (acteurs) : la poêle (plateforme mobile, comme les plateaux de la Tour, liste
  `GAUFRETTES` de `main.lua`), le livre-marche, le livre d'or, l'échelle (modèle) + un poteau du jeu
  (`bhvPoleGrabbing`) qui bouge avec elle.
- Vapeur, livres et échelle : `salles_aile.lua`.
