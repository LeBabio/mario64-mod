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

const LevelScript level_glacier_entry[] = {
	INIT_LEVEL(),
	ALLOC_LEVEL_POOL(),
	MARIO(MODEL_MARIO, 0x00000001, bhvMario),

	AREA(1, glacier_z1_geo),
		WARP_NODE(0x0A, 53, 0x01, 0x0A, WARP_NO_CHECKPOINT),
		OBJECT(MODEL_NONE, 0, 0, 2100, 0, 180, 0, 0x000A0000, bhvInstantActiveWarp),
		WARP_NODE(0xF0, 51, 0x01, 0x32, WARP_NO_CHECKPOINT),
		WARP_NODE(0xF1, 51, 0x01, 0x33, WARP_NO_CHECKPOINT),
		OBJECT(E_MODEL_STAR, 250, 1520, -2200, 0, 0, 0, 0x01000000, bhvStar),
		OBJECT(MODEL_NONE, 0, 300, 1500, 0, 0, 0, 0x02000000, bhvHiddenRedCoinStar),
		OBJECT(MODEL_NONE, -1250, 350, -450, 0, 0, 0, 0x03000000, bhvHiddenStar),
		OBJECT(E_MODEL_RED_COIN, -1250, 60, -450, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, 1350, 60, 1000, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, 1100, -420, -1100, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, 675, 620, -2200, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, -25, 900, -2475, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, -3000, 60, 1050, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, 2650, 60, -2750, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, -2350, 840, 2050, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(MODEL_NONE, -2350, 840, 2050, 0, 0, 0, 0x00000000, bhvHiddenStarTrigger),
		OBJECT(MODEL_NONE, 2300, 360, -2300, 0, 0, 0, 0x00000000, bhvHiddenStarTrigger),
		OBJECT(MODEL_NONE, 1350, 60, -300, 0, 0, 0, 0x00000000, bhvHiddenStarTrigger),
		OBJECT(MODEL_NONE, 1550, -160, -1350, 0, 0, 0, 0x00000000, bhvHiddenStarTrigger),
		OBJECT(MODEL_NONE, 250, 1180, -2050, 0, 0, 0, 0x00000000, bhvHiddenStarTrigger),
		OBJECT(E_MODEL_MR_BLIZZARD, -1500, 0, 1500, 0, 0, 0, 0x00010000, bhvMrBlizzard),
		OBJECT(E_MODEL_MR_BLIZZARD, 2200, 0, 1200, 0, 0, 0, 0x00010000, bhvMrBlizzard),
		OBJECT(E_MODEL_MR_BLIZZARD, 2300, 0, -1500, 0, 0, 0, 0x00010000, bhvMrBlizzard),
		OBJECT(E_MODEL_MR_BLIZZARD, -700, 0, -2600, 0, 0, 0, 0x00010000, bhvMrBlizzard),
		OBJECT(E_MODEL_CHILL_BULLY, -1250, 0, -800, 0, 0, 0, 0x00000000, bhvSmallChillBully),
		OBJECT(E_MODEL_CHILL_BULLY, -1000, 0, 0, 0, 0, 0, 0x00000000, bhvSmallChillBully),
		OBJECT(E_MODEL_CHILL_BULLY, -1600, 0, -200, 0, 0, 0, 0x00000000, bhvSmallChillBully),
		OBJECT(E_MODEL_SPINDRIFT, 400, 0, -1100, 0, 0, 0, 0x00000000, bhvSpindrift),
		OBJECT(E_MODEL_SPINDRIFT, 2200, 0, -500, 0, 0, 0, 0x00000000, bhvSpindrift),
		OBJECT(E_MODEL_SPINDRIFT, 2500, 0, 1800, 0, 0, 0, 0x00000000, bhvSpindrift),
		OBJECT(E_MODEL_PENGUIN, 500, 0, 1800, 0, 0, 0, 0x00000000, bhvSmallPenguin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 60, 1700, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 60, 1300, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 60, 900, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -600, 60, -1200, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 600, 60, -1300, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 2200, 60, -1500, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 2200, 60, 0, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 2200, 60, 800, 0, 0, 0, 0x00000000, bhvYellowCoin),
		TERRAIN(glacier_z1_collision),
		MACRO_OBJECTS(glacier_z1_macro_objs),
		SET_BACKGROUND_MUSIC(0x00, SEQ_LEVEL_SNOW),
		TERRAIN_TYPE(TERRAIN_SNOW),
	END_AREA(),

	FREE_LEVEL_POOL(),
	MARIO_POS(0x01, 180, 0, 0, 2100),
	CALL(0, lvl_init_or_update),
	CALL_LOOP(1, lvl_init_or_update),
	CLEAR_LEVEL(),
	SLEEP_BEFORE_EXIT(1),
	EXIT(),
};
