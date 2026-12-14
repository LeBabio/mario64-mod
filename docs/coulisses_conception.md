# Les Coulisses : plan du niveau

Un **vrai niveau** (voir `CLAUDE.md`) : 7 étoiles, dont les 100 pièces, qui ne font pas sortir ;
une autre étoile fait ressortir de la toile ; une chute tue ; « Quitter le niveau » ressort à plat ventre.
On y entre par le **théâtre de Bourg-Champignon** (à l'ouest de la Grand-Place) : on saute dans la
toile peinte du fond de scène. Niveau 65, une seule zone, très longue : les pièces et les pièces
rouges (celles du jeu) se gardent partout.

Générateur : `outils/aventure_coulisses.py`. Lua : `mods/chateau-secret/voyage_studio.lua`.
Repère : le nord est vers les z négatifs.

## L'idée

Un studio de cinéma, la nuit, pendant un tournage. Chaque plateau est un décor qui fait illusion
**de face** ; derrière, ce ne sont que des planches, des échafaudages et des cordes. On traverse le
studio d'un bout à l'autre, en boucle : chaque lieu mène au suivant.

```
            (nord)
   ┌───────────────┐ ┌──────────────────────┐
   │ RUE DES LOGES │═│ PLATEAU 2            │
   │ (loges,       │ │ La Montagne          │
   │  costumes)    │ │ (clap, cintres)      │
   │       ║       │ └──────────║───────────┘
   │       ║       │     RAVIN DES DÉCORS (vide, grue)
   │  ┌────╨──────┐│ ┌──────────║───────────┐
   │  │ PLATEAU 3 ││ │ PLATEAU 1            │
   │  │ Le Château││ │ La Forêt de carton   │
   │  │ (+ les    ││ │ (échafaudages)       │
   │  │  dessous) ═╪═╪══╗ ALLÉE └──║───────────┘
   │  └───────────┘│   ╚═ DES ARTISTES (arrivée)
   └───────────────┘
```

1. **L'allée des artistes** (arrivée, au sud) : caravanes-loges, projecteurs, le fauteuil du
   réalisateur. Le régisseur (Toad) explique le studio. Le rideau de fer de l'ouest est fermé
   (le raccourci du plateau 3).
2. **Plateau 1, la Forêt de carton** : des arbres peints, puis une grande falaise peinte qui barre
   le hangar. On ne passe pas de face : il faut trouver la fente à l'est, passer **derrière le décor**
   et grimper les échafaudages jusqu'à la passerelle du haut, qui sort du hangar.
3. **Le ravin des décors** : une fosse sans fond où l'on jette les vieux décors. De la passerelle,
   on monte sur la nacelle d'une **grue de caméra** qui tourne, puis on descend de décor en décor
   (un panneau couché, une lune en carton, des caisses) jusqu'à la porte du plateau 2.
4. **Plateau 2, la Montagne** : une montagne en mousse, en terrasses, sous un ciel peint. En haut,
   les **cintres** : une passerelle tout autour du hangar, à 3 400 de haut, où l'on monte par la
   tour de régie (une rampe en spirale). Trois **taquets** y retiennent des décors suspendus.
5. **La rue des loges** : une rue en L, loges, portants de costumes, camion des costumes, et le
   magasin des accessoires (on monte sur son toit par des caisses).
6. **Plateau 3, le Château de façade** : un château peint, haut de 2 200, avec un donjon de 3 400.
   Ce n'est qu'une façade : derrière, une cheminée de planches étroite. Le plancher a une
   **trappe** : dessous, **les dessous de la scène** (contrepoids, plaque tournante) au-dessus du
   vide. Le levier du rideau de fer ouvre le raccourci vers l'allée (pour toujours).

## Les 7 étoiles (carnet, bits 23 à 29)

| n° | bit | Étoile | Comment |
|---|---|---|---|
| 0 | 23 | **Derrière le décor** | Plateau 1 : sur la crête de la falaise peinte (2 400 de haut), au bout ouest. On l'atteint par derrière : échafaudages, passerelle, puis une planche jusqu'à la crête (200 de large). |
| 1 | 24 | **Le nuage en carton** | Plateau 2 : sur le grand nuage, accroché sous le toit. Une attaque au sol sur chacun des trois taquets des cintres descend un décor (le soleil, la lune, le petit nuage). Les trois décors font un escalier depuis le sommet de la montagne (doubles sauts). Les décors descendus le restent **pour toujours**. |
| 2 | 25 | **La dernière prise** | Plateau 2 : une attaque au sol sur le clap géant lance la prise. Cinq marques au sol (croix rouges) s'allument l'une après l'autre ; il faut s'y poser à temps (10 s chacune), la dernière au sommet. « Coupez ! » : l'étoile apparaît au sommet. |
| 3 | 26 | **Le donjon de façade** | Plateau 3 : sur le donjon. De face, c'est un mur lisse. Derrière la façade, une cheminée étroite : on monte en rebondissant de mur en mur (3 400). |
| 4 | 27 | **Les dessous de la scène** | Plateau 3 : une attaque au sol sur la trappe, et on tombe dans les dessous. Contrepoids qui montent et descendent, plaque tournante, poutres, au-dessus du vide. L'étoile est au bout. |
| 5 | 28 | **Les 8 pièces rouges du studio** | Les pièces rouges du jeu, une ou deux par lieu. L'étoile apparaît au-dessus du fauteuil du réalisateur, dans l'allée. |
| 6 | 29 | **100 pièces en coulisses** | On reste dans le niveau. |

Pièces rouges : allée (toit d'une caravane), plateau 1 (derrière un arbre peint ; échafaudage),
ravin (nacelle de la grue), plateau 2 (cintres), rue des loges (toit du magasin des accessoires),
plateau 3 (balcon de la façade ; dans les dessous).

## Ce qui reste fait (carnet « coulisses »)

- bits 0, 1, 2 : le soleil, la lune, le petit nuage descendus ;
- bit 3 : le rideau de fer ouvert (raccourci plateau 3 -> allée).

## Habitants

Toads : le régisseur (allée), le machiniste (pied de la tour de régie, les taquets), le réalisateur
(près du clap), une actrice (rue des loges), le souffleur (plateau 3, la trappe). Goombas, Bob-ombs.
Dialogues 123 à 132, remplacés seulement pendant la visite.

## Le théâtre du Bourg (zone 5 du village)

À l'ouest de la Grand-Place, à la place de deux maisons du quartier bas : façade à colonnes,
affiches. Dedans : des rangées de fauteuils, une scène (400 de haut), des rideaux rouges, et au fond
la toile peinte (le studio, la nuit), où l'on plonge. Devant la toile, les deux points de sortie
(étoile : 0x2C ; chute ou « Quitter » : 0x1C). La porte : 0 étoile.
