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

const LevelScript level_vallee_entry[] = {
	INIT_LEVEL(),
	ALLOC_LEVEL_POOL(),
	MARIO(MODEL_MARIO, 0x00000001, bhvMario),

	AREA(1, vallee_z1_geo),
		WARP_NODE(0x0A, 66, 0x01, 0x0A, WARP_NO_CHECKPOINT),
		OBJECT(MODEL_NONE, 0, 600, 11400, 0, 180, 0, 0x000A0000, bhvInstantActiveWarp),
		WARP_NODE(0xF0, 66, 0x01, 0x0A, WARP_NO_CHECKPOINT),
		WARP_NODE(0xF1, 66, 0x01, 0x0A, WARP_NO_CHECKPOINT),
		OBJECT(E_MODEL_YELLOW_COIN, -3585, 597, 6950, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -3097, 997, 7868, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -4106, 1397, 8120, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_RED_COIN, 4500, 403, 7850, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, -3700, 397, 7270, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_GOOMBA, 1200, 528, 8600, 0, 0, 0, 0x00000000, bhvGoomba),
		OBJECT(E_MODEL_GOOMBA, -2400, 591, 8800, 0, 0, 0, 0x00000000, bhvGoomba),
		OBJECT(E_MODEL_GOOMBA, 3200, 300, 7600, 0, 0, 0, 0x00000000, bhvGoomba),
		OBJECT(E_MODEL_STAR, 0, 2380, 0, 0, 0, 0, 0x01000000, bhvStar),
		OBJECT(E_MODEL_STAR, 0, -420, 0, 0, 0, 0, 0x00000000, bhvStar),
		OBJECT(E_MODEL_YELLOW_COIN, 0, -1850, 0, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, -1590, 0, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, -1330, 0, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, -1070, 0, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, -810, 0, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -140, 90, 3700, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 160, 90, 3220, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -60, 90, 2740, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 200, 90, 2260, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -180, 90, 1780, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 40, 90, 1300, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_RED_COIN, 0, 60, -580, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, 0, -3050, 0, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_RED_COIN, 2900, -1918, -1200, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(MODEL_NONE, 560, 220, 560, 0, 0, 0, 0x02000000, bhvHiddenRedCoinStar),
		OBJECT(E_MODEL_YELLOW_COIN, -5450, 460, -3740, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -5450, 860, -2620, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_RED_COIN, -5250, 1060, -2060, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -5450, 1260, -1500, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_RED_COIN, 5150, 1565, 1460, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_STAR, 5150, 2330, -160, 0, 0, 0, 0x04000000, bhvStar),
		OBJECT(E_MODEL_RED_COIN, 0, 1060, -13400, 0, 0, 0, 0x00000000, bhvRedCoin),
		OBJECT(E_MODEL_GOOMBA, 1800, 1004, -10800, 0, 0, 0, 0x00000000, bhvGoomba),
		OBJECT(E_MODEL_GOOMBA, -2100, 996, -11400, 0, 0, 0, 0x00000000, bhvGoomba),
		OBJECT(E_MODEL_TOAD, 350, 600, 10700, 0, 0, 0, 0x7B000000, bhvToadMessage),
		OBJECT(E_MODEL_TOAD, -700, 1000, -10700, 0, 0, 0, 0x7C000000, bhvToadMessage),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 660, 10400, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 660, 9700, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 641, 9000, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 538, 8300, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 383, 7600, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 222, 6900, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 100, 6200, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 60, 5500, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -1573, 60, 4322, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -2768, 60, 3673, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -3721, 60, 2703, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -4349, 60, 1497, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -4597, 60, 160, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -4443, 60, -1190, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -3901, 60, -2437, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -3017, 60, -3471, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, -1870, 60, -4202, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 60, -5600, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 149, -6300, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 367, -7000, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 638, -7700, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 888, -8400, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 1042, -9100, 0, 0, 0, 0x00000000, bhvYellowCoin),
		OBJECT(E_MODEL_YELLOW_COIN, 0, 1060, -9800, 0, 0, 0, 0x00000000, bhvYellowCoin),
		TERRAIN(vallee_z1_collision),
		MACRO_OBJECTS(vallee_z1_macro_objs),
		SET_BACKGROUND_MUSIC(0x00, SEQ_LEVEL_WATER),
		TERRAIN_TYPE(TERRAIN_GRASS),
	END_AREA(),

	FREE_LEVEL_POOL(),
	MARIO_POS(0x01, 180, 0, 600, 11400),
	CALL(0, lvl_init_or_update),
	CALL_LOOP(1, lvl_init_or_update),
	CLEAR_LEVEL(),
	SLEEP_BEFORE_EXIT(1),
	EXIT(),
};
