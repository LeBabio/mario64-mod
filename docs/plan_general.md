# Plan général du Château Secret

Ce document fixe trois choses : la **règle des portes**, la **progression en étoiles** (ce qui s'ouvre et
quand), et les **niveaux prévus** (combien, où). Les niveaux prévus sont des propositions : on les ajuste
au fur et à mesure.

## La règle des portes (comme dans le jeu)
| Porte | Signification |
|---|---|
| **Porte de bois** du château | libre |
| **Porte à étoile** | il faut des étoiles. Le chiffre est affiché quand le jeu a le modèle (1 ou 3) ; sinon une étoile seule, et le nombre s'affiche quand on essaie d'entrer |
| **Porte de métal** rouillée | la Tour (lieu à part, vieux et abandonné) |
| Porte en bois clair | seulement à l'intérieur d'un niveau à thème (la maison en pain d'épices) |

Les portes de retour (à l'intérieur des salles) sont toutes des portes de bois.

## Le château, étage par étage
```
2e étage ......... (prévu) un grand niveau-tableau de fin, ~60 étoiles
1er étage ........ Salon des Voyageurs (salle ronde) : relié au village par un tableau
                   (prévu) un niveau, ~40 étoiles, par un tableau du salon
Rez-de-chaussée .. Grande Galerie (3 tableaux + 4 salles), Tour, Arsenal, salle secrète
                   4e tableau de la galerie : la Mine de Cristal (25 étoiles)
Sous-sol ......... salle d'essai 3 (salle de l'est) → (prévu) un niveau, ~30 étoiles
Cour ............. Fontaine aux étoiles, route du château (et sa grotte)
                   (prévu) au bout de la route, le portail fermé → un niveau, ~80 étoiles
```

## La progression
Les seuils suivent ceux du jeu d'origine (1, 3, 8, 30, 50, 70) et viennent s'intercaler entre eux, pour
qu'il y ait toujours quelque chose de nouveau à ouvrir.

| Étoiles | Ce qui s'ouvre | Repère dans le jeu d'origine |
|---|---|---|
| 0 | Arsenal des Bob-ombs, salle secrète du hall | début |
| **1** | **Grande Galerie** (porte 1★), tableau des **Îles du ciel**, arène des Goombas | forteresse de Whomp (1★) |
| **3** | **Salle de lave** (porte 3★) | baie des pirates, glaces (3★) |
| **5** | **Fontaine aux étoiles** (pilonnage dans la fontaine de la cour) | |
| **8** | **Labyrinthe aux secrets**, tableau du **Glacier** | Bowser 1 (8★) |
| **12** | **Route du château** (porte du fond de la cour) | |
| **15** | tableau des **Collines Sucrées** (le grand niveau à 7 étoiles) | |
| **20** | **La Tour** (porte de métal du hall) | |
| **25** | tableau de la **Mine de Cristal** (4e tableau de la galerie, mur est ; 7 étoiles) | |
| ~30 | *(prévu)* niveau du sous-sol | Bowser 2 (30★) |
| ~40 | *(prévu)* niveau du 1er étage | |
| ~60 | *(prévu)* niveau-tableau du 2e étage | 3e étage (50★) |
| ~80 | *(prévu)* au-delà du portail de la route | escalier sans fin (70★) |

## Les niveaux prévus
| Où | Idée | Taille | Étoiles |
|---|---|---|---|
| 4e tableau de la galerie (mur est, en face des Collines) | **la Mine de Cristal** : carreau de la mine dehors, galeries dessous ; voir [`mine_conception.md`](mine_conception.md) | grand niveau, sélecteur de missions | 7 |
| Sous-sol (salle d'essai 3) | un niveau aquatique ou des égouts du château | grand niveau, sélecteur d'étoiles | 7 |
| 1er étage (Salon des Voyageurs, salle ronde) | une horlogerie, ou une bibliothèque géante | grand niveau, sélecteur d'étoiles | 7 |
| 2e étage | un niveau de fin dans le ciel (la suite de la Tour) | grand niveau, sélecteur d'étoiles | 7 |
| Bout de la route (portail) | le village au pied du château | niveau moyen | 3 à 5 |

Avec ces niveaux, le mod passerait de **24 à environ 55 étoiles** (31 avec la mine).

## Où ranger les étoiles
La sauvegarde du jeu a 7 places d'étoiles par cours. Les places libres (que le jeu d'origine
n'utilise pas) sont partagées entre les niveaux du mod :

| Cours du jeu | Places | Utilisées par |
|---|---|---|
| The End (n°25) | 0 à 6 | Collines Sucrées |
| Aquarium secret | 1 à 6 | salles de la galerie, Arsenal, grotte de la rivière |
| Château (étoiles secrètes) | 5 et 6 | salle secrète |
| Casquette d'invisibilité | 1 à 3 (4 à 6 libres) | Îles du ciel |
| Casquette de métal | 1 à 3 (4 à 6 libres) | Glacier |
| Arc-en-ciel | 1 à 3 (4 à 6 libres) | Fontaine aux étoiles |
| Bowser dans la lave | 1 à 6 | Mine de Cristal (missions) |
| Bowser dans les ténèbres | 1 (2 à 6 libres) | Mine de Cristal (100 pièces) |
| Bowser dans le ciel | 1 à 6 libres | |
| Tour de la casquette ailée | 1 à 6 libres | |
| Glissade de la princesse | 2 à 6 libres | |

Il reste donc **31 places** pour les niveaux suivants (assez pour quatre niveaux de 7 étoiles).

Les deux salles d'essai attendent toujours ta validation : leur emplacement deviendra l'entrée des
niveaux du sous-sol et du 1er étage.

## Commandes utiles
- `/etage haut`, `/etage bas` : monter ou descendre d'un étage ; `/etage sous-sol`, `rdc`, `1`, `2` : aller à un étage.
- `/porte galerie|tour|arsenal|route|salon|essai3` : aller devant une des nouvelles portes.
- `/niveau iles|glacier|bonbons|fontaine` : aller dans un niveau.
