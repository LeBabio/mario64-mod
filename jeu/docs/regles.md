# Les règles du jeu

On ne copie plus Mario 64 : on garde les bonnes idées, et tout part d'une seule question, **qu'est-ce qu'on fait avec un pinceau ?**

## Une seule chose à surveiller : la peinture
La **palette** d'Ocre a six puits de peinture. C'est à la fois sa vie, son outil et sa monnaie.

| | |
|---|---|
| Une **goutte** ramassée | +2 de peinture (un puits = 8) |
| Peindre un mètre de sol | 0,75 |
| Repeindre une maison | 6 |
| Un choc (tache, gomme) | un puits ou plus, et des gouttes éclaboussent autour : on peut les reprendre |
| Tomber dans le vide | un puits, et on revient au dernier sol sûr |
| Palette vide | Ocre pâlit et se réveille au début du lieu, palette pleine. Aucun éclat perdu. |

- Le **dernier puits** ne sert jamais à peindre : on ne peut pas se mettre à terre tout seul.
- Palette pleine, les gouttes en trop vont dans le **bocal** : c'est l'argent de la boutique de Mimosa.
- La boutique vend de la force (un puits de plus, une brosse large) et des tenues (bérets, blouses).

## Peindre
Bouton pinceau tenu (RT, clic droit ou K) : une traînée derrière Ocre. Appui devant une maison du bourg : elle prend la couleur, pour toujours.
Le croisillon, C ou Tab change de couleur. Chaque pigment retrouvé ajoute sa couleur à la palette, **et chaque couleur fait quelque chose** :

| Couleur | Peinte au sol | État |
|---|---|---|
| **Ocre** | rend au sol ses vraies couleurs | fait |
| **Jaune** | lumière : les taches sont éblouies, s'arrêtent et ne font plus mal | fait |
| **Bleu** | glisse : on court presque moitié plus vite | fait |
| **Vert** | pousse : un tapis de feuilles qui fait rebondir ; sur un mur, un lierre qu'on escalade ; les bourgeons s'ouvrent et lancent Ocre | fait |
| **Rouge** | chaleur : brûle les murs de papier, allume les braséros ; dans l'air chaud, Plume porte Ocre et il plane (saut tenu) | fait |
| **Violet** | ombre : on marche sur les ombres, on voit ce qui est caché | à faire (chapitre 4) |

Plus tard, les **mélanges** : deux traînées qui se croisent (jaune + bleu, bleu + rouge...) font une troisième couleur.

## Les éclats et les lieux
- Un **éclat** repeint pour de bon un coin du lieu. Un **pigment** rend une couleur au monde entier.
- Au bourg, repeindre les sept maisons de la place donne un éclat.
- Un lieu n'est pas obligé de suivre un modèle (nombre d'éclats, gouttes rouges...) : il a les défis qui vont avec son idée.
- Les niveaux du mod sont des **idées**, pas des plans à recopier.

## Le dessin
- Tout est **sculpté, rond et lisse** (`outils/bati.py`) : plus rien en blocs. Les maisons sont à la taille d'Ocre (1,50 m) : une porte fait 2,15 m, un étage 3 m.
- Un lieu a une forme qu'on reconnaît vu du ciel. Le bourg est une palette ; le lac est le trou du pouce.
- Les couleurs dominantes d'un lieu sont celles déjà retrouvées à ce moment du jeu : une couleur qui manque reste grise.
