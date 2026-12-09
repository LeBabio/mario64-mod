# Les Deux Époques : plan du niveau

Un **vrai niveau** (type « niveau », voir `CLAUDE.md`), derrière le **4ᵉ tableau de la mairie** de
Bourg-Champignon. On peut le déplacer ailleurs dans le mod plus tard : rien n'y dépend de la mairie,
sauf la sortie.

- Niveau n° 64, 2 zones, généré par `outils/aventure_epoques.py` ; logique dans `voyage_epoques.lua`.
- 7 étoiles (6 + les 100 pièces), rangées dans le carnet du mod (bits 16 à 22).
- Règles du type « niveau » : pièces gardées d'une époque à l'autre (`changer_zone`) ; une étoile fait
  ressortir du tableau (sauf les 100 pièces) ; une chute dans le vide tue ; « Quitter le niveau »
  ressort à plat ventre devant le tableau.

## L'idée

Le **Val d'Antan** existe à deux époques, aux **mêmes coordonnées** :

| | Zone 1 : **Autrefois** | Zone 2 : **Aujourd'hui** (cent ans plus tard) |
|---|---|---|
| Lumière | grand soleil, couleurs vives | soir doré, couleurs passées |
| La tour | en construction : un tiers des murs, des échafaudages, une grue | finie, puis en ruine : très haute, un balcon, du lierre, pas d'escalier |
| La rivière et le lac | pleins d'eau, une cascade | à sec : on marche dans le lit et au fond du lac |
| La grotte du lac | noyée (une poche d'air tout en haut) | à sec ; des stalagmites ont poussé en cent ans |
| Le jardin | un potager et son jardinier, une parcelle vide | un arbre géant... si on a planté la graine |
| La place | dallage neuf, l'apprenti maçon et sa capsule | dallage fendu, herbes folles |
| Le gouffre | passerelles de bois | piliers de pierre écroulés |

**Les sabliers** : des socles de pierre surmontés d'un sablier doré. Une attaque au sol dessus fait
basculer d'une époque à l'autre (éclair blanc, son de cloche). Mario arrive au même endroit, sur le
même sablier dans l'autre époque. Les sabliers existent toujours aux deux époques, et les pièces sont
gardées.

Ce que Mario fait dans le passé change le présent : la graine plantée devient un arbre, la capsule
scellée attend dans le sol. Ces actions sont gardées **pour toujours**, comme les autres objets de
quête du mod.

## Le plan (vu de haut, le nord en haut)

```
                 nord (z = -6500)
   +--------------------------------------------------+
   |              (collines)                          |
   |                 LA TOUR                 |falaise|
   |              (colline, sablier en haut   |  et   |
   |               des échafaudages)  grotte  |cascade|
   |                               (sous le lac)      |
   |  ~~~~~~~~~~~~~~~ rivière ~~~~~~~~~~~~ LE LAC ~~~~|
   |  ~~~~~~~~~~~~~~~ (pont) ~~~~~~~~~~~~ ~~~~~~~~~~~~|
   |   LE JARDIN       LA PLACE        |  LE GOUFFRE  |
   |   (parcelle)    (arrivée, cadran,  |  (sabliers  |
   |                  capsule, puits)   |   en chaîne) |
   +--------------------------------------------------+
                 sud (z = +6000)
```

- **La place** (au sud, centre (0, 4200)) : l'arrivée, le cadran solaire au centre (l'étoile des pièces
  rouges y apparaît), le puits, le premier sablier, le Gardien du temps (un Toad qui explique tout).
- **La rivière** traverse d'ouest en est (z de 1200 à 2200), sous le pont, jusqu'au lac.
- **La tour** (au nord, sur une colline).
- **Le jardin** (au sud-ouest).
- **Le lac** (à l'est), avec la grotte qui s'ouvre dans sa paroi nord et la cascade de la falaise est.
- **Le gouffre** (au sud-est) : un ravin sans fond.

## Les 7 étoiles

| # | Nom | Comment |
|---|---|---|
| 0 | **La tour du bâtisseur** | Autrefois, on grimpe les échafaudages jusqu'au sablier perché tout en haut. Aujourd'hui, ce sablier est sur un **balcon** de la tour en ruine, inaccessible d'en bas. Du balcon, des pierres en saillie montent en spirale jusqu'au cadran de l'horloge : l'étoile est au sommet. |
| 1 | **L'arbre de cent ans** | Aujourd'hui, au fond de la grotte (à sec), on trouve la **graine d'or**. Autrefois, on la plante (attaque au sol sur la parcelle du jardinier). Aujourd'hui, un arbre géant a poussé : on monte de branche en branche jusqu'à l'étoile, tout en haut. |
| 2 | **La grotte engloutie** | Autrefois, la grotte est noyée : on plonge dans le lac, on nage dans la grotte jusqu'à une **poche d'air** tout en haut, où attend un sablier. Aujourd'hui, ce sablier est sur une corniche, très haut au-dessus du sol de la grotte, et les stalagmites ont poussé : on saute de l'une à l'autre jusqu'à l'étoile. |
| 3 | **La capsule de l'apprenti** | *Étoile cachée.* Autrefois, l'apprenti maçon a creusé un trou dans la place pour sa capsule : une attaque au sol sur la dalle la referme (« Rendez-vous dans cent ans ! »). Aujourd'hui, une vieille dalle gravée d'une étoile est à cet endroit : une attaque au sol l'ouvre. Seul indice : un vieux Toad, aujourd'hui, parle d'un trésor « sous la place ». |
| 4 | **La traversée du gouffre** | Trois bornes à sablier au milieu du ravin, trop loin l'une de l'autre. Entre elles, des passerelles de bois qui n'existent qu'autrefois, et des piliers de pierre qui n'existent qu'aujourd'hui. Il faut changer d'époque à chaque borne pour traverser. |
| 5 | **Les 8 pièces rouges du temps** | 4 autrefois, 4 aujourd'hui. Le compte est commun aux deux époques. L'étoile apparaît au-dessus du cadran solaire de la place. |
| 6 | **100 pièces** | Pièces gardées d'une époque à l'autre. Ne fait pas sortir du niveau. |

Les objets permanents (carnet `epoques`) : la graine trouvée (bit 0), la graine plantée (bit 1), la
capsule scellée (bit 2).

## Les personnages

- **Le Gardien du temps** (place, aux deux époques) : les sabliers, l'attaque au sol.
- **L'apprenti maçon** (autrefois, à côté de son trou) : sa capsule.
- **Le vieux Toad** (aujourd'hui, sur un banc) : « mon arrière-grand-père a caché un trésor sous la
  place ».
- **Le jardinier** (autrefois) et **son arrière-petit-fils** (aujourd'hui) : la graine d'or.
- **Le chef de chantier** (autrefois, au pied de la tour) : « les échafaudages montent très haut... ».

## Le 4ᵉ tableau de la mairie

- Le tableau montre la même tour, coupée en deux : à gauche autrefois, à droite aujourd'hui.
- Il est **voilé** : couvert de 16 morceaux de toile écrue. Chaque fois qu'on trouve des étoiles du mod,
  des morceaux tombent (16 × étoiles trouvées / étoiles du mod, sans compter celles des Deux Époques).
- Il ne s'ouvre qu'avec **toutes** les étoiles du mod (les 69 autres). Avant, on rebondit dessus avec
  un message : « Le tableau n'est pas fini... (n / 69 étoiles) ».
- Commande de test : `/epoques` (va dans le niveau).

## Total

69 + 7 = **76 étoiles** dans le mod. Le menu Aventure a une 5ᵉ page « Le tableau secret » ; les noms
restent cachés (« ??? ») tant que le tableau n'est pas ouvert.
