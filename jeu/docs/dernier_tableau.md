# Le dernier tableau (chapitre 6)

*(Plan de travail. **Attention : il raconte la fin.**)*

## L'idée
Le Blanc n'est pas vide : **toutes les couleurs sont encore dedans**. C'est la règle de la lumière, à l'envers de celle de la peinture : rouge, vert et bleu ensemble font du blanc.
Pour voir quelque chose dans le dernier tableau, il ne faut donc plus peindre. Il faut **éclairer**.

## La lanterne et ses trois verres
- **La lanterne** prend sa flamme à la Lanterne du bourg, la toute première chose qu'Ocre a rallumée.
- **Trois verres** : rouge, vert, bleu. Un seul à la fois. **F** (croix vers le haut) change de verre ; en l'air, E (ou Y) le fait aussi, comme le couteau à Sépia.
- La lumière porte à une quinzaine de mètres autour d'Ocre.
- **Les vitraux** : des dalles, des murs et des marches de verre coloré. Un vitrail n'existe que si la lumière qu'il reçoit contient **toute** sa couleur. Sinon il n'en reste que le plomb, et on passe au travers.

| Vitrail | Il lui faut | Signe gravé |
|---|---|---|
| rouge | rouge | triangle |
| vert | vert | carré |
| bleu | bleu | rond |
| jaune | rouge + vert | triangle et carré |
| turquoise | vert + bleu | carré et rond |
| rose | rouge + bleu | triangle et rond |
| blanc | les trois | les trois |

- **Les lampes** : elles gardent la lumière qu'on leur donne. Un coup de pinceau sur une lampe, et elle prend la couleur du verre qu'on tient, pour toujours (ou jusqu'au prochain coup). Elle éclaire un grand rond autour d'elle.
  Avec une lampe rouge et le verre vert en main, les vitraux jaunes tiennent. C'est là que sont les énigmes : quelle couleur laisser derrière soi ?
- Un vitrail peut aussi **gêner** : une porte de verre bleu est un mur dans la lumière bleue.
- Les signes gravés servent à ceux qui distinguent mal les couleurs.

## Avant d'entrer : les trois phares
1. Au Jardin, sur le chevalet, le dernier tableau. Plume se déplie : il est le coin. Mais dedans, c'est si blanc qu'on n'y voit rien.
2. **La flamme** : la Lanterne du bourg, tout en haut du clocher (Safran prête la vieille lanterne de Garance).
3. **Trois phares éteints**, dans trois anciens lieux : le rouge à la Fête Foraine (derrière le chapiteau), le vert dans les Collines, le bleu dans la Vallée. Au pied de chaque phare, son verre ; puis un court chemin de vitraux de
   cette couleur jusqu'à la grosse lampe. Allumé, il envoie un rayon dans le ciel, qu'on voit de partout. L'ordre est libre.
4. Au Jardin, les trois rayons se croisent sur la toile. Rouge, vert et bleu : du **blanc**. La toile s'ouvre.

## Dedans : de tableau en tableau
Garance a essayé et effacé. Chaque essai est un tableau dans le tableau, de moins en moins savant, jusqu'à la toute première page.

| Zone | Ce qu'on voit | Ce qu'on apprend | Éclats |
|---|---|---|---|
| **1. Le grand essai** | un escalier de places et de colonnes, blanc sur blanc, parfait et vide | changer de verre en plein saut | 3 |
| **2. L'essai de la nuit** | tout est noir ; des ronds de lumière, des lampes | les lampes, et les mélanges : jaune, turquoise, rose | 3 |
| **3. L'essai au crayon** | les lieux du voyage, au trait, empilés : le clocher, le chêne, la montgolfière, la tour qui penche | tout ce qu'on sait faire ensemble | 3 |
| **4. La première page** | un dessin d'enfant, au crayon de cire : une maison, un soleil, une fleur plus haute que la maison | rien : on marche | |

Neuf éclats (trois par zone, numérotés 0 à 2 dans chacune), et 21 perles. Pas de gardien : **il n'y a rien à vaincre**. Les gommes, elles, sont nombreuses dans la zone 1 (ce sont ses doutes), plus rares ensuite, et absentes à la fin.

## La fin
- Sur la première page, au milieu, il y a un blanc en forme de bonhomme, avec un bras plus long que l'autre. Ocre a la même forme.
- Garance est assise devant une grande toile vide. Elle ne se retourne pas. Elle dit qu'elle ne sait plus par où commencer.
- **C'est au joueur** : la toile est au sol, immense, et on marche dessus. Le premier coup de pinceau fait une tache, de travers. Garance se lève. On peint comme on veut, avec les couleurs qu'on veut, et sous la
  peinture apparaissent les lieux du voyage : le monde entier, d'un seul coup d'oeil. À moitié peint, le reste vient tout seul.
- La tache reste. Garance signe à côté : « Fini. » *Un choix* : qui signe (Garance, Garance et Ocre, ou une tache).
- **La fête au bourg**, avec tous ceux qu'on a aidés, puis les noms, sur les cartes postales des lieux.
- Après : on continue à se promener. Garance est à l'Atelier, elle donne **le stylo en relief**, et le tableau est accroché à la Galerie.

## Comment c'est construit
- `scripts/lumiere.gd` : la lanterne, la lumière qui arrive en un point, et les objets (`Vitrail`, `Lampe`, `Phare`).
- `outils/dernier.py` : le lieu, avec ses quatre zones éloignées et les passages de l'une à l'autre.
- `scripts/finale.gd` : les scènes du chapitre, la grande toile, les noms.
- Essais : `lumiere` (la règle, les phares), `dernier`, `dernier2` (les éclats), `finale` (la toile, la fin, l'après).
