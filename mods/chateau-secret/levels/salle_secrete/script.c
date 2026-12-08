#include <ultra64.h>
#include "sm64.h"
#include "behavior_data.h"
#include "model_ids.h"
#include "seq_ids.h"
#include "dialog_ids.h"
#include "segment_symbols.h"
#include "level_commands.h"
#include "game/level_update.h"
#include "levels/scripts.h"
#include "make_const_nonconst.h"

/* Genere par outils/generer_salle.py : modifier le generateur plutot que ce fichier. */
/* Noeuds : 0x09/0x0A arrivee sans porte, 0xF0 sortie apres etoile, 0xF1 sortie apres mort. */

const LevelScript level_salle_secrete_entry[] = {
	INIT_LEVEL(),
	ALLOC_LEVEL_POOL(),
	MARIO(MODEL_MARIO, 0x00000001, bhvMario),

	AREA(1, salle_secrete_z1_geo),
		WARP_NODE(0xF0, LEVEL_CASTLE, 0x01, 0x26, WARP_NO_CHECKPOINT),
		WARP_NODE(0xF1, LEVEL_CASTLE, 0x01, 0x23, WARP_NO_CHECKPOINT),
		WARP_NODE(0x0A, 50, 0x01, 0x0A, WARP_NO_CHECKPOINT),
		OBJECT(MODEL_NONE, -130, 1100, 130, 0, 180, 0, 0x000A0000, bhvInstantActiveWarp),
		OBJECT(E_MODEL_RED_FLAME, -945, 450, -300, 0, 0, 0, 0x00000000, bhvFlame),
		OBJECT(E_MODEL_RED_FLAME, -945, 450, 500, 0, 0, 0, 0x00000000, bhvFlame),
		OBJECT(E_MODEL_RED_FLAME, 0, 450, -1145, 0, 0, 0, 0x00000000, bhvFlame),
		OBJECT(E_MODEL_RED_FLAME, 1640, 450, 140, 0, 0, 0, 0x00000000, bhvFlame),
		OBJECT(E_MODEL_TOAD, 1300, 0, -250, 0, 270, 0, 0x17000000, bhvToadMessage),
		OBJECT(MODEL_NONE, 150, 120, -150, 0, 0, 0, 0x00BE0000, bhvPoleGrabbing),
		OBJECT(E_MODEL_YELLOW_COIN, -700, 60, -300, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 700, 60, -300, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -720, 220, 410, 0, 0, 0, 0x00000000, bhvYellowCoin),
		TERRAIN(salle_secrete_z1_collision),
		MACRO_OBJECTS(salle_secrete_z1_macro_objs),
		SET_BACKGROUND_MUSIC(0x00, SEQ_LEVEL_SPOOKY),
		TERRAIN_TYPE(TERRAIN_STONE),
	END_AREA(),

	FREE_LEVEL_POOL(),
	MARIO_POS(0x01, 180, -130, 1100, 130),
	CALL(0, lvl_init_or_update),
	CALL_LOOP(1, lvl_init_or_update),
	CLEAR_LEVEL(),
	SLEEP_BEFORE_EXIT(1),
	EXIT(),
};
