# La Mine de Cristal : conception du niveau

Le quatrième tableau de la Grande Galerie (mur est, en face des Collines Sucrées, **25 étoiles**).
Un grand niveau en deux parties : **le carreau de la mine**, dehors, au pied de la montagne, et **les
galeries**, sous la montagne. En **format libre** : pas de sélecteur de missions, les 7 étoiles (dont celle des
100 pièces) sont là en même temps ; celles déjà prises sont transparentes.

## L'idée
Une vieille mine de cristal abandonnée. Dehors, le camp des mineurs : baraques, rails, wagonnets, une
grande tour d'extraction en bois (le **chevalement**) au-dessus du puits, et une **carrière** creusée
en gradins où rôde le **Wagonnet Fou**. Dedans, des galeries boisées qui débouchent sur une
**caverne immense**, un **lac souterrain** plein de cristaux, et tout au fond une **fonderie** dans
la lave.

Chaque région a sa mécanique, et plusieurs sont nouvelles dans le mod :
- **la cage d'ascenseur** du chevalement et du puits (elle monte quand on est dessus) ;
- **les wagonnets** qui roulent sur des rails au-dessus de la lave (on saute de l'un à l'autre) ;
- **la dynamite** : un mur fissuré qu'on fait sauter en lui lançant une Bob-omb ;
- **les cristaux chantants** : cinq cristaux cachés, chacun joue une note quand on le touche ;
- **le puits** : on peut sauter dedans depuis le haut du chevalement et tomber jusqu'au fond de la
  mine (dans l'eau), un raccourci risqué.

## Le carreau de la mine (zone 1, dehors)
```
                         nord : falaise de la montagne
      ┌───────────────────────────────────────────────────────┐
      │  terrils     │   entrée de la mine (portail boisé)    │
      │  (crassiers) │            ▲                           │
      │              │   ┌────────┴───────┐   ┌──────────────┐ │
      │  pont sur    │   │  CHEVALEMENT   │   │  CARRIÈRE    │ │
      │  tréteaux    │   │  (tour en bois │   │  en gradins, │ │
      │  au-dessus   │   │   sur le puits)│   │  rampe en    │ │
      │  du ravin    │   └────────────────┘   │  spirale,    │ │
      │              │                         │ Wagonnet Fou │ │
      │  dépôt       │   le camp : baraques,   │  au fond     │ │
      │  d'outils    │   rails, wagonnets,     └──────────────┘ │
      │              │   château d'eau                          │
      └──────────────┴──────────┬───────────────────────────────┘
                                │ la route de montagne (départ)
                             sud
```
- **Le camp** (au centre, y = 0) : sol de gravier, baraques des mineurs (on monte sur les toits),
  piles de caisses, rails et wagonnets à l'arrêt, un château d'eau, des panneaux.
- **Le chevalement** : une tour de poutres de 2 600 de haut au-dessus du puits, avec des paliers,
  des échelles (poteaux), une **cage d'ascenseur** qui monte au premier palier, puis une escalade
  de plus en plus aérienne (poutres étroites, Fly Guys). En haut, la grande roue de la poulie.
- **La carrière** (est) : une fosse en gradins de 1 500 de profondeur, une rampe en spirale qui
  descend le long des parois, des Whomps qui gardent les gradins. Au fond, l'arène du **Wagonnet Fou**.
- **Les terrils et le ravin** (ouest) : des collines de charbon, un ravin franchi par un pont de
  rails sur tréteaux, et un dépôt d'outils de l'autre côté.
- **L'entrée de la mine** (nord) : un portail de bois dans la falaise : on entre dans les galeries.

## Les galeries (zone 2, sous la montagne)
```
                      nord
      ┌──────────────────────────────────────────────────────┐
      │                 ┌──────────┐                         │
      │                 │ fond du  │ (eau ; cage qui remonte │
      │                 │  PUITS   │  au chevalement)        │
      │  LAC DE         └────┬─────┘                         │
      │  CRISTAL             │        ┌───────────────────┐  │
      │  (îles de      LA GRANDE      │  LA FONDERIE      │  │
      │  cristal,      CAVERNE        │  (en contrebas :  │  │
      │  Scuttlebugs)  (gouffre,      │  lave, wagonnets  │  │
      │                pont de rails, │  sur rails,       │  │
      │  ┄┄┄┄┄┄┄┄┄┄    échafaudages,  │  Thwomps, haut    │  │
      │  mur fissuré   Swoops)        │  fourneau)        │  │
      │  → le FILON                   └───────────────────┘  │
      │  SECRET              ▲                               │
      └──────────────────────┼───────────────────────────────┘
                 galerie d'entrée boisée (rails), depuis le carreau
```
- **La galerie d'entrée** : un long tunnel boisé (cadres de poutres tous les 400), avec des rails.
- **La Grande Caverne** : une salle immense (6 000 de large, 3 000 de haut), coupée par un
  **gouffre** (on tombe : on perd une vie). On le traverse par un pont de rails sur tréteaux ou en
  escaladant les échafaudages des parois. Des grappes de cristaux brillants partout, des Swoops.
- **Le lac de cristal** (ouest) : un lac souterrain avec des îles et des colonnes de cristal.
- **Le mur fissuré** (ouest, au bord de la caverne) : un panneau « DANGER : DYNAMITE », des
  Bob-ombs qui se promènent à côté. Derrière le mur : la **grotte du filon**, une géode de cristal.
- **La fonderie** (est, en contrebas, y = −1 500) : canaux de lave, **wagonnets** qui roulent sur des
  rails au-dessus de la lave, Thwomps qui écrasent le passage, crache-feu, Bullies. Au fond, le
  **haut fourneau**, qu'on escalade.
- **Le fond du puits** (nord) : un bassin d'eau au fond du grand puits (on y atterrit si on saute du
  chevalement). Une cage d'ascenseur remonte jusqu'au carreau.

## Les 7 étoiles
| # | Mission | Où, et ce qu'il faut faire |
|---|---|---|
| 1 | **Le sommet du chevalement** | Prendre la cage d'ascenseur jusqu'au premier palier, puis escalader la tour : échelles, poutres étroites, plateformes, Fly Guys. L'étoile est en haut, près de la grande roue. |
| 2 | **Le Wagonnet Fou de la carrière** | Descendre la carrière par les rampes (Whomps sur les gradins) et battre le Wagonnet Fou au fond : il charge, on l'esquive, il percute la paroi ou un rocher et reste sonné ; on le pilonne alors sur son chargement (trois fois, il charge de plus en plus vite). L'étoile apparaît au milieu de l'arène. |
| 3 | **Les cristaux chantants** | Cinq cristaux cachés dans les galeries (un dans la caverne, un sur une île du lac, un en haut des échafaudages, un au bord du gouffre, un dans la fonderie). Chacun joue une note ; au cinquième, l'étoile apparaît au-dessus du lac. |
| 4 | **Le haut fourneau** | Descendre dans la fonderie, traverser la lave sur les wagonnets en marche, passer sous les Thwomps, et grimper au sommet du haut fourneau. |
| 5 | **Les 8 pépites rouges** | Huit pièces rouges dans le carreau : toit d'une baraque, château d'eau, dans un wagonnet, sous le pont du ravin, sommet d'un terril, un gradin de la carrière, palier du chevalement, derrière le portail de la mine. L'étoile apparaît au milieu du camp. |
| 6 | **Le filon secret** | Un panneau parle d'un filon de cristal « derrière la roche fissurée ». Il faut prendre une Bob-omb et la lancer contre le mur fissuré : il saute, et derrière, l'étoile brille au fond d'une géode. |
| 7 | **100 pièces** | Pièces jaunes, rouges, ennemis, et des pièces bleues (interrupteur caché dans la galerie d'entrée). |

Toutes les étoiles sont prenables à chaque visite, dans l'ordre qu'on veut.

## Ennemis
- Carreau : Goombas et Bob-ombs dans le camp, Fly Guys autour du chevalement, Whomps sur les
  gradins de la carrière, le **Wagonnet Fou** au fond (boss du mod, à la taille de l'arène).
- Galeries : Swoops (chauves-souris) dans la caverne, Scuttlebugs (araignées) autour du lac,
  Bob-ombs près du mur fissuré, Thwomps, crache-feu et Bullies dans la fonderie.

## Textures (dessinées pour le mod)
Roche de la mine, roche sombre, gravier du camp, herbe sèche de montagne, planches, poutres,
traverses et rails, tôle rouillée, toit de tôle ondulée, charbon, roche à filons dorés, cristaux
bleus, roses et verts, mur fissuré, briques du haut fourneau. La lave et l'eau reprennent celles du
mod.

## Détails techniques
- **Les étoiles** : il ne reste plus de cours entièrement libre (les Collines ont pris le dernier).
  Les six missions prennent les étoiles n°1 à 6 du cours « Bowser dans la lave » (BITFS), dont le
  jeu d'origine n'utilise que l'étoile n°0 ; l'étoile des 100 pièces prend l'étoile n°1 du cours
  « Bowser dans le monde des ténèbres » (BITDW). Toutes comptent dans le total.
- **Pas de sélecteur** : la mine est en format libre (comme les futurs niveaux de l'aventure). On
  y entre directement, avec toutes ses étoiles.
- **Les mécaniques** : cage d'ascenseur, wagonnets et mur fissuré sont des objets du mod (avec
  collision), comme les gaufrettes mobiles des Collines. Le mur saute quand une explosion a lieu
  près de lui. Les cristaux chantants sont les « secrets » du jeu (comme les 5 caisses de l'Arsenal).
- **Le Wagonnet Fou** : un objet du mod (`bhvChateauWagonFou`, modèle `wagon_fou`) avec sa
  collision ; il remplace le Roi Whomp, trop grand pour l'arène et déjà dans le jeu. Son étoile
  sort par `spawn_default_star` au milieu de l'arène.
- **La lave** : le fond du ravin (y -1300) et du gouffre (y -1500) est une vraie surface de lave
  qui tue (au lieu d'un vide qu'on traversait).
