# Les Trois Époques : plan du niveau

Un **vrai niveau** (type « niveau », voir `CLAUDE.md`), derrière le **4ᵉ tableau de la mairie** de
Bourg-Champignon, ouvert avec toutes les autres étoiles du mod.

- Niveau n° 64, **3 zones** (une par époque), généré par `outils/aventure_epoques.py` ; logique dans
  `voyage_epoques.lua`.
- 7 étoiles (6 + les 100 pièces), rangées dans le carnet du mod (bits 16 à 22).
- Règles du type « niveau » : pièces gardées d'une époque à l'autre (`changer_zone`) ; une étoile fait
  ressortir du tableau (sauf les 100 pièces) ; une chute dans le gouffre tue ; « Quitter le niveau »
  ressort à plat ventre devant le tableau.

(Première version : deux époques seulement. Retour du joueur : trop simple, pas assez d'exploration ;
on passe à trois époques, avec des énigmes qui enchaînent les trois.)

## L'idée

Le **Val d'Antan**, aux **mêmes coordonnées**, à trois époques :

| | Zone 1 : **Le Chantier** | Zone 2 : **L'Âge d'or** (50 ans plus tard) | Zone 3 : **Les Ruines** (150 ans plus tard) |
|---|---|---|---|
| Lumière | matin, soleil franc | soleil doré, couleurs chaudes | soir, couleurs passées |
| La tour | un tiers des murs, échafaudages, grue | finie : balcon, gargouilles, horloge, toit pointu | en ruine, sans toit ; quelques pierres en saillie en haut |
| La place | terre battue, dalles empilées, le trou de l'apprenti | dallage neuf, la dalle commémorative du maître maçon, le coffre du trésorier | dallage fendu, le puits effondré (on peut y descendre) |
| Le puits | pas encore creusé (une margelle) | fermé par une grille | ouvert : un puits sec et une petite grotte au fond |
| La rivière, le lac | pleins | pleins | à sec |
| La grotte du lac | noyée | noyée (une poche d'air sous la voûte) | à sec, des stalagmites |
| Le pont | deux piles et une passerelle de planches | un pont de pierre | effondré au milieu |
| Le jardin | le potager, la parcelle vide, la rigole creusée | fleuri ; la vanne de la rigole | en ruine |
| Le gouffre | planches (1er et dernier passage) | dalles de pierre flottantes (2e passage) | piliers (3e passage) |

**Les sabliers** : une attaque au sol fait **avancer le temps d'une époque** : Chantier → Âge d'or →
Ruines → (le sablier se retourne) → Chantier. Mario arrive au même endroit. Les pièces sont gardées.
Pour revenir en arrière, il faut faire le tour (deux attaques au sol). Certains sabliers n'existent
qu'à une époque (en haut de la tour, sur les bornes du gouffre) : l'ordre des époques fait partie des
énigmes.

| Sablier | Où | Époques |
|---|---|---|
| 0 | la place | les trois |
| 1 | en haut des échafaudages / le balcon de la tour | les trois |
| 2 | la corniche de la grotte | les trois |
| 3, 4, 5 | les bornes du gouffre | 3 : Chantier ; 4 : Âge d'or ; 5 : Ruines |
| 6 | le jardin | les trois |
| 7 | au nord de la rivière | les trois |
| 8 | la 4ᵉ gargouille de la tour | Âge d'or |

Ce qui est fait reste fait **pour toujours** (carnet `epoques`) : bit 0 graine prise, 1 graine
plantée, 2 capsule scellée, 3 rigole ouverte, 4 clé trouvée, 5 clé rendue.

## Les 7 étoiles

| # | Nom | Comment |
|---|---|---|
| 0 | **Le sommet de la tour** | Chantier : on grimpe les échafaudages (des planches manquent) jusqu'au sablier du haut. → Âge d'or : on arrive sur le balcon de la tour finie ; quatre **gargouilles** montent en spirale jusqu'à un sablier. → Ruines : on est sur une pierre en saillie, tout en haut de la ruine ; encore quatre pierres, puis le sommet et l'étoile. Dans les Ruines, les pierres du bas sont tombées : on ne peut pas monter sans passer par l'Âge d'or. |
| 1 | **L'arbre de cent cinquante ans** | Ruines : la graine d'or au fond de la grotte à sec. → Chantier : on la plante dans la parcelle du jardinier (attaque au sol). → Âge d'or : le jeune arbre a soif ; la rigole est à sec, il faut **ouvrir la vanne** (attaque au sol sur la vanne, au bord de la rivière). → Ruines : un arbre géant, qu'on grimpe de branche en branche. Sans eau, il n'y a qu'une souche morte. |
| 2 | **La clé du puits** | Âge d'or : le trésorier a fait tomber la clé du coffre à travers la grille du puits. → Ruines : le puits est effondré et sec : on descend (corniches), et au fond, une petite grotte et la **clé rouillée**. → Âge d'or : on rapporte la clé au trésorier, il ouvre le coffre. |
| 3 | **La capsule de l'apprenti** | *Cachée.* Chantier : l'apprenti a mis son trésor dans un trou ; une attaque au sol fait glisser la dalle dessus. Âge d'or : devenu maître maçon, il raconte où il l'a cachée. Ruines : une dalle fendue comme les autres ; la bonne, au bon endroit, s'ouvre avec une attaque au sol. |
| 4 | **La traversée du gouffre** | Quatre passages, chacun n'existe qu'à une époque : planches (Chantier) → borne 1 (sablier du Chantier) → dalles flottantes (Âge d'or) → borne 2 (sablier de l'Âge d'or) → piliers (Ruines) → borne 3 (sablier des Ruines) → planches (Chantier) → l'îlot et l'étoile. Les sabliers avancent le temps : l'ordre colle. |
| 5 | **Les 8 pièces rouges du temps** | Le système du jeu (pièces rouges, étoile cachée au-dessus du cadran solaire) : 3 au Chantier, 3 à l'Âge d'or, 2 dans les Ruines. Le compte continue d'une époque à l'autre. |
| 6 | **100 pièces** | Pièces gardées d'une époque à l'autre. Ne fait pas sortir du niveau. |

## Les personnages (même Toad, textes selon l'époque)

| | Chantier | Âge d'or | Ruines |
|---|---|---|---|
| Place | le Gardien du temps : les sabliers avancent le temps | le Gardien : l'ordre des époques | le Gardien : « certains sabliers n'existent qu'à une époque » |
| | l'apprenti, près de son trou | le trésorier, près de son coffre | le vieux Toad du banc : le trésor sous la place, le puits |
| Ailleurs | le jardinier (la graine d'or) ; le chef de chantier (la tour) | le maître maçon (la capsule) ; le fils du jardinier (l'arbre a soif, la vanne) | l'arrière-petit-fils du jardinier (l'arbre) |

## Le 4ᵉ tableau de la mairie

- Trois bandes : le chantier, l'âge d'or, les ruines.
- **Voilé** au début (16 morceaux de toile) ; les morceaux tombent au fil des étoiles du mod.
- Il ne s'ouvre qu'avec **toutes** les autres étoiles du mod (69). Commandes de test : `/epoques`
  (va dans le niveau), `/epoques ouvrir`.

## Total

69 + 7 = **76 étoiles** dans le mod. Le menu Aventure a une 5ᵉ page « Le tableau secret » ; les noms
restent cachés (« ??? ») tant que le tableau n'est pas ouvert.
