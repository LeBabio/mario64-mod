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

const LevelScript level_iles_entry[] = {
	INIT_LEVEL(),
	ALLOC_LEVEL_POOL(),
	MARIO(MODEL_MARIO, 0x00000001, bhvMario),

	AREA(1, iles_z1_geo),
		WARP_NODE(0x0A, 52, 0x01, 0x0A, WARP_NO_CHECKPOINT),
		OBJECT(MODEL_NONE, 0, 0, 450, 0, 180, 0, 0x000A0000, bhvInstantActiveWarp),
		WARP_NODE(0xF0, 51, 0x01, 0x30, WARP_NO_CHECKPOINT),
		WARP_NODE(0xF1, 51, 0x01, 0x31, WARP_NO_CHECKPOINT),
		OBJECT(MODEL_NONE, 0, 350, -350, 0, 0, 0, 0x02000000, bhvHiddenRedCoinStar),
		OBJECT(E_MODEL_STAR, -2600, 1100, -2900, 0, 0, 0, 0x03000000, bhvStar),
		OBJECT(E_MODEL_RED_COIN, -550, 60, -550, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, -1100, 60, 0, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, -2350, 60, -450, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, 500, 310, -1400, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, 2050, 460, -1650, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, 950, 460, -2550, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, 2350, 260, 650, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, -400, 1560, -4350, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_PURPLE_SWITCH, -2000, 0, 300, 0, 0, 0, 0x00000000, bhvFloorSwitchHiddenObjects),
		OBJECT(E_MODEL_BREAKABLE_BOX, -1800, -60, -850, 0, 0, 0, 0x00000000, bhvHiddenObject),
		OBJECT(E_MODEL_BREAKABLE_BOX, -2150, 100, -1150, 0, 0, 0, 0x00000000, bhvHiddenObject),
		OBJECT(E_MODEL_BREAKABLE_BOX, -1850, 260, -1450, 0, 0, 0, 0x00000000, bhvHiddenObject),
		OBJECT(E_MODEL_BREAKABLE_BOX, -2250, 400, -1750, 0, 0, 0, 0x00000000, bhvHiddenObject),
		OBJECT(E_MODEL_BREAKABLE_BOX, -2650, 540, -2000, 0, 0, 0, 0x00000000, bhvHiddenObject),
		OBJECT(E_MODEL_BREAKABLE_BOX, -2350, 700, -2350, 0, 0, 0, 0x00000000, bhvHiddenObject),
		OBJECT(E_MODEL_FLYGUY, -2350, 900, -1650, 0, 0, 0, 0x00000000, bhvFlyGuy),
		OBJECT(E_MODEL_GOOMBA, 300, 0, -300, 0, 0, 0, 0x00000000, bhvGoomba),
		OBJECT(E_MODEL_GOOMBA, 1200, 400, -2000, 0, 0, 0, 0x00000000, bhvGoomba),
		OBJECT(E_MODEL_GOOMBA, 1800, 400, -2300, 0, 0, 0, 0x00000000, bhvGoomba),
		OBJECT(E_MODEL_GOOMBA, 1700, 400, -1800, 0, 0, 0, 0x00010000, bhvGoomba),
		OBJECT(E_MODEL_GOOMBA, -2300, 0, 200, 0, 0, 0, 0x00000000, bhvGoomba),
		OBJECT(E_MODEL_GOOMBA, -1700, 0, -300, 0, 0, 0, 0x00000000, bhvGoomba),
		OBJECT(E_MODEL_FLYGUY, -400, 1500, -4000, 0, 0, 0, 0x00000000, bhvFlyGuy),
		OBJECT(E_MODEL_FLYGUY, 1500, 700, -2200, 0, 0, 0, 0x00000000, bhvFlyGuy),
		OBJECT(E_MODEL_AMP, 1900, 310, 200, 0, 0, 0, 0x00000000, bhvCirclingAmp),
		OBJECT(E_MODEL_1UP, 100, 1260, -4700, 0, 0, 0, 0x00000000, bhv1Up),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 60, 300, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 60, 0, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -400, 160, -1000, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 1500, 460, -2100, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 1500, 660, -3000, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 1200, 860, -3450, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 500, 1060, -3750, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 1900, 260, 200, 0, 0, 0, 0x00000000, bhvYellowCoin),
		TERRAIN(iles_z1_collision),
		MACRO_OBJECTS(iles_z1_macro_objs),
		SET_BACKGROUND_MUSIC(0x00, SEQ_LEVEL_GRASS),
		TERRAIN_TYPE(TERRAIN_GRASS),
	END_AREA(),

	FREE_LEVEL_POOL(),
	MARIO_POS(0x01, 180, 0, 0, 450),
	CALL(0, lvl_init_or_update),
	CALL_LOOP(1, lvl_init_or_update),
	CLEAR_LEVEL(),
	SLEEP_BEFORE_EXIT(1),
	EXIT(),
};
