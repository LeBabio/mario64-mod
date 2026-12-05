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

const LevelScript level_fontaine_entry[] = {
	INIT_LEVEL(),
	ALLOC_LEVEL_POOL(),
	MARIO(MODEL_MARIO, 0x00000001, bhvMario),

	AREA(1, fontaine_z1_geo),
		WARP_NODE(0x0A, 54, 0x01, 0x0A, WARP_NO_CHECKPOINT),
		OBJECT(MODEL_NONE, 0, 700, 2700, 0, 180, 0, 0x000A0000, bhvSpinAirborneWarp),
		WARP_NODE(0xF0, LEVEL_CASTLE_COURTYARD, 0x01, 0x0A, WARP_NO_CHECKPOINT),
		WARP_NODE(0xF1, LEVEL_CASTLE_COURTYARD, 0x01, 0x0B, WARP_NO_CHECKPOINT),
		OBJECT(E_MODEL_STAR, 0, 1400, 0, 0, 0, 0, 0x01000000, bhvStar),
		OBJECT(MODEL_NONE, 0, 300, 2300, 0, 0, 0, 0x02000000, bhvHiddenRedCoinStar),
		OBJECT(E_MODEL_STAR, 720, -810, -2840, 0, 0, 0, 0x03000000, bhvStar),
		OBJECT(E_MODEL_RED_COIN, 1300, -1340, 1300, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, 1300, -1340, -1300, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, -1300, -1340, 1300, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, 450, 460, 0, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, 0, 980, -320, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, -2600, 560, -2600, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, 2800, 660, -1600, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, 2600, 360, 2600, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_AMP, 0, 510, 0, 0, 0, 0, 0x00020000, bhvCirclingAmp),
		OBJECT(E_MODEL_FLYGUY, 300, 1300, 300, 0, 0, 0, 0x00000000, bhvFlyGuy),
		OBJECT(E_MODEL_FLYGUY, -300, 900, -300, 0, 0, 0, 0x00000000, bhvFlyGuy),
		OBJECT(E_MODEL_GOOMBA, -2000, 0, 2400, 0, 0, 0, 0x00000000, bhvGoomba),
		OBJECT(E_MODEL_GOOMBA, 2000, 0, 2400, 0, 0, 0, 0x00000000, bhvGoomba),
		OBJECT(E_MODEL_GOOMBA, 2400, 0, -2400, 0, 0, 0, 0x00010000, bhvGoomba),
		OBJECT(E_MODEL_BLACK_BOBOMB, -2400, 0, -1000, 0, 0, 0, 0x00000000, bhvBobomb),
		OBJECT(E_MODEL_BLACK_BOBOMB, 2400, 0, 0, 0, 0, 0, 0x00000000, bhvBobomb),
		OBJECT(E_MODEL_1UP, -2600, 360, 2600, 0, 0, 0, 0x00000000, bhv1Up),
		OBJECT(E_MODEL_BUB, 200, -1600, -2400, 0, 0, 0, 0x00000000, bhvBub),
		OBJECT(E_MODEL_BUB, 400, -1500, -2700, 0, 0, 0, 0x00000000, bhvBub),
		OBJECT(E_MODEL_BUB, -600, -1890, -2125, 0, 0, 0, 0x00000000, bhvBub),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 60, 2900, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 60, 2500, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 60, 2100, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 60, 1800, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 800, -1300, -800, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -800, -1300, -800, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -1125, -1290, -1800, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -1125, -1890, -2125, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -500, -1890, -2125, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 300, -1700, -2400, 0, 0, 0, 0x00000000, bhvYellowCoin),
		TERRAIN(fontaine_z1_collision),
		MACRO_OBJECTS(fontaine_z1_macro_objs),
		SET_BACKGROUND_MUSIC(0x00, SEQ_LEVEL_WATER),
		TERRAIN_TYPE(TERRAIN_GRASS),
	END_AREA(),

	FREE_LEVEL_POOL(),
	MARIO_POS(0x01, 180, 0, 700, 2700),
	CALL(0, lvl_init_or_update),
	CALL_LOOP(1, lvl_init_or_update),
	CLEAR_LEVEL(),
	SLEEP_BEFORE_EXIT(1),
	EXIT(),
};
