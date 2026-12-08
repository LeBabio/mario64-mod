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

const LevelScript level_nuages_entry[] = {
	INIT_LEVEL(),
	ALLOC_LEVEL_POOL(),
	MARIO(MODEL_MARIO, 0x00000001, bhvMario),

	AREA(1, nuages_z1_geo),
		WARP_NODE(0x0A, 63, 0x01, 0x0A, WARP_NO_CHECKPOINT),
		OBJECT(MODEL_NONE, -3400, 100, 1600, 0, 90, 0, 0x000A0000, bhvSpinAirborneWarp),
		WARP_NODE(0xF0, LEVEL_CASTLE, 0x02, 0x32, WARP_NO_CHECKPOINT),
		WARP_NODE(0xF1, LEVEL_CASTLE, 0x02, 0x32, WARP_NO_CHECKPOINT),
		WARP_NODE(0x0B, 63, 0x01, 0x0B, WARP_NO_CHECKPOINT),
		OBJECT(MODEL_NONE, 3400, 100, 1600, 0, 270, 0, 0x000B0000, bhvSpinAirborneWarp),
		OBJECT(E_MODEL_RED_COIN, -1700, 90, 1150, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -2900, 160, 1400, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -2316, 131, 1333, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -1733, 103, 1266, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -1150, 75, 1200, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_RED_COIN, 1700, 90, 1150, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 2900, 160, 1400, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 2316, 131, 1333, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 1733, 103, 1266, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 1150, 75, 1200, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_RED_COIN, 0, 160, 0, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, 590, 600, -1504, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, -563, 1110, -1605, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 459, 430, -1014, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 299, 770, -1919, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -205, 940, -1963, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -519, 1280, -1100, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -104, 1450, -809, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_STAR, 0, 1760, -1400, 0, 0, 0, 0x00000000, bhvStar),
		OBJECT(E_MODEL_RED_COIN, 180, 1620, -1250, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, -450, 60, 1200, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, 450, 60, 1500, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(MODEL_NONE, 0, 420, 1500, 0, 0, 0, 0x03000000, bhvHiddenRedCoinStar),
		OBJECT(E_MODEL_STAR, -4200, 1100, -2300, 0, 0, 0, 0x01000000, bhvStar),
		OBJECT(E_MODEL_YELLOW_COIN, -3820, 960, -2300, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -4010, 960, -1970, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -4390, 960, -1970, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -4580, 960, -2300, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -4390, 960, -2629, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -4010, 960, -2629, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_STAR, 4200, 1300, -2300, 0, 0, 0, 0x02000000, bhvStar),
		OBJECT(E_MODEL_YELLOW_COIN, 4580, 1160, -2300, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 4390, 1160, -1970, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 4010, 1160, -1970, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 3820, 1160, -2300, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 4010, 1160, -2629, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 4390, 1160, -2629, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 600, 60, 1200, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 424, 60, 1624, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 60, 1800, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -424, 60, 1624, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -600, 60, 1200, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -424, 60, 775, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 60, 600, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 424, 60, 775, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_GOOMBA, -300, 0, 1500, 0, 0, 0, 0x00000000, bhvGoomba),
		OBJECT(E_MODEL_GOOMBA, 350, 0, 900, 0, 0, 0, 0x00000000, bhvGoomba),
		OBJECT(E_MODEL_FLYGUY, 500, 1100, -1400, 0, 0, 0, 0x00000000, bhvFlyGuy),
		OBJECT(E_MODEL_ENEMY_LAKITU, 0, 900, 1500, 0, 0, 0, 0x00000000, bhvEnemyLakitu),
		OBJECT(E_MODEL_1UP, -200, 1620, -1520, 0, 0, 0, 0x00000000, bhv1Up),
		TERRAIN(nuages_z1_collision),
		MACRO_OBJECTS(nuages_z1_macro_objs),
		SET_BACKGROUND_MUSIC(0x00, SEQ_LEVEL_SLIDE),
		TERRAIN_TYPE(TERRAIN_SNOW),
	END_AREA(),

	FREE_LEVEL_POOL(),
	MARIO_POS(0x01, 90, -3400, 100, 1600),
	CALL(0, lvl_init_or_update),
	CALL_LOOP(1, lvl_init_or_update),
	CLEAR_LEVEL(),
	SLEEP_BEFORE_EXIT(1),
	EXIT(),
};
