# Retours sur le premier lot (24 décembre, 19 h) : reformulés, puis **validés par le joueur (« Oui c'est parfait tu peux faire ! »)**

1. **Le pigment** (la grosse goutte dans son anneau) garde sa vraie couleur avant qu'on l'ait : le jaune du clocher est jaune dans le monde gris. Pareil pour les autres. (`Objets.Pigment`, `vivant` 1 -> 2.)
2. **Les gouttes se ramassent toujours.** Grise ou d'une couleur connue : un quart de vie s'il en manque, jamais au-delà du maximum ; d'une couleur connue, elle remplit aussi son bocal. Validé : quatre gouttes = une pastille ; et pleine vie,
   plein bocal, elle disparaît quand même. (`monde.goutte`, `laissee`, `heros.soigne`.)
3. **Les éclats n'apparaissent qu'avec le jaune.** Au premier, Plume explique : ils rendent ses couleurs au lieu, on en aura besoin même quand on aura toutes les couleurs. (Aujourd'hui on en croise dès le Jardin, sans explication.)
4. **Atelier du développeur** : un onglet pour débloquer tous les gestes (`Jeu.geste`, étapes `don_*`).
5. **Bocal vide** : on ne peint plus, même en cliquant très vite. Cause : `heros._revient` rend 0,6 par seconde quand le bouton est relâché, et chaque clic dépense 0,25.
6. **Un trait plus fin au tout début**, qui s'élargit au fil de l'aventure ; plus il est large, plus il coûte (aujourd'hui `COUT_METRE` ne dépend pas de `Pinceaux.large()`). Attention : revoir la longueur de trait d'un bocal, les cercles, les lampions.
7. **La musique** passe en fondu d'un lieu ou d'une scène à l'autre (`Jeu.musique` remplace le morceau d'un coup).
8. **La scène du début** : le lit d'Ocre, et l'arrivée de Plume en papier qui traverse un peu le décor.
9. **Pendant un dialogue** : sous l'eau, on ne remonte pas (`_nage` tire vers la surface) ; aucun ennemi n'attaque (`blesser` ne regarde pas `histoire.scene`).

10. **Le visage d'Ocre** (demande du 24 décembre, « des expressions faciales un peu mieux ») : vingt expressions dans `scripts/mines.gd`, dessinées par `shaders/visage.gdshader`, choisies par
   `heros_modele._quelle` (ce qu'il fait), `hi.mine("triste")` (toute une scène), ou le troisième mot d'une réplique : `["plume", "Oh !", "surpris"]`. Sans ce mot, `Mines.ecoute` devine d'après le texte.

Les dix points sont codés, avec leurs essais (`regles`, `regles2`, `visage`).

La Galerie **dorée avec le jaune** : c'est ce que le joueur veut. Ne pas y revenir.
