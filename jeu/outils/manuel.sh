#!/bin/bash
# Refait le manuel du jeu, docs/manuel.pdf :  jeu/outils/manuel.sh <godot> [dossier des photos]     (il faut un écran, ou xvfb-run)
# SANS_PHOTOS=1 : garde les photos déjà prises, et refait seulement les pages.
G=$1; D=${2:-/tmp/manuel}; cd "$(dirname "$0")/.."; mkdir -p "$D"
X=""; [ -z "$DISPLAY" ] && X="xvfb-run -a -s '-screen 0 1400x1400x24'"
photo() { echo "$X '$G' --path . --resolution $1 --audio-driver Dummy -- --catalogue '$D' $2 > /dev/null 2>&1"; }
python3 outils/codes.py
"$G" --headless --path . --import > /dev/null 2>&1
if [ -z "$SANS_PHOTOS" ]; then
  L="jardin bourg clocher galerie maison_boulangerie maison_cave maison_pecheur maison_tailleur maison_biblio maison_enfants maison_envers maison_ocre vallee maison_observatoire reflet puits nuit grandpays collines mine fete coulisses reve livre sepia iles cuisine bibliotheque dernier dernier_nuit dernier_crayon dernier_page"
  { photo 640x360 donnees
    for l in $L; do photo 1400x1400 carte:$l; photo 1280x640 vue:$l; photo 480x480 "formes:$l objets:$l"; done
    for i in 0 1 2 3; do photo 480x480 figures:$i/4; done
    for m in eau papier herbe ciel miroir vitrail encre_mer voile ombre mots seche blanc verre; do photo 480x480 matiere:$m; done; } | tr '\n' '\0' | xargs -0 -P 4 -I{} bash -c {}
  # ce qui ne se voit bien qu'à sa place dans le lieu
  while read -r s; do photo 480x480 "situ:$s"; done <<'FIN' | tr '\n' '\0' | xargs -0 -P 4 -I{} bash -c {}
coulisses/lumiere,lit,projecteur,cintre,poursuite,ombre,mot,=velours,=suspendu,=sac_de_sable,=nuage_carton
vallee/geyser,craies,courant
jardin/croquis,nenuphars
bourg/moineaux,store,monte,draps,guirlande,passage,=guirlande
clocher/flamme
grandpays/curieux,cerfvolant
galerie/lutrin
bibliotheque/gardelivres
cuisine/vapeur,=plateau
dernier_page/place_vide,=titre
iles/=cerf
livre/pages,souffle,case,encre,=plateau,=plume_oie
mine/duel,=rails
fete/defi
reflet/ronds_eau
puits/courant_eau,bonde,niveau_eau,outremer
bourg/dechiree
fete/anneau!tout/don_compas
nuit/figure_ciel,riviere_lait,=cypres,=volute
maison_observatoire/lampes_cobalt,plafond_etoiles,oculaire,=maison_observatoire0
mine/etoile_tombee!tout/don_compas
reve/cauchemar,constellation
collines/fontaine_verte!vert
mine/papier!bleu
FIN
  # les écrans (scripts/essais.gd, les captures)
  E=$(python3 -c "import sys; sys.path.insert(0, 'outils'); import codes; print(' '.join(f for f, _ in codes.ECRANS))"); mkdir -p "$D/ecrans"
  for e in $E reperes2 ombre_f; do echo "$X '$G' --path . --resolution 1280x720 --audio-driver Dummy -- --captures '$D/ecrans' $e > /dev/null 2>&1; cp '$D/ecrans/$e.png' '$D/ecran_$e.png'"; done | tr '\n' '\0' | xargs -0 -P 3 -I{} bash -c {}
fi
python3 outils/manuel.py "$D"
rm -rf outils/__pycache__
