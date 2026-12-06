Texture act_r_bois[] = {
#include "actors/planche_moulin/r_bois.rgba16.inc.c"
};

Lights1 planche_moulin_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx planche_moulin_vtx_0[24] = {
	{{{-160, 0, 170}, 0, {-640, 680}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{160, 0, 170}, 0, {640, 680}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{160, 0, -170}, 0, {640, -680}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-160, 0, -170}, 0, {-640, -680}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-160, -40, -170}, 0, {-680, 160}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-160, -40, 170}, 0, {680, 160}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-160, 0, 170}, 0, {680, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-160, 0, -170}, 0, {-680, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{160, 0, -170}, 0, {-680, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{160, 0, 170}, 0, {680, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{160, -40, 170}, 0, {680, 160}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{160, -40, -170}, 0, {-680, 160}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-160, 0, -170}, 0, {-640, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{160, 0, -170}, 0, {640, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{160, -40, -170}, 0, {640, 160}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-160, -40, -170}, 0, {-640, 160}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-160, -40, 170}, 0, {-640, 160}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{160, -40, 170}, 0, {640, 160}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{160, 0, 170}, 0, {640, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-160, 0, 170}, 0, {-640, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-160, -40, -170}, 0, {-640, -680}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{160, -40, -170}, 0, {640, -680}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{160, -40, 170}, 0, {640, 680}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-160, -40, 170}, 0, {-640, 680}, {0x00, 0x81, 0x00, 0xFF}}},
};

Gfx planche_moulin_tri_0[] = {
	gsSPVertex(planche_moulin_vtx_0 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(planche_moulin_vtx_0 + 16, 8, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSPEndDisplayList(),
};

Gfx mat_planche_moulin_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_r_bois, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(planche_moulin_lights),
	gsSPEndDisplayList(),
};

Gfx planche_moulin_dl[] = {
	gsSPDisplayList(mat_planche_moulin_0),
	gsSPDisplayList(planche_moulin_tri_0),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
