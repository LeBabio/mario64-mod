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

const LevelScript level_essais_entry[] = {
	INIT_LEVEL(),
	ALLOC_LEVEL_POOL(),
	MARIO(MODEL_MARIO, 0x00000001, bhvMario),

	AREA(1, essais_z1_geo),
		WARP_NODE(0x09, 55, 0x01, 0x09, WARP_NO_CHECKPOINT),
		OBJECT(MODEL_NONE, 0, 0, 0, 0, 180, 0, 0x00090000, bhvInstantActiveWarp),
		WARP_NODE(0x0A, LEVEL_CASTLE, 0x01, 0x03, WARP_NO_CHECKPOINT),
		OBJECT(E_MODEL_CASTLE_DOOR_0_STARS, 0, 0, 600, 0, 180, 0, 0x000A0000, bhvDoorWarp),
		TERRAIN(essais_z1_collision),
		MACRO_OBJECTS(essais_z1_macro_objs),
		SET_BACKGROUND_MUSIC(0x00, SEQ_LEVEL_INSIDE_CASTLE),
		TERRAIN_TYPE(TERRAIN_STONE),
	END_AREA(),

	AREA(2, essais_z2_geo),
		WARP_NODE(0x09, 55, 0x02, 0x09, WARP_NO_CHECKPOINT),
		OBJECT(MODEL_NONE, 0, 0, 0, 0, 180, 0, 0x00090000, bhvInstantActiveWarp),
		WARP_NODE(0x0A, LEVEL_CASTLE, 0x01, 0x03, WARP_NO_CHECKPOINT),
		OBJECT(E_MODEL_CASTLE_DOOR_0_STARS, 0, 0, 600, 0, 180, 0, 0x000A0000, bhvDoorWarp),
		TERRAIN(essais_z2_collision),
		MACRO_OBJECTS(essais_z2_macro_objs),
		SET_BACKGROUND_MUSIC(0x00, SEQ_LEVEL_INSIDE_CASTLE),
		TERRAIN_TYPE(TERRAIN_STONE),
	END_AREA(),

	AREA(3, essais_z3_geo),
		WARP_NODE(0x09, 55, 0x03, 0x09, WARP_NO_CHECKPOINT),
		OBJECT(MODEL_NONE, 0, 0, 0, 0, 180, 0, 0x00090000, bhvInstantActiveWarp),
		WARP_NODE(0x0A, LEVEL_CASTLE, 0x01, 0x03, WARP_NO_CHECKPOINT),
		OBJECT(E_MODEL_CASTLE_DOOR_0_STARS, 0, 0, 600, 0, 180, 0, 0x000A0000, bhvDoorWarp),
		TERRAIN(essais_z3_collision),
		MACRO_OBJECTS(essais_z3_macro_objs),
		SET_BACKGROUND_MUSIC(0x00, SEQ_LEVEL_INSIDE_CASTLE),
		TERRAIN_TYPE(TERRAIN_STONE),
	END_AREA(),

	AREA(4, essais_z4_geo),
		WARP_NODE(0x09, 55, 0x04, 0x09, WARP_NO_CHECKPOINT),
		OBJECT(MODEL_NONE, 0, 0, 0, 0, 180, 0, 0x00090000, bhvInstantActiveWarp),
		WARP_NODE(0x0A, LEVEL_CASTLE, 0x01, 0x03, WARP_NO_CHECKPOINT),
		OBJECT(E_MODEL_CASTLE_DOOR_0_STARS, 0, 0, 600, 0, 180, 0, 0x000A0000, bhvDoorWarp),
		TERRAIN(essais_z4_collision),
		MACRO_OBJECTS(essais_z4_macro_objs),
		SET_BACKGROUND_MUSIC(0x00, SEQ_LEVEL_INSIDE_CASTLE),
		TERRAIN_TYPE(TERRAIN_STONE),
	END_AREA(),

	FREE_LEVEL_POOL(),
	MARIO_POS(0x01, 180, 0, 0, 0),
	CALL(0, lvl_init_or_update),
	CALL_LOOP(1, lvl_init_or_update),
	CLEAR_LEVEL(),
	SLEEP_BEFORE_EXIT(1),
	EXIT(),
};
