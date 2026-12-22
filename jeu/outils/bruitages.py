"""Les bruitages et les ambiances, fabriqués avec ElevenLabs (génération de sons à partir d'une phrase).

    ELEVENLABS_CLE=... python3 bruitages.py [nom ...]      # sans nom : tout ce qui manque
La clé se lit dans l'environnement, elle n'est jamais écrite ici. Les sons générés sont dans le dépôt (assets/sons/*.ogg) : pas besoin de la clé pour jouer.
Un son peut avoir plusieurs variantes (nom_1, nom_2...) : le jeu en tire une au hasard. Tant qu'un .ogg manque, le jeu garde le .wav de composer_sons.py.
"""
import json
import os
import subprocess
import sys
import tempfile
import urllib.request
from concurrent.futures import ThreadPoolExecutor

SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sons")
JEU = ", for a cozy hand-painted 3D cartoon adventure game, clean, dry, no music, no voice"
# nom : (phrase, durée en secondes, variantes, volume visé en dB, fidélité à la phrase)
SONS = {
    "saut": ("light cartoon character jump, soft cloth whoosh with a tiny springy lift", 0.5, 3, -20, 0.5),
    "saut2": ("cartoon character second jump, brighter cloth whoosh with a springy lift", 0.5, 2, -19, 0.5),
    "saut3": ("cartoon character big triple jump, joyful airy whoosh rising with a spin", 0.8, 2, -18, 0.5),
    "mur": ("shoes kicking off a stone wall, short scuff and push", 0.5, 2, -20, 0.6),
    "pas": ("single soft footstep of a small leather boot on a dirt path", 0.5, 4, -27, 0.7),
    "pas_herbe": ("single soft footstep of a small boot in short grass", 0.5, 4, -27, 0.7),
    "pas_pierre": ("single footstep of a small leather boot on cobblestone", 0.5, 4, -27, 0.7),
    "pas_bois": ("single footstep of a small boot on a hollow wooden plank", 0.5, 4, -26, 0.7),
    "pas_papier": ("single footstep on thick crumpled drawing paper", 0.5, 4, -27, 0.7),
    "chute": ("small character landing on both feet on the ground, soft thud", 0.5, 3, -21, 0.6),
    "pilon": ("heavy cartoon ground pound impact, deep thud with dust", 0.9, 2, -14, 0.6),
    "elan": ("quick fast whoosh of a body diving through the air", 0.5, 2, -20, 0.6),
    "pinceau": ("big wet paintbrush swung fast through the air, soft swish with a few paint drops", 0.5, 3, -20, 0.6),
    "peinture": ("wet paint brush sliding on canvas, thick creamy paint stroke", 0.6, 4, -25, 0.6),
    "goutte": ("tiny bright water drop pop, cute collectible pickup", 0.5, 3, -22, 0.5),
    "vermillon": ("rare collectible pickup, sparkling glass chime with a round paint drop", 0.9, 1, -18, 0.5),
    "splotch": ("ink blob creature bursting into paint, wet cartoon splat", 0.7, 3, -17, 0.6),
    "mal": ("cartoon character bump, dull thud with a paint splash, not painful", 0.6, 2, -17, 0.6),
    "plouf": ("small character diving into a pond, splash", 1.1, 2, -17, 0.6),
    "nage": ("single gentle swimming stroke in calm water", 0.8, 3, -24, 0.6),
    "miroir": ("large glass mirror resonating like a singing crystal bowl, magical shimmer", 2.2, 1, -17, 0.5),
    "toile": ("jumping into a magic painting, canvas ripple and airy paint swirl whoosh", 1.6, 1, -16, 0.5),
    "menu": ("soft wooden click, small paint brush tapped on a glass jar", 0.5, 2, -24, 0.6),
    "vent": ("ominous huge gust of wind blowing white paper sheets away, rising then fading", 4.5, 1, -14, 0.5),
    "porte": ("old heavy wooden door unlocking and opening with a gentle creak", 1.4, 1, -18, 0.6),
    "tic": ("single tick of a small wooden clock", 0.5, 1, -27, 0.7),
    "feuille": ("springy bounce on a big leaf, rubbery plant boing with leaves rustle", 0.7, 2, -18, 0.5),
    "pousse": ("plants growing very fast, leaves unfolding and vines creaking, magical", 1.5, 1, -18, 0.5),
    "feu": ("brazier catching fire, whoosh of flames then short crackle", 1.5, 1, -17, 0.6),
    "papier": ("large sheet of paper burning up and crumbling to ash", 1.8, 1, -17, 0.6),
    "fusee": ("distant single firework burst with soft crackle", 1.8, 3, -15, 0.6),
    "gomme": ("huge rubber eraser block slamming on the ground, dull rubbery thump", 0.7, 2, -16, 0.6),
    "soufflet": ("giant leather forge bellows pumping one big breath of air", 1.8, 1, -16, 0.6),
    "plane": ("paper wings gliding, steady soft air and paper flutter", 2.0, 1, -25, 0.6),
    "engrenage": ("big wooden clock gears turning slowly, deep wooden clunk", 1.5, 1, -22, 0.6),
    "ballon": ("rubber balloon pop, cheerful fairground", 0.5, 3, -18, 0.6),
    "carillon": ("small town church bell ringing once, warm bronze", 3.0, 1, -17, 0.6),
    "parle": ("one short cute mumbled syllable by a small wooden puppet, gibberish, friendly", 0.5, 6, -22, 0.4),
}
# les ambiances : elles tournent en boucle, tout doucement, sous la musique
AMBIANCES = {
    "a_jardin": "calm country garden in the morning, a few birds, light breeze in leaves, seamless ambience",
    "a_bourg": "peaceful small village square ambience, distant quiet market murmur, birds, fountain far away",
    "a_vallee": "mountain lake ambience, tiny waves on the shore, light wind, distant birds",
    "a_collines": "green hills in summer ambience, crickets, breeze in tall grass, songbirds",
    "a_mine": "large crystal cave ambience, slow water drips with long echo, faint crystal hum",
    "a_fete": "distant happy fairground ambience, soft crowd murmur and laughter, mechanical rides creaking",
    "a_blanc": "empty white world ambience, faint cold wind and dry paper rustling, very quiet",
    "a_dedans": "quiet museum hall interior, soft room tone, faint wooden creaks",
}


def demande(texte, duree, fidelite, boucle=False):
    corps = {"text": texte[:450], "duration_seconds": duree, "prompt_influence": fidelite, "model_id": "eleven_text_to_sound_v2"}
    if boucle:
        corps["loop"] = True
    r = urllib.request.Request("https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_128", json.dumps(corps).encode(),
                               {"xi-api-key": os.environ["ELEVENLABS_CLE"], "Content-Type": "application/json"})
    with urllib.request.urlopen(r, timeout=120) as f:
        return f.read()


def range_(mp3, nom, db, boucle=False):
    """Coupe les silences du début et de la fin, met tout le monde au même volume, écrit un ogg."""
    with tempfile.NamedTemporaryFile(suffix=".mp3") as t:
        t.write(mp3)
        t.flush()
        coupe = "" if boucle else "silenceremove=start_periods=1:start_threshold=-45dB,areverse,silenceremove=start_periods=1:start_threshold=-50dB,afade=t=in:d=0.03,areverse,"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", t.name, "-af", coupe + "aformat=channel_layouts=%s,alimiter=limit=0.95" % ("stereo" if boucle else "mono"),
                        "-ar", "44100", os.path.join(SORTIE, nom + ".tmp.wav")], check=True)
    w = os.path.join(SORTIE, nom + ".tmp.wav")
    m = subprocess.run(["ffmpeg", "-i", w, "-af", "volumedetect", "-f", "null", "-"], capture_output=True, text=True).stderr
    moy = float(m.split("mean_volume:")[1].split()[0])
    pic = float(m.split("max_volume:")[1].split()[0])
    gain = min(db - moy, -1.0 - pic)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", w, "-af", "volume=%.2fdB" % gain, "-c:a", "libvorbis", "-q:a", "5", os.path.join(SORTIE, nom + ".ogg")], check=True)
    os.remove(w)


def fait(x):
    nom, texte, duree, db, fid, boucle = x
    try:
        range_(demande(texte, duree, fid, boucle), nom, db, boucle)
        return nom, None
    except Exception as e:
        d = e.read().decode()[:200] if hasattr(e, "read") else ""
        return nom, "%s %s" % (e, d)


if __name__ == "__main__":
    voulus = sys.argv[1:]
    liste = [("%s_%d" % (n, i + 1) if v > 1 else n, t + JEU, d, db, f, False) for n, (t, d, v, db, f) in SONS.items() for i in range(v) if not voulus or n in voulus]
    liste += [(n, t + ", no music", 22, -32, 0.5, True) for n, t in AMBIANCES.items() if not voulus or n in voulus]
    liste = [x for x in liste if voulus or not os.path.exists(os.path.join(SORTIE, x[0] + ".ogg"))]
    with ThreadPoolExecutor(3) as ex:
        for nom, err in ex.map(fait, liste):
            print(nom, err or "ok", flush=True)
