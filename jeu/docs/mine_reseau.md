# Le réseau de la nouvelle Mine (notes de travail, lot 6d)

Le plan envoyé au joueur est `nouvelle_mine.md`. Ici : ce que le constructeur suivra. La conduite est écrite et essayée (`scripts/wagonnet.gd`, essai `wagonnet`, sur un circuit provisoire).

## Ce qui change par rapport au schéma
Trois destinations et deux couleurs : le même aiguillage ne peut pas mener au puits et à la galerie noire en jaune. Donc le puits se prend **en route** : jaune au premier aiguillage, bleu au second. C'est justement « jaune dans le tunnel, puis bleu en pleine course ».

## Les nœuds
- **gare** (0, 84), y = 0 ; **A** (-24, 26), y = 0, au pied de la cabine de Grenat ; **X** (-34, -6), y = 1 ; **forge** (-10, -66), y = 8 ; **puits** (76, 14), y = 4.

## Les voies
| Voie | De, vers | Couleur | Ce qu'il y a |
|---|---|---|---|
| gare | gare, A | toutes | la leçon : une ligne droite dans le noir |
| tunnel | A, X | jaune | le noir, deux virages |
| noire | X, forge | jaune | la boucle, le soufflet 1, puis la montée |
| lac | A, A | bleu | un tremplin au-dessus de l'eau, le soufflet 2, retour |
| gouffre | X, puits | bleu | un tremplin au-dessus du gouffre, tout près du pilier |
| spirale | puits, sommet | bleu | deux tours et demi, de y = 4 à y = 26 (9 % de pente) ; le soufflet 3 en haut |
| retour | puits, A | toutes | le tour du gouffre par le sud |
| raccourci | A, forge | vert | deux trous à bondir, droit au-dessus du gouffre |
| murée | forge, bout | rouge | le barrage de papier |
| réserve | gare, bout | violet | les barreaux |
| descente | forge, gare | toutes | la grande descente : un aiguillage à chaque salle |

## Règles pour poser une voie
- Un point tous les 50 cm. Au moins 8 m entre un aiguillage et un trou, et 8 m de ligne droite avant un tremplin (11 m/s au bord : il faut 5,5 m d'élan depuis l'arrêt).
- Trou à bondir : 4,5 m au plus. Tremplin : 9 m au plus.
- Un aiguillage a toujours une sortie pour qui n'a que le jaune et le bleu.
- Tout ce qui est nécessaire au rouge se fait sans le vert.
- Une cloche par salle ; à pied, on peut toujours revenir à une cloche.

## Reste à faire
Le modèle du wagonnet, les signaux des aiguillages, les barrages, les cloches, Grenat ; puis le lieu (`outils/mine.py`), les éclats, perles, soufflets et lampes ; les anciennes parties ; la carte, les codes, les essais, la livraison.
