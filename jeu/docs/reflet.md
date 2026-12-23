# Le Reflet

Un tableau caché, au fond du lac de la Vallée du Miroir. Un lac immense et parfaitement plat, quelques îles, une tour. Garance n'a jamais
su s'il fallait le peindre le matin ou le soir. Alors elle a peint les deux : un de chaque côté de la toile, dos à dos, et l'eau au milieu.

## La règle (une seule)

- **L'eau est un miroir, mais elle montre l'autre monde.** Le matin, on y voit le soir, à l'envers ; le soir, le matin. Ocre n'y a pas de reflet.
- **En marchant, l'eau porte.** On va où l'on veut, à pied.
- **Si on saute et qu'on retombe dedans, on passe de l'autre côté**, et on ressort **aussi haut qu'on est tombé**.
- La fois d'après, l'eau porte de nouveau. Sauf si on appuie sur *Saut* juste avant de la toucher : on repasse, à la même hauteur (le **ricochet**).
- S'il y a un mur de l'autre côté, l'eau est dure : « toc ».

Un seul saut fait donc passer une seule fois. Rater ne coûte rien : on retombe sur l'eau, jamais dans le vide.
Pas de vol plané ici (pas un souffle d'air) : les énigmes sont des énigmes de hauteur.

## Les personnages

**Aube** (le matin) et **Brune** (le soir), deux sœurs jumelles, une maison chacune, la même. Elles ne se sont vues que dans l'eau.
Quand Aube saute, Brune saute aussi : elles se croisent, et chacune se retrouve chez l'autre. « On a essayé cent fois. Juste le bout du nez. »
Celle de l'autre monde suit Ocre sous ses pieds, la tête en bas, comme un reflet, et saute quand il saute.
Seul **midi** appartient aux deux : quand la cloche du matin et la cloche du soir sonnent en même temps.

## Le plan (nord en haut, -z)

```
                 la tour de midi (0, -58)
        l'escalier des deux mondes (-11, -46)
                                      l'île haute et son plongeoir (29, -13)
   le cratère (-33, 5)
                         les ronds dans l'eau (à l'est)
                         le ponton
                 la rive (0, 57), les deux maisons
```

## Les sept éclats

| n° | Nom | Comment |
|---|---|---|
| 0 | Le premier plongeon | L'éclat brille dans l'eau, au bout du ponton, et il n'y a rien au-dessus. Il est de l'autre côté. |
| 1 | L'île haute | Le soir, une île flotte à 10 m. Le matin, il y a un plongeoir de 12 m juste à côté. |
| 2 | L'escalier des deux mondes | Sept marches qui flottent, une sur deux dans chaque monde. Plonger de l'une fait remonter jusqu'à la suivante. |
| 3 | Les ronds dans l'eau | Huit anneaux, à passer de ricochet en ricochet, sans jamais se poser. |
| 4 | La chambre du milieu | Un cratère fermé le matin, ouvert le soir, avec un bassin au milieu. L'éclat du matin flotte trop haut pour qui saute du bassin : il faut plonger des corniches du soir. |
| 5 | Les deux cloches | La moitié de l'escalier de la tour est au matin, l'autre au soir. Sonner une cloche, plonger du haut de la tour, sonner l'autre avant qu'elle se taise : il est midi. |
| 6 | Les perles | Les douze perles orange, des deux côtés (il y a aussi quatre violettes et quatre bleues). |

**Récompense de midi : le ricochet.** Dans tous les lacs du jeu, un saut en longueur rebondit trois fois sur l'eau.

## Ce qui se remet en marche

Chaque éclat ouvre une facilité ou une vue (voir `reveils.gd`) : nénuphars, longue-vue, courant d'air vers la tour...
Après midi, l'eau montre enfin Ocre, et les deux sœurs habitent ensemble, d'un côté comme de l'autre.

## Technique

- `scripts/reflet.gd` : le passage, la caméra du miroir (une seconde vue, sous l'eau, retournée), qui est de quel côté.
- Dans le fichier du lieu, `cote: "matin"` ou `"soir"` sur les bâtis et les objets ; sans clé, ils sont des deux côtés. Le terrain est commun.
- Calques d'image : 1 (Ocre, ce qui n'a pas de reflet), 2 le matin, 3 le soir. La caméra voit 1 et son côté ; le miroir voit l'autre côté.
- `shaders/miroir.gdshader` : l'eau. En « dessin léger », l'image du miroir est plus petite.
- `outils/reflet.py` fabrique le lieu.
