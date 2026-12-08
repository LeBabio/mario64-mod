Texture act_g_toile[] = {
#include "actors/cadre_dore/g_toile.rgba16.inc.c"
};

Texture act_r_or[] = {
#include "actors/cadre_dore/r_or.rgba16.inc.c"
};

Lights1 cadre_dore_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx cadre_dore_vtx_0[24] = {
	{{{-280, 0, 220}, 0, {-1120, 880}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{280, 0, 220}, 0, {1120, 880}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{280, 0, -220}, 0, {1120, -880}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-280, 0, -220}, 0, {-1120, -880}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-280, -60, -220}, 0, {-880, 240}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-280, -60, 220}, 0, {880, 240}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-280, 0, 220}, 0, {880, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-280, 0, -220}, 0, {-880, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{280, 0, -220}, 0, {-880, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{280, 0, 220}, 0, {880, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{280, -60, 220}, 0, {880, 240}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{280, -60, -220}, 0, {-880, 240}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-280, 0, -220}, 0, {-1120, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{280, 0, -220}, 0, {1120, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{280, -60, -220}, 0, {1120, 240}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-280, -60, -220}, 0, {-1120, 240}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-280, -60, 220}, 0, {-1120, 240}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{280, -60, 220}, 0, {1120, 240}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{280, 0, 220}, 0, {1120, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-280, 0, 220}, 0, {-1120, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-280, -60, -220}, 0, {-1120, -880}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{280, -60, -220}, 0, {1120, -880}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{280, -60, 220}, 0, {1120, 880}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-280, -60, 220}, 0, {-1120, 880}, {0x00, 0x81, 0x00, 0xFF}}},
};

Gfx cadre_dore_tri_0[] = {
	gsSPVertex(cadre_dore_vtx_0 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(cadre_dore_vtx_0 + 16, 8, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSPEndDisplayList(),
};

Gfx mat_cadre_dore_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_r_or, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(cadre_dore_lights),
	gsSPEndDisplayList(),
};

Vtx cadre_dore_vtx_1[20] = {
	{{{-200, 3, 140}, 0, {-800, 560}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{200, 3, 140}, 0, {800, 560}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{200, 3, -140}, 0, {800, -560}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-200, 3, -140}, 0, {-800, -560}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-200, 1, -140}, 0, {-560, -4}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-200, 1, 140}, 0, {560, -4}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-200, 3, 140}, 0, {560, -12}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-200, 3, -140}, 0, {-560, -12}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{200, 3, -140}, 0, {-560, -12}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{200, 3, 140}, 0, {560, -12}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{200, 1, 140}, 0, {560, -4}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{200, 1, -140}, 0, {-560, -4}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-200, 3, -140}, 0, {-800, -12}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{200, 3, -140}, 0, {800, -12}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{200, 1, -140}, 0, {800, -4}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-200, 1, -140}, 0, {-800, -4}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-200, 1, 140}, 0, {-800, -4}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{200, 1, 140}, 0, {800, -4}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{200, 3, 140}, 0, {800, -12}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-200, 3, 140}, 0, {-800, -12}, {0x00, 0x00, 0x7F, 0xFF}}},
};

Gfx cadre_dore_tri_1[] = {
	gsSPVertex(cadre_dore_vtx_1 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(cadre_dore_vtx_1 + 16, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_cadre_dore_1[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_g_toile, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(cadre_dore_lights),
	gsSPEndDisplayList(),
};

Gfx cadre_dore_dl[] = {
	gsSPDisplayList(mat_cadre_dore_0),
	gsSPDisplayList(cadre_dore_tri_0),
	gsSPDisplayList(mat_cadre_dore_1),
	gsSPDisplayList(cadre_dore_tri_1),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
