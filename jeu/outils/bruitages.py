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

import numpy as np

SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sons")
JEU = ", for a cozy hand-painted 3D cartoon adventure game, clean, dry, no music, no voice"
# nom : (phrase, durée en secondes, variantes, volume visé en dB, fidélité à la phrase)
SONS = {
    "chien": ("small cute cartoon puppy barking happily twice, high pitched, friendly", 0.9, 2, -17, 0.6),
    "miaou": ("tiny shy kitten meowing once, very cute and small", 0.8, 2, -18, 0.6),
    "ronron": ("small cat purring softly, happy and warm", 2.2, 1, -20, 0.6),
    "grelot": ("tiny silver jingle bell tinkling twice, very soft and far", 0.8, 1, -26, 0.6),
    "source": ("small spring of water starting to flow out of a stone fountain, happy gurgle then a steady trickle", 2.2, 1, -18, 0.6),
    "remous": ("paint swirling faster and faster in a big stone basin, liquid whirlpool rising, magical shimmer at the end", 3.6, 1, -16, 0.5),
    "roue": ("big wooden prize wheel being pushed, whoosh with a few quick wooden clicks", 0.9, 2, -18, 0.6),
    "voile": ("large light silk curtain sliding on a wooden rail, soft fabric swish", 0.9, 2, -19, 0.6),
    "eau_monte": ("deep water rising inside a big stone well, swelling gurgle going up in pitch, bubbles", 3.0, 1, -17, 0.6),
    "eau_descend": ("water draining out of a big stone well, swirling gurgle going down in pitch, long bathtub drain", 3.0, 1, -17, 0.6),
    "conque": ("someone blowing a large sea shell horn, one long warm deep note, echo in a stone well", 2.4, 1, -16, 0.6),
    "conque_felee": ("someone blowing in a cracked sea shell horn, one comical wobbly off-key airy note that fails", 1.4, 1, -18, 0.6),
    "coquille": ("giant clam shell snapping shut, hollow heavy clack under water", 0.7, 2, -17, 0.6),
    "chaine": ("rusty chain pulled hard over a pulley, a few metal links rattling then a clunk", 1.3, 1, -18, 0.6),
    "bonde": ("huge metal bath plug popping out of a drain, big suction pop then rushing water", 2.6, 1, -14, 0.6),
    "encre": ("small squid squirting ink under water, wet squelch puff", 0.6, 2, -20, 0.6),
    "outremer": ("huge gentle whale-like creature singing one happy low note under water, tender and cute", 2.4, 2, -16, 0.6),
    "outremer_dort": ("huge gentle creature sleeping, one slow deep breathing snore with bubbles, cute", 3.4, 1, -22, 0.6),
    "outremer_a": ("huge gentle creature taking a deep surprised breath in, rising, cute, just before a sneeze", 1.4, 1, -17, 0.6),
    "atchoum": ("huge gentle creature sneezing, giant wet cartoon sneeze with a big splash of water", 2.0, 1, -12, 0.6),
    "souffle": ("fast torpedo swim dash under water, powerful bubbling whoosh", 0.8, 2, -17, 0.6),
    "gorgee": ("cute cartoon creature gulping a big drink in one go, wet slurp and swallow", 0.9, 2, -18, 0.6),
    "hoquet": ("small cute cartoon creature with a single funny hiccup, round and wet", 0.5, 3, -18, 0.6),
    "beurk": ("big cartoon creature disgusted, bubbling gargle then about to spit, comical", 0.9, 1, -17, 0.6),
    "grince": ("old wooden rocking chair tilting back slowly, one long comical wooden creak", 0.8, 2, -18, 0.6),
    # (les trois sauts : outils/sauts.py, tous tirés du même souffle)
    "froisse": ("walking into a leafy green bush, soft short rustle of leaves, close, gentle", 0.6, 4, -21, 0.6),
    "seche": ("one soft dull knock with a wooden stick on a thick dry clay pot, muffled, short, round", 0.5, 2, -21, 0.7),
    "flaque": ("a small blob of thick paint landing flat on the ground, one soft short wet splat, cute", 0.5, 3, -20, 0.6),
    "crayon": ("a pencil sketching quickly on thick paper, soft light scratching strokes, close, calm", 2.2, 2, -24, 0.6),
    "neige": ("one very soft high glass bell shimmer, like a single snowflake landing, distant, dreamy, quiet", 2.0, 2, -24, 0.7),
    "papier_vole": ("a small sheet of paper fluttering and tumbling in the wind, light soft flaps, no gust", 6.5, 1, -22, 0.6),
    "pouf": ("a small child plopping down to sit on a thick soft cushion on grass, one gentle round muffled thump, cozy, short", 0.5, 3, -19, 0.6),
    "assis": ("sitting down on a wooden bench, tiny soft wood creak and cloth settling, cozy, short", 0.6, 2, -23, 0.6),
    "sangle": ("a small leather strap being buckled, quick soft leather slide and one tiny brass click", 0.7, 1, -18, 0.6),
    "retrouve": ("three colors of paint swirling together into a warm glowing bloom, soft liquid swirl then a bright tender harp sparkle", 1.8, 1, -17, 0.5),
    "cle": ("an old brass key turning in a big wooden door lock, two soft clicks and a gentle clunk", 1.0, 1, -17, 0.6),
    "ting": ("small brass hotel reception bell rung once with one finger, bright short ting", 1.0, 1, -20, 0.7),
    # (applaudit, accordeon, note : outils/petits_sons.py, calculés)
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
    "goutte": ("one single tiny bright water drop, one cute bubble pop, collectible pickup", 0.5, 3, -22, 0.6),
    "vermillon": ("rare collectible pickup, sparkling glass chime with a round paint drop", 0.9, 1, -18, 0.5),
    "splotch": ("ink blob creature bursting into paint, wet cartoon splat", 0.7, 3, -17, 0.6),
    "mal": ("cartoon character bump, dull thud with a paint splash, not painful", 0.6, 2, -17, 0.6),
    "plouf": ("small character diving into a pond, splash", 1.1, 2, -17, 0.6),
    "nage": ("single gentle swimming stroke in calm water", 0.8, 3, -24, 0.6),
    "miroir": ("large glass mirror resonating like a singing crystal bowl, magical shimmer", 2.2, 1, -17, 0.5),
    "toile": ("jumping into a magic painting, canvas ripple and airy paint swirl whoosh", 1.6, 1, -16, 0.5),
    "menu": ("one single soft wooden click, small paint brush tapped once on a glass jar", 0.5, 2, -24, 0.6),
    "vent": ("ominous huge gust of wind blowing white paper sheets away, rising then fading", 4.5, 1, -14, 0.5),
    "porte": ("old heavy wooden door unlocking and opening with a gentle creak", 1.4, 1, -18, 0.6),
    "tic": ("single tick of a small wooden clock", 0.5, 1, -27, 0.7),
    "feuille": ("springy bounce on a big leaf, rubbery plant boing with leaves rustle", 0.7, 2, -18, 0.5),
    "pousse": ("plants growing very fast, leaves unfolding and vines creaking, magical", 1.5, 1, -18, 0.5),
    "feu": ("brazier catching fire, whoosh of flames then short crackle", 1.5, 1, -17, 0.6),
    "papier": ("large sheet of paper burning up and crumbling to ash", 1.8, 1, -17, 0.6),
    "fusee": ("distant single firework burst with soft crackle", 1.8, 3, -15, 0.6),
    "gomme": ("huge rubber eraser block slamming on the ground, dull rubbery thump", 0.7, 2, -16, 0.6),
    "boing": ("one cute small rubber boing, toy bouncing, round and soft, cartoon", 0.6, 2, -18, 0.5),
    "frotte": ("pencil eraser rubbing quickly on paper, short squeaky rub", 0.6, 2, -23, 0.6),
    "soufflet": ("one single long exhale of a giant leather forge bellows, one slow big breath of air", 1.6, 1, -16, 0.7),
    "plane": ("paper wings gliding, steady soft air and paper flutter", 2.0, 1, -25, 0.6),
    "engrenage": ("big wooden clock gears turning slowly, deep wooden clunk", 1.5, 1, -22, 0.6),
    "ballon": ("one single rubber balloon popping, bright and close", 0.5, 3, -18, 0.6),
    "carillon": ("small town church bell ringing once, warm bronze", 3.0, 1, -17, 0.6),
    "projecteur": ("big old theater spotlight switched on, heavy metal switch clunk then a warm electric hum", 1.3, 1, -17, 0.6),
    "levier": ("one heavy wooden stage lever pulled, wooden clack and rope creak", 0.8, 1, -17, 0.6),
    "mouton": ("bouncing on a fluffy soft pillow, plump springy puff with a tiny cute sheep baa", 0.7, 3, -18, 0.5),
    "ombre": ("slipping into a shadow, soft dark liquid whoosh going down, short and mysterious", 0.6, 2, -20, 0.5),
    "murmure": ("soft magical whisper of invisible ink appearing, airy shimmer", 1.2, 1, -21, 0.5),
    "avion": ("a big folded paper airplane catching the wind, crisp paper flap then a smooth soft glide whoosh", 1.0, 2, -19, 0.6),
    "nuage": ("a fluffy cartoon cloud popping into place, soft cottony airy puff", 0.5, 3, -21, 0.6),
    "loupe": ("tiny magical glass sparkle, a magnifying glass finding something hidden, one delicate bright chime", 0.7, 2, -21, 0.5),
    "revele": ("invisible drawing being revealed, chalk strokes rushing by then a warm magical shimmer", 1.6, 1, -18, 0.5),
    "cadeau": ("receiving a precious gift, short warm joyful chime flourish with paper unfolding", 1.8, 1, -17, 0.5),
    "taille": ("cute wooden toy pencil sharpener charging forward, fast little whirring and wood scraping, comical wind-up then dash", 1.4, 2, -18, 0.5),
    "taille_vu": ("tiny toy creature noticing someone, short squeaky surprised wooden chirp, cute", 0.5, 2, -20, 0.5),
    "coince": ("toy bumping head first into a big wooden pole, funny hollow wooden bonk with a small wobble", 0.8, 2, -16, 0.6),
    "copeaux": ("wooden toy popping apart into a puff of thin pencil shavings, light crisp paper-like burst", 0.8, 2, -17, 0.6),
    "carte": ("pencil sketching quickly on thick paper, several fast confident strokes", 1.6, 2, -19, 0.6),
    "vue": ("discovering a beautiful landscape, one gentle warm harp and glass chime swell", 2.2, 1, -17, 0.5),
    "ping": ("old kitchen toaster popping up, springy metal clack and one small cheerful bell ding", 0.8, 2, -16, 0.6),
    "gresille": ("something small touching a hot stove plate, quick sizzle and hiss", 0.7, 2, -17, 0.6),
    "chauffe": ("electric stove plate heating up, soft rising hum with tiny metal ticks", 1.0, 1, -25, 0.6),
    "bouilloire": ("cute old kettle starting to whistle, steam puffing, cheerful rising whistle", 2.2, 1, -20, 0.6),
    "trappe": ("small wooden trapdoor opening, hinge creak and a soft wooden thump", 0.9, 1, -18, 0.6),
    "toc": ("one dull knock on a thick wooden board from underneath, short", 0.5, 2, -19, 0.7),
    "traverse": ("diving through a magical water mirror, soft splash that turns inside out, glassy shimmer rising, short", 1.3, 3, -17, 0.5),
    "rond": ("one bright glass bowl chime, single soft note, magical ring passed through", 0.9, 1, -19, 0.6),
    "cloche": ("one single deep warm church tower bell strike, old bronze bell, long soft ring, close", 3.0, 2, -16, 0.6),
    "manivelle": ("turning a big old iron crank one notch, heavy ratchet click with gears engaging, wooden mechanism", 0.8, 2, -18, 0.6),
    "livre": ("one heavy old leather book sliding out of a wooden shelf, short smooth leather and wood slide with a soft thump", 0.6, 3, -18, 0.6),
    "depliage": ("cardboard pop-up book scene unfolding and standing up, crisp paper creak and a soft pop", 0.7, 3, -20, 0.6),
    "grande_page": ("one gigantic heavy paper page slowly falling over, long deep paper whoosh with creaking cardboard", 1.7, 1, -15, 0.6),
    "gratte": ("palette knife scraping dry flaky paint off a wooden board, one short crisp scrape", 0.6, 3, -18, 0.6),
    "verre": ("a small round colored glass lens sliding into a brass lantern with a clear crystal ting, short and bright", 0.6, 2, -18, 0.5),
    "vitrail": ("pieces of stained glass gently assembling themselves, quick delicate crystalline shimmer rising", 0.8, 3, -21, 0.5),
    "lampe": ("magic oil lamp lighting up, soft warm whoosh of flame then a clear glass chime", 0.9, 2, -18, 0.5),
    "phare": ("giant lighthouse lamp switching on, deep heavy hum rising into a huge warm luminous swell", 3.0, 1, -15, 0.6),
    "pages": ("pages of a giant old book fluttering fast in a burst of air, springy paper whoosh", 1.0, 2, -18, 0.6),
    "toupie": ("small toy flipped upside down and starting to spin like a wooden spinning top, comical flip then a light quick whirr", 0.9, 2, -18, 0.5),
    "petite_etoile": ("tiny sleepy star giggling, one soft warm bell twinkle with a small happy chirp, cute", 1.1, 2, -18, 0.6),
    "lampe_souffle": ("three small oil lamps being switched off one after another, three soft clicks with tiny breath", 1.6, 1, -18, 0.6),
    "retourne": ("a big wooden framed canvas being turned around on a wooden floor, gentle wood creak and soft knock", 1.8, 1, -18, 0.6),
    "compas": ("a small brass drawing compass point clicking into a copper ring, crisp metal click with a short warm ring", 0.7, 3, -18, 0.6),
    "etoile": ("one warm bright celesta note with a soft sparkle, catching a star, single short note", 0.9, 1, -18, 0.6),
    "trait_or": ("golden line of light drawn quickly between two stars, short rising sparkling glide ending on a soft bell", 0.9, 2, -18, 0.5),
    "constellation": ("a whole constellation lighting up in the night sky, big warm glockenspiel and harp arpeggio rising into a wide shimmering glow, triumphant and tender", 3.0, 1, -15, 0.5),
    "pli": ("one large sheet of thick paper being folded sharply, crisp origami crease, close", 0.6, 3, -17, 0.6),
    "embarque": ("stepping into a small paper boat, soft paper creak and a tiny splash of glittery water", 0.9, 1, -19, 0.6),
    "mouchette": ("tiny grumpy brass creature squeaking and hopping away, comical little metallic squeak and spring", 0.8, 2, -18, 0.5),
    "grande_aile": ("one slow powerful flap of giant paper wings, deep soft paper whoosh", 1.3, 2, -17, 0.6),
    "parle": ("one short cute mumbled syllable by a small wooden puppet, gibberish, friendly", 0.5, 6, -22, 0.4),
}
# ceux où il ne faut qu'une seule frappe : on garde la plus nette, au plus tant de secondes
UNE = {"pas": 0.26, "pas_herbe": 0.32, "pas_pierre": 0.24, "pas_bois": 0.24, "pas_papier": 0.32, "goutte": 0.30, "seche": 0.22, "flaque": 0.35, "menu": 0.22, "chute": 0.35, "ballon": 0.40, "tic": 0.12, "gomme": 0.5, "mur": 0.32, "soufflet": 1.4}
# les ambiances : elles tournent en boucle, tout doucement, sous la musique
AMBIANCES = {
    "a_jardin": "calm country garden in the morning, a few birds, light breeze in leaves, seamless ambience",
    "a_bourg": "peaceful small village square ambience, distant quiet market murmur, birds, fountain far away",
    "a_vallee": "calm lake ambience, very gentle continuous water lapping, light steady breeze, distant birds",
    "a_collines": "soft warm breeze in tall grass on green hills, a few distant songbirds, no insects, calm ambience",
    "a_mine": "steady deep cave room tone with rare soft water drips far away, very calm continuous ambience",
    "a_fete": "distant happy fairground ambience, soft crowd murmur and laughter, mechanical rides creaking",
    "a_blanc": "empty white world ambience, faint cold wind and dry paper rustling, very quiet",
    "a_coulisses": "backstage of a big empty old theater, deep quiet room tone, faint wood and rope creaks far away",
    "a_reve": "dreamy night sky ambience, very soft slow airy pad like wind through clouds, faint distant glass chimes",
    "a_iles": "high in the sky among clouds, soft steady airy wind, very distant birds and a faint fluttering kite, calm ambience",
    "a_grandpays": "wide open countryside on a hill, soft steady breeze, distant sea far away, a few larks high in the sky, calm ambience",
    "a_cuisine": "cozy big old kitchen at night, slow deep purring of a sleeping cat, wall clock far away, faint simmering pot, warm calm ambience",
    "a_biblio": "huge quiet old library tower, deep soft room tone, slow old clock ticking far away, occasional distant page turning, warm calm ambience",
    "a_nuit_etoilee": "peaceful open night sky high above the world, very soft slow wind, faint crystalline twinkles far away, distant crickets, calm ambience",
    "a_puits": "inside a very deep round old stone well, slow single water drops with long echo, soft air hum, faint underwater gurgles, calm and mysterious ambience",
    "a_sous": "under water in a small lake, muffled deep water rumble, soft slow bubbles rising, calm quiet ambience",
    "a_reflet": "wide perfectly still lake at dawn, tiny water lapping on sand, very distant loons, soft reeds moving, calm quiet ambience",
    "a_sepia": "quiet evening in an old hillside town, distant water wheel turning slowly, soft canal water lapping, faint swallows far away, warm still air, a bakery oven crackling somewhere, calm ambience",
    "a_livre": "sitting inside a giant open book on a desk, thick dark liquid lapping very slowly far below, paper edges fluttering softly, quiet cozy room tone, calm ambience",
    "a_dedans": "quiet museum hall interior, soft room tone, faint wooden creaks",
}

# les musiques : une minute chacune, le début et la fin fondus l'un dans l'autre
MUSIQUES = {
    "m_combat": "instrumental, playful boss fight in a cozy storybook adventure, bouncy tuba and bassoon stomping, fast pizzicato strings, clarinet and accordion trading a mischievous melody, tight hand drums, tambourine and woodblocks, energetic and funny, never scary, 138 bpm, steady loop, no vocals",
    "m_grandpays": "instrumental, wide open world exploration theme, warm acoustic guitar and mandolin, hopeful flute and clarinet melody, light strings, gentle hand drums and shaker, feeling of leaving the village for a big adventure on foot, sunny, cozy storybook adventure game, 100 bpm, steady loop",
    "m_nuit_etoilee": "instrumental, swinging from star to star across a painted swirling night sky, graceful flowing waltz, celesta and harp arpeggios, solo violin and flute trading a soaring tender melody, warm strings, soft brushes, wonder and a little vertigo, cozy storybook adventure game exploration music, 112 bpm, steady loop, no vocals",
    "m_puits": "instrumental, a deep round old well full of clear blue water and sleeping shells, slow plucked harp, celesta and marimba bubbles over soft cello and warm low clarinet, a childlike lullaby melody that goes down then climbs back up, tender, curious and a little sad then hopeful, cozy storybook adventure game exploration music, 80 bpm, steady loop, no vocals",
    "m_reflet": "instrumental, a still mirror lake between dawn and dusk, harp and glass marimba playing a simple melody answered upside down by a soft flute, warm strings pad, wonder, stillness and a little mischief, cozy storybook adventure game exploration music, 88 bpm, steady loop, no vocals",
    "m_sepia": "instrumental, nostalgic old european town at sunset, music box and clarinet, warm accordion pads, plucked mandolin, slow swaying waltz, tender and a little melancholic, like an old photograph, cozy adventure game exploration music, no vocals",
    "m_dernier": "instrumental, vast empty white space, solo felt piano with long pauses, distant glass harmonica and soft strings slowly appearing, fragile and hopeful, gentle glass percussion, wonder and quiet courage, storybook adventure game, 84 bpm, no vocals",
    "m_fin": "instrumental, joyful heartfelt finale of a storybook adventure, accordion, clarinet and mandolin village band, warm strings, hand claps, glockenspiel, starts tender then opens into a big happy celebration waltz, no vocals",
    "m_page": "instrumental, tender childhood lullaby, music box and soft toy piano, one warm cello very quiet underneath, innocent simple melody, a sunny drawing in wax crayon, gentle and moving, storybook adventure game, 76 bpm, steady loop, no vocals",
    "m_livre": "instrumental, playful storybook theme, toy piano and pizzicato strings, bassoon, paper-like light percussion, old fairy tale opening page by page, warm and slightly nostalgic, cozy storybook adventure game, 96 bpm, steady loop",
    "m_iles": "instrumental, light and airy, flute and kalimba melody, plucked ukulele, soft hand percussion, warm strings, feeling of flying a kite high above the clouds, happy and dreamy, cozy storybook adventure game, 104 bpm, steady loop",
    "m_cuisine": "instrumental, tiny mouse tiptoeing in a giant kitchen, playful clarinet and pizzicato strings, spoon and glass percussion, accordion, whistling, cozy and mischievous, storybook adventure game, 108 bpm, steady loop",
    "m_biblio": "instrumental, climbing a giant old library full of secrets, curious harpsichord and pizzicato cello, soft clarinet, ticking woodblock, warm glockenspiel, clever and cozy, storybook adventure game, 100 bpm, steady loop",
    "m_coulisses": "instrumental, mysterious and playful backstage waltz, pizzicato strings, bass clarinet, celesta, soft brushes, curious tiptoe mood, cozy storybook adventure game, 92 bpm, steady loop",
    "m_reve": "instrumental, slow dreamy lullaby, music box and celesta melody, soft warm synth pads, gentle harp, floating among clouds at night, tender and slightly melancholic, cozy storybook adventure game, 72 bpm, steady loop",
}


def musique(nom):
    r = urllib.request.Request("https://api.elevenlabs.io/v1/music?output_format=mp3_44100_128", json.dumps({"prompt": MUSIQUES[nom], "music_length_ms": 60000}).encode(),
                               {"xi-api-key": os.environ["ELEVENLABS_CLE"], "Content-Type": "application/json"})
    with urllib.request.urlopen(r, timeout=400) as f:
        boucle_musique(f.read(), nom)


def boucle_musique(mp3, nom, F=44100):
    x = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", "-", "-ac", "2", "-ar", str(F), "-f", "f32le", "-"], input=mp3, capture_output=True, check=True).stdout, np.float32).reshape(-1, 2).copy()
    fort = np.nonzero(np.abs(x).max(axis=1) > 0.004)[0]
    x = x[fort[0]:fort[-1] + 1]
    n = 3 * F
    k = np.sin(np.linspace(0, np.pi / 2, n))[:, None]
    x[:n] = x[:n] * k + x[-n:] * k[::-1]
    x = x[:-n]
    x *= min(0.95 / np.abs(x).max(), 10 ** (-18 / 20) / np.sqrt((x ** 2).mean()))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(F), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", os.path.join(SORTIE, nom + ".ogg")], input=x.astype(np.float32).tobytes(), check=True)


def demande(texte, duree, fidelite, boucle=False):
    corps = {"text": texte[:450], "duration_seconds": duree, "prompt_influence": fidelite, "model_id": "eleven_text_to_sound_v2"}
    if boucle:
        corps["loop"] = True
    r = urllib.request.Request("https://api.elevenlabs.io/v1/sound-generation?output_format=mp3_44100_128", json.dumps(corps).encode(),
                               {"xi-api-key": os.environ["ELEVENLABS_CLE"], "Content-Type": "application/json"})
    with urllib.request.urlopen(r, timeout=120) as f:
        return f.read()


def une_frappe(w, maxi):
    """Ne garde que la frappe la plus forte du fichier, jusqu'à la suivante."""
    F = 44100
    x = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", w, "-ac", "1", "-ar", str(F), "-f", "f32le", "-"], capture_output=True).stdout, np.float32)
    h = 220
    e = np.sqrt(np.convolve(x ** 2, np.ones(660) / 660, "same"))[::h]
    s = 0.30 * e.max()
    debuts = [i for i in range(1, len(e)) if e[i] >= s and e[i - 1] < s] or [0]
    if e[0] >= s:
        debuts = [0] + debuts
    regroupe = [debuts[0]]
    for d in debuts[1:]:                                    # deux attaques à moins de 70 ms : la même frappe
        if (d - regroupe[-1]) * h / F > 0.07:
            regroupe.append(d)
    force = [e[d:d + 12].max() for d in regroupe]
    k = int(np.argmax(force))
    a = max(0, regroupe[k] * h - 500)
    b = min(len(x), a + int(maxi * F), regroupe[k + 1] * h - 600 if k + 1 < len(regroupe) else len(x))
    y = x[a:b].copy()
    if len(y) < 0.11 * F:
        raise ValueError("frappe trop courte")
    n = min(len(y), int(0.045 * F))
    y[-n:] *= np.linspace(1, 0, n) ** 2
    y[:80] *= np.linspace(0, 1, 80)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(F), "-ac", "1", "-i", "-", w], input=y.astype(np.float32).tobytes(), check=True)


def range_(mp3, nom, db, boucle=False):
    """Coupe les silences du début et de la fin, met tout le monde au même volume, écrit un ogg."""
    with tempfile.NamedTemporaryFile(suffix=".mp3") as t:
        t.write(mp3)
        t.flush()
        coupe = "" if boucle else "silenceremove=start_periods=1:start_threshold=-45dB,areverse,silenceremove=start_periods=1:start_threshold=-50dB,afade=t=in:d=0.03,areverse,"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", t.name, "-af", coupe + "aformat=channel_layouts=%s,alimiter=limit=0.95" % ("stereo" if boucle else "mono"),
                        "-ar", "44100", os.path.join(SORTIE, nom + ".tmp.wav")], check=True)
    w = os.path.join(SORTIE, nom + ".tmp.wav")
    if nom.rsplit("_", 1)[0] in UNE or nom in UNE:
        une_frappe(w, UNE.get(nom, UNE.get(nom.rsplit("_", 1)[0])))
    m = subprocess.run(["ffmpeg", "-i", w, "-af", "volumedetect", "-f", "null", "-"], capture_output=True, text=True).stderr
    moy = float(m.split("mean_volume:")[1].split()[0])
    pic = float(m.split("max_volume:")[1].split()[0])
    gain = min(db - moy, -1.0 - pic)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", w, "-af", "volume=%.2fdB" % gain, "-c:a", "libvorbis", "-q:a", "5", os.path.join(SORTIE, nom + ".ogg")], check=True)
    os.remove(w)


def fait(x):
    nom, texte, duree, db, fid, boucle = x
    err = None
    for _ in range(4):
        try:
            range_(demande(texte, duree, fid, boucle), nom, db, boucle)
            return nom, None
        except Exception as e:
            err = "%s %s" % (e, e.read().decode()[:200] if hasattr(e, "read") else "")
            t = os.path.join(SORTIE, nom + ".tmp.wav")
            if os.path.exists(t):
                os.remove(t)
    return nom, err


if __name__ == "__main__":
    voulus = sys.argv[1:]
    liste = [("%s_%d" % (n, i + 1) if v > 1 else n, t + JEU, d, db, f, False) for n, (t, d, v, db, f) in SONS.items() for i in range(v) if not voulus or n in voulus or "%s_%d" % (n, i + 1) in voulus]
    liste += [(n, t + ", no music", 22, -32, 0.5, True) for n, t in AMBIANCES.items() if not voulus or n in voulus]
    liste = [x for x in liste if voulus or not os.path.exists(os.path.join(SORTIE, x[0] + ".ogg"))]
    with ThreadPoolExecutor(3) as ex:
        for nom, err in ex.map(fait, liste):
            print(nom, err or "ok", flush=True)
    for nom in MUSIQUES:                                    # (chères : seulement si elles manquent, ou si on les demande)
        if nom in voulus or not voulus and not os.path.exists(os.path.join(SORTIE, nom + ".ogg")):
            musique(nom)
            print(nom, "ok")
