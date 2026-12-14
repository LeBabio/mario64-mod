Texture act_s_grille[] = {
#include "actors/contrepoids/s_grille.rgba16.inc.c"
};

Texture act_s_toit[] = {
#include "actors/contrepoids/s_toit.rgba16.inc.c"
};

Lights1 contrepoids_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx contrepoids_vtx_0[4] = {
	{{{-200, 0, 200}, 0, {-800, 800}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{200, 0, 200}, 0, {800, 800}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{200, 0, -200}, 0, {800, -800}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-200, 0, -200}, 0, {-800, -800}, {0x00, 0x7F, 0x00, 0xFF}}},
};

Gfx contrepoids_tri_0[] = {
	gsSPVertex(contrepoids_vtx_0 + 0, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_contrepoids_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_s_grille, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(contrepoids_lights),
	gsSPEndDisplayList(),
};

Vtx contrepoids_vtx_1[60] = {
	{{{-200, -100, -200}, 0, {-800, 400}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-200, -100, 200}, 0, {800, 400}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-200, 0, 200}, 0, {800, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-200, 0, -200}, 0, {-800, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{200, 0, -200}, 0, {-800, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{200, 0, 200}, 0, {800, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{200, -100, 200}, 0, {800, 400}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{200, -100, -200}, 0, {-800, 400}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-200, 0, -200}, 0, {-800, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{200, 0, -200}, 0, {800, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{200, -100, -200}, 0, {800, 400}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-200, -100, -200}, 0, {-800, 400}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-200, -100, 200}, 0, {-800, 400}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{200, -100, 200}, 0, {800, 400}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{200, 0, 200}, 0, {800, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-200, 0, 200}, 0, {-800, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-200, -100, -200}, 0, {-800, -800}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{200, -100, -200}, 0, {800, -800}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{200, -100, 200}, 0, {800, 800}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-200, -100, 200}, 0, {-800, 800}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-160, 1400, 10}, 0, {-640, 40}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-140, 1400, 10}, 0, {-560, 40}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-140, 1400, -10}, 0, {-560, -40}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-160, 1400, -10}, 0, {-640, -40}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-160, 0, -10}, 0, {-40, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-160, 0, 10}, 0, {40, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-160, 1400, 10}, 0, {40, -5600}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-160, 1400, -10}, 0, {-40, -5600}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-140, 1400, -10}, 0, {-40, -5600}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-140, 1400, 10}, 0, {40, -5600}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-140, 0, 10}, 0, {40, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-140, 0, -10}, 0, {-40, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-160, 1400, -10}, 0, {-640, -5600}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-140, 1400, -10}, 0, {-560, -5600}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-140, 0, -10}, 0, {-560, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-160, 0, -10}, 0, {-640, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-160, 0, 10}, 0, {-640, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-140, 0, 10}, 0, {-560, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-140, 1400, 10}, 0, {-560, -5600}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-160, 1400, 10}, 0, {-640, -5600}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{140, 1400, 10}, 0, {560, 40}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{160, 1400, 10}, 0, {640, 40}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{160, 1400, -10}, 0, {640, -40}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{140, 1400, -10}, 0, {560, -40}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{140, 0, -10}, 0, {-40, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{140, 0, 10}, 0, {40, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{140, 1400, 10}, 0, {40, -5600}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{140, 1400, -10}, 0, {-40, -5600}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{160, 1400, -10}, 0, {-40, -5600}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{160, 1400, 10}, 0, {40, -5600}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{160, 0, 10}, 0, {40, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{160, 0, -10}, 0, {-40, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{140, 1400, -10}, 0, {560, -5600}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{160, 1400, -10}, 0, {640, -5600}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{160, 0, -10}, 0, {640, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{140, 0, -10}, 0, {560, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{140, 0, 10}, 0, {560, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{160, 0, 10}, 0, {640, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{160, 1400, 10}, 0, {640, -5600}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{140, 1400, 10}, 0, {560, -5600}, {0x00, 0x00, 0x7F, 0xFF}}},
};

Gfx contrepoids_tri_1[] = {
	gsSPVertex(contrepoids_vtx_1 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(contrepoids_vtx_1 + 16, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(contrepoids_vtx_1 + 32, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(contrepoids_vtx_1 + 48, 12, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSPEndDisplayList(),
};

Gfx mat_contrepoids_1[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_s_toit, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(contrepoids_lights),
	gsSPEndDisplayList(),
};

Gfx contrepoids_dl[] = {
	gsSPDisplayList(mat_contrepoids_0),
	gsSPDisplayList(contrepoids_tri_0),
	gsSPDisplayList(mat_contrepoids_1),
	gsSPDisplayList(contrepoids_tri_1),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
