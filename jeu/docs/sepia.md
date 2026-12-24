# Sépia, la ville aux trois couches (chapitre 5, seconde moitié)

*(Fait et jouable. Il parle de l'histoire, sans dire la fin.)*

## L'idée
Garance a peint Sépia à l'âge d'Ocre. Puis elle l'a trouvée de travers, et un soir elle a tout repeint en blanc, avec les gens dedans.
La ville est donc faite de **trois couches de peinture, l'une sur l'autre, au même endroit** :

| Couche | Ce qu'on voit | Ce qu'on peut y faire |
|---|---|---|
| **1. L'esquisse** (dessous) | du crayon sur du papier jauni : charpentes, échafaudages, une grue ; pas d'eau, pas de vitres | grimper dans les maisons encore ouvertes ; **changer le dessin**, et ce changement remonte dans les deux autres couches |
| **2. La peinture** (au milieu) | la vraie Sépia, couleur de pain d'épices : boutiques, canal, roue à eau, habitants | nager, parler, se servir de ce qui marche |
| **3. Le blanc** (dessus) | tout est recouvert : coulures durcies, canal bouché, portes murées, personne | marcher sur le canal, monter sur les coulures |

Pas de sabliers : c'est **le couteau** qui change de couche, n'importe où, **même en plein saut**. Un coup gratte la couche du dessus ;
sous l'esquisse il n'y a que la toile, alors le blanc recoule. L'ordre est donc toujours : blanc, peinture, esquisse, blanc...

- **Touche** : F, ou croix vers le haut. En l'air, parler (E, ou Y) le fait aussi, pour ne pas lâcher le stick.
- Le changement part d'Ocre en cercle (0,5 s). Les murs changent tout de suite. Si un mur apparaît là où il est, il ne gratte pas : « Il y a un mur, là-dessous. »
- Une petite pastille à trois couches, à l'écran, dit où l'on est.

## Le plan des lieux : une ville en pente, qui se traverse
On entre en bas et on finit en haut ; la rue tourne, passe sous des arches, sur des toits, le long d'un canal. Ce n'est pas une place carrée.

1. **La porte basse** : l'entrée, un pont-levis sur le fossé. On apprend à gratter.
2. **La rue des Fours** : elle monte en lacet entre les boutiques.
3. **Le canal et le moulin** : une longue courbe d'eau, une roue à aubes, un lavoir.
4. **Les toits** : on quitte la rue ; cheminées, lucarnes, linge, un chantier et sa grue.
5. **Le ravin** : la ville est coupée en deux. Pas de pont en entier, dans aucune couche.
6. **La place haute et la tour penchée** : l'horloge, puis la chambre de Garance tout en haut.

## Les sept éclats
| # | Nom | Comment | Difficulté |
|---|---|---|---|
| 0 | **La porte basse** | Blanc : la porte est murée. Peinture : elle est ouverte, mais le pont est levé. Esquisse : le pont n'est qu'une planche, mais la porte n'est pas percée. Il faut passer la planche, puis gratter devant la porte. | facile |
| 1 | **Le tilleul de la place** | Esquisse : colorier en vert un arbre à peine tracé. Peinture : il a poussé. Blanc : ses branches sont prises dans la peinture dure, on les monte comme un escalier. | moyen |
| 2 | **Sous le lavoir** | Peinture : plonger sous la grille du canal, retenir son chemin dans le noir, remonter dans une cour sans porte. Blanc : on y serait emmuré. | moyen |
| 3 | **La roue du moulin** | Se faire monter par une aube (peinture), gratter en haut : le grenier n'est ouvert que dans l'esquisse. | moyen |
| 4 | **Le ravin** | Quatre sauts : chaque appui n'existe que dans une couche. Il faut gratter en l'air, deux fois sur le dernier. | difficile |
| 5 | **Les quatre portraits** | Quatre habitants cherchent leur visage : leur esquisse est quelque part dans la ville, dans la couche du dessous. | exploration |
| 6 | **Les perles** | Les perles du lieu (16 en tout, réparties dans les trois couches). | exploration |

**Le Grand Buvard** : en arrivant sur la place haute, on réveille le tampon du bureau de Garance (`scripts/objets_buvard.gd`). Il est assis sur le mécanisme : tant qu'il a soif, les manivelles de l'horloge ne tournent pas.
Trois manches (une primaire, deux, puis les trois et le couteau), toujours dans la couche blanche, où tout ce qu'on peint se voit. Règles : `regles.md`. Ensuite il s'installe au bord de la place, et on s'assoit dessus.

**La fin du chapitre** : l'horloge de la tour n'a pas les mêmes aiguilles dans les trois couches. Mises à la même heure, elles ouvrent la chambre de Garance.

## Les habitants (peinture seulement)
Muscade la boulangère, Bistre l'horloger, Cannelle qui tient le lavoir, et Noisette, une petite fille qui dessine à la craie. Ils ne savent pas qu'on les a recouverts :
pour eux, c'est toujours le même soir. Dans le blanc, à leur place, il n'y a qu'une forme sous la peinture.

## Après Sépia : le couteau dans les anciens lieux
*(Idée, pas faite : les grosses gouttes sèches jouent déjà ce rôle.)* Des **croûtes de blanc** dans cinq anciens lieux (bourg, Vallée, Collines, Mine, Fête). Dessous : une perle, un croquis, un raccourci.

## Comment c'est construit
- `outils/sepia.py` : un seul terrain (`Pays`), et des bâtis avec la clé `couches` (par exemple `[2]` ou `[1, 2]`). Sans clé, le bâti est dans les trois.
- `scripts/couches.gd` : la couche en cours, le cercle qui s'ouvre, les corps qui s'allument et s'éteignent, le contrôle « il y a un mur là-dessous ».
- `shaders/bati.gdshader` : l'uniforme `couche` donne l'aspect (crayon, sépia, blanc) et le cercle ; le lavis du Livre fait déjà la moitié du travail.
- Ce qu'on change dans l'esquisse est une étape de la partie : gardé pour toujours.
- Essais : `sepia` (la traversée), `sepia2` (les éclats), `tampon` et `buvard` (un joueur automatique fait le combat en entier), et un contrôle qui essaie de gratter partout pour trouver les endroits où l'on se coincerait.
